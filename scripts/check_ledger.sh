#!/usr/bin/env bash

failures=0

check_structure() {
    local item
    local phase_failures=0

    echo "PHASE 1 - Structure"

    for item in batches scripts tests/sample_batches; do
        if [[ -d "$item" ]]; then
            echo "[PASS] Directory exists: $item"
        else
            echo "[FAIL] Missing directory: $item"
            ((phase_failures += 1))
        fi
    done

    if [[ -f tests/expected_output.txt ]]; then
        echo "[PASS] File exists: tests/expected_output.txt"
    else
        echo "[FAIL] Missing file: tests/expected_output.txt"
        ((phase_failures += 1))
    fi

    ((failures += phase_failures))
}

check_scripts() {
    local script
    local first_line
    local found=0
    local phase_failures=0

    echo "PHASE 2 - Script Hygiene & Syntax"
    shopt -s nullglob
    local script_files=(scripts/*.sh)

    if (( ${#script_files[@]} == 0 )); then
        echo "[FAIL] No shell scripts found in scripts/"
        ((phase_failures += 1))
    fi

    for script in "${script_files[@]}"; do
        found=1
        IFS= read -r first_line < "$script" || true

        if [[ "$first_line" == "#!/usr/bin/env bash" || "$first_line" == "#!/bin/bash" ]]; then
            echo "[PASS] Valid shebang: $script"
        else
            echo "[FAIL] Invalid shebang: $script"
            ((phase_failures += 1))
        fi

        if [[ -x "$script" ]]; then
            echo "[PASS] Executable: $script"
        else
            echo "[FAIL] Not executable: $script"
            ((phase_failures += 1))
        fi

        if bash -n "$script"; then
            echo "[PASS] Syntax valid: $script"
        else
            echo "[FAIL] Syntax error: $script"
            ((phase_failures += 1))
        fi
    done

    ((failures += phase_failures))
}

check_secrets() {
    local phase_failures=0

    echo "PHASE 3 - Secret Scan"
    if grep -rnE --exclude="check_ledger.sh" 'CARD_NUMBER=|CVV=|SECRET_KEY=' batches/ scripts/; then
        echo "[FAIL] Possible credential pattern found"
        ((phase_failures += 1))
    else
        echo "[PASS] No prohibited credential patterns found"
    fi

    ((failures += phase_failures))
}

check_batches() {
    local filepath
    local tx_id category status amount extra
    local row_number
    local phase_failures=0
    local csv_files_found=0

    echo "PHASE 4 - CSV Schema Validation"
    shopt -s nullglob
    local csv_files=(batches/*.csv)

    if (( ${#csv_files[@]} == 0 )); then
        echo "[FAIL] No CSV files found in batches/"
        ((phase_failures += 1))
    fi

    for filepath in "${csv_files[@]}"; do
        csv_files_found=1
        if [[ ! -s "$filepath" ]]; then
            echo "[FAIL] Empty CSV file: $filepath"
            ((phase_failures += 1))
            continue
        fi

        row_number=0
        while IFS=, read -r tx_id category status amount extra || [[ -n "$tx_id$category$status$amount$extra" ]]; do
            ((row_number += 1))

            if [[ -z "$tx_id" || -z "$category" || -n "$extra" ]]; then
                echo "[FAIL] $filepath row $row_number: expected exactly 4 columns; tx_id and category must not be empty"
                ((phase_failures += 1))
                continue
            fi

            if [[ ! "$status" =~ ^(APPROVED|DECLINED|FLAGGED)$ ]]; then
                echo "[FAIL] $filepath row $row_number: invalid status '$status'"
                ((phase_failures += 1))
            fi

            if [[ ! "$amount" =~ ^[0-9]+$ ]] || (( amount <= 0 )); then
                echo "[FAIL] $filepath row $row_number: amount must be a positive integer"
                ((phase_failures += 1))
            fi
        done < "$filepath"

        # Also catch a trailing comma, which can leave the final read variable empty.
        if awk -F',' 'NF != 4 { bad=1 } END { exit bad ? 0 : 1 }' "$filepath"; then
            echo "[FAIL] $filepath: at least one row does not contain exactly 4 comma-separated columns"
            ((phase_failures += 1))
        fi
    done

    ((failures += phase_failures))
}

check_functional_test() {
    local phase_failures=0

    echo "PHASE 5 - Automated Functional Test"
    if diff -u <(./scripts/generate_ledger.sh tests/sample_batches) tests/expected_output.txt; then
        echo "[PASS] Generated report matches expected_output.txt"
    else
        echo "[FAIL] Generated report differs from expected_output.txt"
        ((phase_failures += 1))
    fi

    ((failures += phase_failures))
}

check_structure
check_scripts
check_secrets
check_batches
check_functional_test

if (( failures == 0 )); then
    echo "RESULT: ALL CHECKS PASSED!"
    exit 0
else
    echo "RESULT: $failures CHECK(S) FAILED!" >&2
    exit 1
fi
