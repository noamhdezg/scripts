#!/usr/bin/env bash

set -Eeuo pipefail
umask 077

# Show the script usage.
usage() {
    echo "Usage: $0 SOURCE_DIR DEST_DIR"
}

# Print an error and exit.
error() {
    echo "Error: $*" >&2

    if [[ -n "${LOG_FILE:-}" ]]; then
        printf '[%s] ERROR: %s\n' \
            "$(date '+%F %T')" "$*" >> "$LOG_FILE" 2>/dev/null || true
    fi

    exit 1
}

# Check the number of arguments.
if [[ $# -ne 2 ]]; then
    usage
    exit 2
fi

# Check that the required commands are installed.
for cmd in realpath git dirname mkdir date flock tar gzip mktemp rm mv find sort; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        error "$cmd is not installed."
    fi
done

SOURCE="$1"
DEST="$2"

# Check that both paths are provided.
[[ -n "$SOURCE" ]] || error "Source directory is missing."
[[ -n "$DEST" ]] || error "Destination directory is missing."

# Check the source directory.
SOURCE_DIR=$(realpath -e -- "$SOURCE") \
    || error "Source directory does not exist."

[[ -d "$SOURCE_DIR" ]] || error "Source is not a directory."

[[ -r "$SOURCE_DIR" && -x "$SOURCE_DIR" ]] \
    || error "Cannot access the source directory."

[[ "$SOURCE_DIR" != "/" ]] \
    || error "Using / as the source is not allowed."

# Resolve the destination path.
DEST_DIR=$(realpath -m -- "$DEST") \
    || error "Cannot get the destination path."

[[ "$DEST_DIR" != "/" ]] \
    || error "Using / as the destination is not allowed."

if [[ -e "$DEST_DIR" && ! -d "$DEST_DIR" ]]; then
    error "Destination is not a directory."
fi

# Make sure the destination is outside the source.
if [[ "$DEST_DIR" == "$SOURCE_DIR" || "$DEST_DIR" == "$SOURCE_DIR/"* ]]; then
    error "Destination cannot be inside the source directory."
fi

# Check whether the destination is inside a Git repository.
CHECK_DIR="$DEST_DIR"

while [[ ! -d "$CHECK_DIR" ]]; do
    CHECK_DIR=$(dirname -- "$CHECK_DIR")
done

if git -C "$CHECK_DIR" rev-parse --show-toplevel >/dev/null 2>&1; then
    error "Backups cannot be saved inside a Git repository."
fi

# Create the destination directory if needed.
if ! mkdir -p -- "$DEST_DIR"; then
    error "Cannot create the destination directory."
fi

# Check that the destination is writable.
if [[ ! -w "$DEST_DIR" || ! -x "$DEST_DIR" ]]; then
    error "Cannot write to the destination directory."
fi

# Set up the log file.
LOG_FILE="$DEST_DIR/backup-home.log"

# Write messages to the log.
log() {
    printf '[%s] %s\n' \
        "$(date '+%F %T')" "$*" >> "$LOG_FILE" \
        || error "Cannot write to the log file."
}

# Remove the temporary file when the script stops.
TEMP_ARCHIVE=""

cleanup() {
    if [[ -n "$TEMP_ARCHIVE" && -f "$TEMP_ARCHIVE" ]]; then
        rm -f -- "$TEMP_ARCHIVE" || true
    fi
}

trap cleanup EXIT
trap 'log "Backup interrupted."; exit 130' INT
trap 'log "Backup stopped."; exit 143' TERM

# Avoid running two backups at the same time.
LOCK_FILE="$DEST_DIR/.backup-home.lock"

exec 9>"$LOCK_FILE" || error "Cannot create the lock file."

if ! flock -n 9; then
    error "Another backup is already running."
fi

# Log the backup information.
log "Backup process started."
log "Source: $SOURCE_DIR"
log "Destination: $DEST_DIR"

# Create a temporary file for the backup.
TEMP_ARCHIVE=$(mktemp "$DEST_DIR/.backup-home-XXXXXX") \
    || error "Cannot create a temporary backup file."

# Create the compressed backup.
if ! tar -czf "$TEMP_ARCHIVE" -C "$SOURCE_DIR" .; then
    rm -f -- "$TEMP_ARCHIVE"
    error "Could not create the backup."
fi

# Verify the archive before saving it.
if ! gzip -t -- "$TEMP_ARCHIVE"; then
    rm -f -- "$TEMP_ARCHIVE"
    error "The backup file is damaged."
fi

if ! tar -tzf "$TEMP_ARCHIVE" >/dev/null; then
    rm -f -- "$TEMP_ARCHIVE"
    error "Cannot read the backup file."
fi

# Add the date and time to the file name.
BACKUP_TIME=$(date '+%F_%H-%M-%S')
BACKUP_NAME="backup-home-$BACKUP_TIME.tar.gz"
BACKUP_FILE="$DEST_DIR/$BACKUP_NAME"

# Avoid using the same name twice.
count=1

while [[ -e "$BACKUP_FILE" ]]; do
    BACKUP_NAME="backup-home-$BACKUP_TIME-$count.tar.gz"
    BACKUP_FILE="$DEST_DIR/$BACKUP_NAME"
    count=$((count + 1))
done

# Move the backup to its final location.
if ! mv -- "$TEMP_ARCHIVE" "$BACKUP_FILE"; then
    rm -f -- "$TEMP_ARCHIVE"
    error "Could not save the backup file."
fi

# Save the result in the log.
log "Backup created: $BACKUP_NAME"
log "Backup checked successfully."

# Keep only the seven newest valid backups.
VALID_BACKUPS=()

while IFS= read -r -d '' item; do
    backup_name="${item#*/}"
    backup_file="$DEST_DIR/$backup_name"

    # Verify the archive before saving it.
    if gzip -t -- "$backup_file" >/dev/null 2>&1 &&
        tar -tzf "$backup_file" >/dev/null 2>&1; then
        VALID_BACKUPS+=("$backup_file")
    else
        log "Skipped damaged backup: $backup_name"
    fi

done < <(
    find "$DEST_DIR" -maxdepth 1 -type f \
        -regextype posix-extended \
        -regex '.*/backup-home-[0-9]{4}-[0-9]{2}-[0-9]{2}_[0-9]{2}-[0-9]{2}-[0-9]{2}(-[0-9]+)?\.tar\.gz' \
        -printf '%T@/%f\0' |
        sort -z -nr
)

# Remove old backups if there are more than seven.
if ((${#VALID_BACKUPS[@]} > 7)); then
    for ((i = 7; i < ${#VALID_BACKUPS[@]}; i++)); do
        OLD_BACKUP="${VALID_BACKUPS[$i]}"
        OLD_NAME="${OLD_BACKUP##*/}"

        if rm -f -- "$OLD_BACKUP"; then
            log "Old backup removed: $OLD_NAME"
        else
            error "Could not remove old backup: $OLD_NAME"
        fi
    done
fi

# Save the number of backups kept.
if ((${#VALID_BACKUPS[@]} > 7)); then
    log "Rotation completed. Seven valid backups kept."
else
    log "Rotation completed. Valid backups: ${#VALID_BACKUPS[@]}."
fi

echo "Backup created successfully."
echo "File: $BACKUP_FILE"
