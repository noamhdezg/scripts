#!/usr/bin/env bash

set -Eeuo pipefail

# Display usage instructions
usage() {
    printf 'Usage: %s SERVICE_NAME\n' "$0" >&2
    printf 'Example: %s ssh\n' "$0" >&2
}

# Validate command-line arguments
if (( $# == 0 )); then
    echo "Error: missing service name." >&2
    usage
    exit 64
elif (( $# > 1 )); then
    echo "Error: expected one argument." >&2
    usage
    exit 64
fi

service="$1"

# Check the service status
if status=$(systemctl is-active "$service" 2>&1); then
    echo "Service $service is active."
    exit 0
else
    exit_code=$?
fi

# Handle systemctl exit codes
case "$exit_code" in
    3)
        echo "Service $service is not active (status: $status)."
        exit 1
        ;;

    4)
        echo "Error: service $service does not exist or is not loaded." >&2
        exit 2
        ;;

    *)
        echo "Error checking service $service (exit code $exit_code): $status" >&2
        exit 70
        ;;
esac
