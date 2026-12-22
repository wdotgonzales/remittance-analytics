SELECT 'corridors' AS table_name, COUNT(*) AS row_count FROM raw.corridors cr
UNION ALL
SELECT 'customers' AS table_name, COUNT(*) AS row_count FROM raw.customers cs
UNION ALL
SELECT 'fx_rates' AS table_name, COUNT(*) AS row_count FROM raw.fx_rates fxr
UNION all
SELECT 'support_tickets' AS table_name, COUNT(*) AS row_count FROM raw.support_tickets st 
UNION ALL
SELECT 'transactions' AS table_name, COUNT(*) AS row_count FROM raw.transactions t


