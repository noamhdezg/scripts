#!/usr/bin/env bats

@test "sysinfo script executes successfully" {
    script="$BATS_TEST_DIRNAME/../../bash/sysinfo.sh"

    run bash "$script"

    if [ "$status" -ne 0 ]; then
        echo "$output"
    fi

    [ "$status" -eq 0 ]
}
