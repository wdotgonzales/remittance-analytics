CREATE SCHEMA IF NOT EXISTS raw;
DROP TABLE IF EXISTS raw.customers;
CREATE TABLE raw.customers (customer_id TEXT, full_name TEXT, email TEXT, corridor_id TEXT, signup_date TEXT, channel TEXT, kyc_status TEXT);
\copy raw.customers FROM 'data/raw/customers.csv' WITH (FORMAT csv, HEADER true)
DROP TABLE IF EXISTS raw.corridors;
CREATE TABLE raw.corridors (corridor_id TEXT, currency TEXT, flat_fee_usd TEXT, fx_margin_pct TEXT, partner_cost_pct TEXT);
\copy raw.corridors FROM 'data/raw/corridors.csv' WITH (FORMAT csv, HEADER true)
DROP TABLE IF EXISTS raw.fx_rates;
CREATE TABLE raw.fx_rates (rate_date TEXT, currency TEXT, mid_rate_php TEXT);
\copy raw.fx_rates FROM 'data/raw/fx_rates.csv' WITH (FORMAT csv, HEADER true)
DROP TABLE IF EXISTS raw.transactions;
CREATE TABLE raw.transactions (transaction_id TEXT, customer_id TEXT, corridor_id TEXT, created_at TEXT, payout_method TEXT, amount_usd TEXT, send_amount TEXT, currency TEXT, applied_rate_php TEXT, fee_usd TEXT, partner_cost_usd TEXT, status TEXT, failure_reason TEXT);
\copy raw.transactions FROM 'data/raw/transactions.csv' WITH (FORMAT csv, HEADER true)
DROP TABLE IF EXISTS raw.support_tickets;
CREATE TABLE raw.support_tickets (ticket_id TEXT, transaction_id TEXT, customer_id TEXT, created_at TEXT, category TEXT);
\copy raw.support_tickets FROM 'data/raw/support_tickets.csv' WITH (FORMAT csv, HEADER true)
