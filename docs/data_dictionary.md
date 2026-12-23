# Data Dictionary

Synthetic remittance data: senders abroad to the Philippines.
In the `raw` schema every column is `TEXT`. "Target type" is the type after cleaning.
Examples are illustrative.

## customers (one row per customer)

| Column | Meaning | Target type | Example |
|---|---|---|---|
| customer_id | Unique customer ID | integer | 4994 |
| full_name | Fake name | text | Juan Santos |
| email | Fake email, may be NULL | text | juan@example.com |
| corridor_id | The customer's sending route | text | SG-PH |
| signup_date | Date the customer registered | date | 2025-03-14 |
| channel | How the customer was acquired: organic, referral, paid_social, agent | text | referral |
| kyc_status | Identity check: verified, pending, rejected | text | verified |

## transactions (one row per transfer, after removing duplicates)

| Column | Meaning | Target type | Example |
|---|---|---|---|
| transaction_id | Unique transfer ID | integer | 33472 |
| customer_id | Sender | integer | 4994 |
| corridor_id | Sending route | text | SG-PH |
| created_at | When the transfer was created (no time zone given) | timestamp | 2026-04-21 10:09:20 |
| payout_method | bank, ewallet, cash_pickup | text | bank |
| amount_usd | Transfer value in USD | numeric | 233.83 |
| send_amount | Amount in the sender's currency | numeric | 305.37 |
| currency | Sender's currency code | text | SGD |
| applied_rate_php | PHP per 1 unit of sender currency given to the customer | numeric | 42.3224 |
| fee_usd | Fee charged to the customer, in USD | numeric | 3.00 |
| partner_cost_usd | Cost paid to the payout partner, in USD | numeric | 1.97 |
| status | completed, failed, pending | text | completed |
| failure_reason | Why it failed; NULL unless failed | text | partner_timeout |

## corridors (one row per sending route)

| Column | Meaning | Target type | Example |
|---|---|---|---|
| corridor_id | Route code | text | SG-PH |
| currency | Sending currency | text | SGD |
| flat_fee_usd | Base fee per transfer, in USD | numeric | 3.00 |
| fx_margin_pct | Markup on the exchange rate, as a fraction (0.009 = 0.9%) | numeric | 0.009 |
| partner_cost_pct | Partner's percentage cost, as a fraction | numeric | 0.005 |

## fx_rates (one row per date and currency)

| Column | Meaning | Target type | Example |
|---|---|---|---|
| rate_date | Date of the rate | date | 2026-04-21 |
| currency | Currency code | text | SGD |
| mid_rate_php | Mid-market PHP per 1 unit, before markup | numeric | 42.7067 |

## support_tickets (one row per ticket)

| Column | Meaning | Target type | Example |
|---|---|---|---|
| ticket_id | Unique ticket ID | integer | 1 |
| transaction_id | Related transfer | integer | 33472 |
| customer_id | Customer who raised it | integer | 4994 |
| created_at | When the ticket was opened | timestamp | 2026-04-21 18:30:05 |
| category | where_is_my_money, refund, kyc, fx_rate, other | text | refund |
