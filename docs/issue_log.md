# Data Issue Log

Profiled on the `raw` schema. All values are stored as `TEXT`.
Transaction counts include duplicate rows (62,310 rows; customers has 6,000).

| # | Table | Column | Issue | Rows affected | % of table | Planned fix |
|---|---|---|---|---|---|---|
| 1 | transactions | transaction_id | Exact duplicate rows | 921 extra | 1.5% | Keep one copy of each |
| 2 | transactions | created_at | Two formats: `YYYY-MM-DD HH:MM:SS` and `DD/MM/YYYY HH:MM` | 4,981 in the second format | 8.0% | Parse each format into one timestamp |
| 3 | transactions | amount_usd | `$` prefix | 1,869 | 3.0% | Remove `$`, convert to numeric |
| 4 | transactions | status | 12 spellings of 3 values (capitals, extra spaces) | 4,284 non-standard | 6.9% | Trim and lowercase |
| 5 | transactions | payout_method | Missing | 628 | 1.0% | Set to `unknown` |
| 6 | customers | kyc_status | Capitalized variants | 600 | 10.0% | Lowercase |
| 7 | customers | channel | Missing | 360 | 6.0% | Set to `unknown` |
| 8 | customers | email | Missing | 240 | 4.0% | Leave as NULL (not needed for analysis) |

## Notes

- `failure_reason` is NULL for all completed and pending rows and filled for all failed rows. This is expected, so do not fill it.
- Fixes are applied in the clean layer. The `raw` tables stay unchanged.
- The `DD/MM` order was confirmed: 3,198 rows have a first part above 12, and none have a second part above 12.

## Cleaning decisions

- **Missing `channel` becomes `unknown`:** deleting those customers would lose their transactions, and guessing would invent data.
- **Missing `email` stays empty:** none of the analysis needs it, and a placeholder could look like a real value.
- **Blank `failure_reason` stays blank:** completed and pending transfers have not failed, so there is no reason to record.
