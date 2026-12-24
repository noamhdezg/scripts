#!/usr/bin/env bash

set -Eeuo pipefail

# Get failed SSH login.
get_failed_logins() {
    local grep_status

    grep -E 'sshd.*Failed (password|publickey|keyboard-interactive)' || {
        grep_status=$?

        if (( grep_status == 1 )); then
            return 0
        fi

        return "$grep_status"
    }
}

# Extract source IP address from failed SSH logins
extract_ips() {
    awk '{
        for (i = 1; i <= NF; i++) {
            if ($i == "from") {
                print $(i + 1)
                break
            }
        }
    }'
}

# Extract users from failed SSH
extract_users() {
    awk '{
        for (i = 1; i <= NF; i++) {
            if ($i == "for") {
                if ($(i + 1) == "invalid" && $(i + 2) == "user") {
                    print $(i + 3)
                } else {
                    print $(i + 1)
                }
                break
            }
        }
    }'
}

# Count and rank occurrences
count_occurrences() {
    LC_ALL=C sort | uniq -c | LC_ALL=C sort -k1,1nr -k2,2
}

# Format ranking output
format_ranking() {
    head -n 10 | awk '{
        suffix = ($1 == 1 ? "" : "s")
        printf "%-16s %d attempt%s\n", $2, $1, suffix
    }'
}

# Generate the SSH failed login (report)
generate_report() {
    local logs="$1"
    local failed_logins
    local report_date

    report_date=$(date +%F)

    failed_logins=$(printf '%s\n' "$logs" | get_failed_logins)

    printf 'SSH FAILED LOGIN REPORT\n'
    printf '=======================\n\n'

    printf 'Date: %s\n\n' "$report_date"

    if [[ -z "$failed_logins" ]]; then
        printf 'No failed SSH login attempts found.\n'
        return 0
    fi

    printf 'TOP SOURCE IPS\n'
    printf '%s\n\n' '----------------'

    printf '%s\n' "$failed_logins" |
        extract_ips |
        count_occurrences |
        format_ranking

    printf 'TOP TARGET USERS\n'
    printf '%s\n\n' '----------------'

    printf '%s\n' "$failed_logins" |
        extract_users |
        count_occurrences |
        format_ranking
}

# Get SSH logs from systemd journal
get_journal_logs() {
    local logs

    if ! logs=$(journalctl -u ssh.service --no-pager -o short-iso); then
        printf 'Error: could not read logs from ssh.service.\n' >&2
        return 1
    fi

    printf '%s\n' "$logs"
}

# Main program
main() {
    local logs

    if ! logs=$(get_journal_logs); then
        return 1
    fi

    generate_report "$logs"
}

# Execute main only when the script is run directly
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    main "$@"
fi
