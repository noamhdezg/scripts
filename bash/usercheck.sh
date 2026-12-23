#!/usr/bin/env bash

set -Eeuo pipefail

# Display help
usage() {
    echo "Usage: $0 USERNAME" >&2
    echo "Example: $0 root" >&2
}

# Validate the number of arguments
if [[ $# -ne 1 ]]; then
    if [[ $# -eq 0 ]]; then
        echo "Error: missing username." >&2
    else
        echo "Error: exactly one username must be provided." >&2
    fi

    usage
    exit 1
fi

username="$1"

# Validate that the argument is not empty
if [[ -z "$username" ]]; then
    echo "Error: username cannot be empty." >&2
    usage
    exit 1
fi

# Check if the user exists
if record=$(getent passwd "$username"); then
    echo "================================"
    echo " USER INFORMATION"
    echo "================================"
    echo "Username: $username"
    echo "Exists: YES"
else
    echo "Error: user '$username' does not exist or could not be queried." >&2
    exit 2
fi

# Extract information from the passwd record
# gecos gets optional user information (mail, phone...)
IFS=: read -r name _ uid gid gecos home shell <<< "$record"

# Display UID, GID and groups
echo
echo "--- UID, GID and groups ---"

if identity=$(id "$username"); then
    echo "$identity"
else
    echo "Error: could not retrieve user identity information." >&2
    exit 3
fi

# Display home directory
echo
echo "--- Home directory ---"
echo "$home"

# Display last login information
echo
echo "--- Last login ---"

if lastlog -u "$username"; then
    :
else
    code=$?
    echo "Error: could not retrieve last login information." >&2
    exit "$code"
fi

echo
echo "User information check completed."
