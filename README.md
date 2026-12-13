# Automated Payment Ledger CI Pipeline

Personal configuration:
- Maintainer ID: `241008922`
- Last ID digit: `2`
- High-value threshold: `500 + (2 * 50) = 600`

## Local test

```bash
chmod +x scripts/generate_ledger.sh scripts/check_ledger.sh
./scripts/check_ledger.sh
./scripts/generate_ledger.sh batches
```

## Important GitHub workflow

1. Create a **public, empty** repository named `ledger-ci-241008922`.
2. Push the initial dummy workflow from the assignment and wait for `ledger-ci-gate` to run once.
3. Create the `Protect Main` active branch ruleset, targeting the default branch, requiring a pull request and the `ledger-ci-gate` status check.
4. Create `feature/build-pipeline`, add this project, and open PR #1.
5. After PR #1 is green and merged, create `feature/test-ci-gate`.
6. On that branch only, add the assignment's intentional test credential line to `scripts/generate_ledger.sh` and append its invalid CSV row to `batches/batch2.csv`. Push and open PR #2.
7. Confirm the CI check fails and blocks merging. Then restore the generator and batch file from `main`, append the valid `TX2006` row, push again, and confirm the check turns green.
8. Merge PR #2.

Do not put real credentials or payment-card data in the repository. The fake credential in PR #2 is only a test string required by the assignment; remove it immediately in the fix commit.
