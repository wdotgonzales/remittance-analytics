WITH duplicate_transaction_ids AS (
    SELECT
        t.transaction_id,
        COUNT(*)
    FROM clean.transactions t
    GROUP BY t.transaction_id
    HAVING COUNT(*) > 1
),

orphan_transactions AS (
    SELECT t.*
    FROM clean.transactions t
    LEFT JOIN clean.customers c
        ON t.customer_id = c.customer_id
    WHERE c.customer_id IS NULL
),

orphan_tickets AS (
    SELECT st.*
    FROM clean.support_tickets st
    LEFT JOIN clean.transactions t
        ON st.transaction_id = t.transaction_id
    WHERE t.transaction_id IS NULL
),

corridor_mismatch AS (
    SELECT t.*
    FROM clean.transactions t
    LEFT JOIN clean.customers c
        ON t.customer_id = c.customer_id
    WHERE t.corridor_id != c.corridor_id
),

currency_mismatch AS (
    SELECT t.*
    FROM clean.transactions t
    LEFT JOIN clean.corridors c
        ON t.corridor_id = c.corridor_id
    WHERE t.currency != c.currency
),

missing_fx_rate AS (
    SELECT
        t.transaction_id,
        t.created_at,
        t.currency AS tx_currency,
        fr.currency AS fx_currency,
        fr.rate_date,
        fr.mid_rate_php
    FROM clean.transactions t
    LEFT JOIN clean.fx_rates fr
        ON t.currency = fr.currency
        AND t.created_at::date = fr.rate_date
    WHERE fr.rate_date IS NULL
),

before_signup AS (
    SELECT t.*
    FROM clean.transactions t
    LEFT JOIN clean.customers c
        ON t.customer_id = c.customer_id
    WHERE t.created_at::date < c.signup_date
),

ticket_before_transaction AS (
    SELECT st.*
    FROM clean.support_tickets st
    LEFT JOIN clean.transactions t
        ON st.transaction_id = t.transaction_id
    WHERE st.created_at < t.created_at
),

failed_without_reason AS (
    SELECT t.*
    FROM clean.transactions t
    WHERE t.status = 'failed'
        AND t.failure_reason IS NULL
)

SELECT 'duplicate_transaction_ids' AS check_name, COUNT(*) AS issue_count FROM duplicate_transaction_ids
UNION ALL
SELECT 'orphan_transactions' AS check_name, COUNT(*) AS issue_count FROM orphan_transactions
UNION ALL
SELECT 'orphan_tickets' AS check_name, COUNT(*) AS issue_count FROM orphan_tickets
UNION ALL
SELECT 'corridor_mismatch' AS check_name, COUNT(*) AS issue_count FROM corridor_mismatch
UNION ALL
SELECT 'currency_mismatch' AS check_name, COUNT(*) AS issue_count FROM currency_mismatch
UNION ALL
SELECT 'missing_fx_rate' AS check_name, COUNT(*) AS issue_count FROM missing_fx_rate
UNION ALL
SELECT 'before_signup' AS check_name, COUNT(*) AS issue_count FROM before_signup
UNION ALL
SELECT 'ticket_before_transaction' AS check_name, COUNT(*) AS issue_count FROM ticket_before_transaction
UNION ALL
SELECT 'failed_without_reason' AS check_name, COUNT(*) AS issue_count FROM failed_without_reason;
