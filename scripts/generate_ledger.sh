#!/usr/bin/env bash

maintainer_id="241008922"
high_value_limit=600
# CI_TEST_SECRET_MARKER
target_dir="${1:-batches}"

if [[ ! -d "$target_dir" ]]; then
    echo "[ERROR] Directory does not exist: $target_dir" >&2
    exit 1
fi

shopt -s nullglob
csv_files=("$target_dir"/*.csv)

if (( ${#csv_files[@]} == 0 )); then
    echo "[ERROR] No CSV files found in: $target_dir" >&2
    exit 1
fi

total_tx=0
approved_volume=0
total_issues=0
high_value_tx=0

declare -A cat_tx=()
declare -A cat_approved=()
declare -A cat_issues=()

for filepath in "${csv_files[@]}"; do
    while IFS=, read -r tx_id category status amount || [[ -n "$tx_id$category$status$amount" ]]; do
        [[ -z "$tx_id$category$status$amount" ]] && continue

        ((total_tx += 1))
        ((cat_tx["$category"] += 1))

        if [[ "$status" == "APPROVED" ]]; then
            ((approved_volume += amount))
            ((cat_approved["$category"] += amount))
        fi

        if [[ "$status" == "FLAGGED" || "$status" == "DECLINED" ]]; then
            ((total_issues += 1))
            ((cat_issues["$category"] += 1))
        fi

        if (( amount > high_value_limit )); then
            ((high_value_tx += 1))
        fi
    done < "$filepath"
done

echo "# Payment Ledger Audit Report"
echo "- Maintainer ID: $maintainer_id"
echo "- Total Transactions: $total_tx"
echo "- Approved Volume: \$$approved_volume"
echo "- Flagged or Declined: $total_issues"
echo "- High-Value Transactions (>$high_value_limit): $high_value_tx"
echo
echo "## Breakdown by Category"

for category in "${!cat_tx[@]}"; do
    if (( ${cat_issues["$category"]:-0} > 0 )); then
        review_status="REVIEW"
    else
        review_status="CLEAR"
    fi

    printf '%s: %s transactions ($%s approved, %s issues) [%s]\n' \
        "$category" \
        "${cat_tx["$category"]}" \
        "${cat_approved["$category"]:-0}" \
        "${cat_issues["$category"]:-0}" \
        "$review_status"
done | sort | sed 's/^/- /'
