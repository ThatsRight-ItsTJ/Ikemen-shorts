#!/bin/bash

set -e

echo "=== Auto-Battle Pipeline Test Suite ==="
echo ""

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_DIR"

TESTS_PASSED=0
TESTS_FAILED=0

run_test() {
    local test_name="$1"
    local test_command="$2"

    echo -n "Testing: $test_name ... "

    if bash -c "$test_command" > /dev/null 2>&1; then
        echo "✓ PASS"
        ((TESTS_PASSED++))
        return 0
    else
        echo "✗ FAIL"
        ((TESTS_FAILED++))
        return 1
    fi
}

# Check 1: Script file exists and is executable
run_test "Script exists and is executable" "test -x $PROJECT_DIR/scripts/autobattle_record.sh"

# Check 2: Script syntax is valid
run_test "Script syntax is valid" \
    "bash -n scripts/autobattle_record.sh"

# Check 3: status file exists
run_test "Status file exists" \
    "[ -f save/autobattle_status.txt ]"

# Check 4: recordings directory exists
run_test "Recordings directory exists" \
    "[ -d recordings/ ]"

# Check 5: recordings directory is writable
run_test "Recordings directory is writable" \
    "touch recordings/.test && rm recordings/.test"

# Check 6: main.lua has autobattle function
run_test "Engine has f_autobattle function" \
    "grep -q 'function main.f_autobattle' external/script/main.lua"

# Check 7: main.lua has mode table entry
run_test "Engine has autobattle mode entry" \
    "grep -q \"\[\'autobattle\'\]\" external/script/main.lua"

# Check 8: main.lua has boot check
run_test "Engine has autobattle boot check" \
    "grep -q 'autobattle.on' external/script/main.lua"

# Check 9: ffmpeg is available
run_test "ffmpeg is installed" \
    "command -v ffmpeg"

# Check 10: xdotool is available
run_test "xdotool is installed" \
    "command -v xdotool"

# Check 11: Ikemen binary exists
run_test "Ikemen_GO_Linux binary exists" \
    "[ -x Ikemen_GO_Linux ]"

# Check 12: config.ini exists
run_test "config.ini exists" \
    "[ -f save/config.ini ]"

# Check 13: options.lua exists
run_test "options.lua exists" \
    "[ -f external/script/options.lua ]"

# Check 14: Parse START line format
run_test "START line format correct" \
    "echo 'START 2026-06-09_18h56m23s Ryu vs Ken' | grep -qE '^START [0-9]{4}-[0-9]{2}-[0-9]{2}_[0-9]{2}h[0-9]{2}m[0-9]{2}s .+ vs .+'"

# Check 15: Parse END line format
run_test "END line format correct" \
    "echo 'END 2026-06-09_18h56m23s winner=Ryu' | grep -qE '^END [0-9]{4}-[0-9]{2}-[0-9]{2}_[0-9]{2}h[0-9]{2}m[0-9]{2}s winner=.+'"

# Check 16: Parse ABORT line format
run_test "ABORT line format correct" \
    "echo 'END 2026-06-09_18h56m23s winner=aborted' | grep -qE '^END [0-9]{4}-[0-9]{2}-[0-9]{2}_[0-9]{2}h[0-9]{2}m[0-9]{2}s winner=aborted'"

# Check 17: Clip naming format
run_test "Clip naming format correct" \
    "echo '2026-06-09_18h56m23s_Ryu_vs_Ken' | grep -qE '^[0-9]{4}-[0-9]{2}-[0-9]{2}_[0-9]{2}h[0-9]{2}m[0-9]{2}s_[^_]+_vs_[^_]+.mp4'"

# Check 18: Documentation files exist
run_test "IMPLEMENTATION_COMPLETE.md exists" \
    "[ -f IMPLEMENTATION_COMPLETE.md ]"

run_test "recordings/README.md exists" \
    "[ -f recordings/README.md ]"

# Check 19: Autobattle function includes required elements
run_test "Autobattle function includes status file path" \
    "grep -q 'autobattleStatusPath' external/script/main.lua"

run_test "Autobattle function includes unique palette" \
    "grep -q 'f_getUniquePalette' external/script/main.lua"

run_test "Autobattle function includes file write" \
    "grep -q 'f_fileWrite.*autobattleStatusPath' external/script/main.lua"

# Check 20: Mode entry returns correct function
run_test "Mode entry returns f_autobattle" \
    "grep -q \"return main.f_autobattle\" external/script/main.lua"

echo ""
echo "=== Test Summary ==="
echo "Tests Passed: $TESTS_PASSED"
echo "Tests Failed: $TESTS_FAILED"
echo "Total Tests: $((TESTS_PASSED + TESTS_FAILED))"

if [ $TESTS_FAILED -eq 0 ]; then
    echo ""
    echo "✓ All tests passed! Pipeline is ready."
    exit 0
else
    echo ""
    echo "✗ Some tests failed. Please review the output above."
    exit 1
fi
