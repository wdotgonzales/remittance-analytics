-- Day 2: data profiling on the raw schema (read-only)

-- 1a. Total rows, distinct IDs and extra rows
SELECT COUNT(*) AS total_rows,
       COUNT(DISTINCT transaction_id) AS total_distinct_id,
       COUNT(*) - COUNT(DISTINCT transaction_id) AS difference
FROM raw.transactions;

-- 1b. IDs that appear more than once
SELECT transaction_id, COUNT(*) AS txn_count
FROM raw.transactions
GROUP BY transaction_id
HAVING COUNT(*) > 1
ORDER BY txn_count DESC, transaction_id;

-- 1c. Rows left after removing exact copies (should equal distinct IDs)
SELECT COUNT(*) AS distinct_rows
FROM (SELECT DISTINCT * FROM raw.transactions) AS d;

-- 2a. Missing values: customers
SELECT COUNT(*) - COUNT(customer_id) AS missing_customer_id,
       COUNT(*) - COUNT(full_name)   AS missing_full_name,
       COUNT(*) - COUNT(email)       AS missing_email,
       COUNT(*) - COUNT(corridor_id) AS missing_corridor_id,
       COUNT(*) - COUNT(signup_date) AS missing_signup_date,
       COUNT(*) - COUNT(channel)     AS missing_channel,
       COUNT(*) - COUNT(kyc_status)  AS missing_kyc_status
FROM raw.customers;

-- 2b. Missing values: transactions
SELECT COUNT(*) - COUNT(transaction_id)   AS missing_transaction_id,
       COUNT(*) - COUNT(customer_id)      AS missing_customer_id,
       COUNT(*) - COUNT(corridor_id)      AS missing_corridor_id,
       COUNT(*) - COUNT(created_at)       AS missing_created_at,
       COUNT(*) - COUNT(payout_method)    AS missing_payout_method,
       COUNT(*) - COUNT(amount_usd)       AS missing_amount_usd,
       COUNT(*) - COUNT(send_amount)      AS missing_send_amount,
       COUNT(*) - COUNT(currency)         AS missing_currency,
       COUNT(*) - COUNT(applied_rate_php) AS missing_applied_rate_php,
       COUNT(*) - COUNT(fee_usd)          AS missing_fee_usd,
       COUNT(*) - COUNT(partner_cost_usd) AS missing_partner_cost_usd,
       COUNT(*) - COUNT(status)           AS missing_status,
       COUNT(*) - COUNT(failure_reason)   AS missing_failure_reason
FROM raw.transactions;

-- 2c. failure_reason should be filled only for failed rows
SELECT LOWER(TRIM(status)) AS status,
       COUNT(*) AS total_rows,
       COUNT(failure_reason) AS with_reason
FROM raw.transactions
GROUP BY 1
ORDER BY 1;

-- 3a. status as stored, then normalized
SELECT status, COUNT(*) AS row_count FROM raw.transactions GROUP BY status ORDER BY status;
SELECT LOWER(TRIM(status)) AS status, COUNT(*) AS row_count FROM raw.transactions GROUP BY 1 ORDER BY 1;

-- 3b. Distinct values as stored
SELECT payout_method, COUNT(*) AS row_count FROM raw.transactions GROUP BY payout_method ORDER BY payout_method;
SELECT currency, COUNT(*) AS row_count FROM raw.transactions GROUP BY currency ORDER BY currency;
SELECT corridor_id, COUNT(*) AS row_count FROM raw.transactions GROUP BY corridor_id ORDER BY corridor_id;
SELECT channel, COUNT(*) AS row_count FROM raw.customers GROUP BY channel ORDER BY channel;
SELECT kyc_status, COUNT(*) AS row_count FROM raw.customers GROUP BY kyc_status ORDER BY kyc_status;

-- 4a. created_at formats
SELECT 'yyyy-mm-dd hh:mm:ss' AS format_type, COUNT(*) AS row_count, MIN(created_at) AS example
FROM raw.transactions
WHERE created_at ~ '^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}$'
UNION ALL
SELECT 'dd/mm/yyyy hh:mm', COUNT(*), MIN(created_at)
FROM raw.transactions
WHERE created_at ~ '^\d{2}/\d{2}/\d{4} \d{2}:\d{2}$';

-- 4b. Confirm day-first order in slash dates
SELECT COUNT(*) FILTER (WHERE split_part(created_at, '/', 1)::int > 12) AS first_part_above_12,
       COUNT(*) FILTER (WHERE split_part(created_at, '/', 2)::int > 12) AS second_part_above_12
FROM raw.transactions
WHERE created_at ~ '^\d{2}/\d{2}/\d{4} \d{2}:\d{2}$';

-- 4c. Invalid numbers per column
SELECT 'amount_usd' AS column_name, COUNT(*) AS invalid_count, MIN(amount_usd) AS example
FROM raw.transactions WHERE NOT pg_input_is_valid(amount_usd, 'numeric')
UNION ALL
SELECT 'send_amount', COUNT(*), MIN(send_amount)
FROM raw.transactions WHERE NOT pg_input_is_valid(send_amount, 'numeric')
UNION ALL
SELECT 'applied_rate_php', COUNT(*), MIN(applied_rate_php)
FROM raw.transactions WHERE NOT pg_input_is_valid(applied_rate_php, 'numeric')
UNION ALL
SELECT 'fee_usd', COUNT(*), MIN(fee_usd)
FROM raw.transactions WHERE NOT pg_input_is_valid(fee_usd, 'numeric')
UNION ALL
SELECT 'partner_cost_usd', COUNT(*), MIN(partner_cost_usd)
FROM raw.transactions WHERE NOT pg_input_is_valid(partner_cost_usd, 'numeric');

-- 4d. Removing "$" should fix every invalid amount
SELECT COUNT(*) FILTER (WHERE NOT pg_input_is_valid(amount_usd, 'numeric')) AS invalid_before,
       COUNT(*) FILTER (WHERE NOT pg_input_is_valid(REPLACE(amount_usd, '$', ''), 'numeric')) AS invalid_after
FROM raw.transactions;
