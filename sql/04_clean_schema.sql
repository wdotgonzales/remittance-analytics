CREATE SCHEMA IF NOT EXISTS clean;

DROP TABLE IF EXISTS clean.support_tickets;
DROP TABLE IF EXISTS clean.transactions;
DROP TABLE IF EXISTS clean.customers;
DROP TABLE IF EXISTS clean.fx_rates;
DROP TABLE IF EXISTS clean.corridors;

CREATE TABLE clean.corridors (
    corridor_id       TEXT PRIMARY KEY,
    currency          TEXT NOT NULL,
    flat_fee_usd      NUMERIC(10, 2) NOT NULL,
    fx_margin_pct     NUMERIC(6, 4) NOT NULL,
    partner_cost_pct  NUMERIC(6, 4) NOT NULL
);

CREATE TABLE clean.fx_rates (
    rate_date     DATE NOT NULL,
    currency      TEXT NOT NULL,
    mid_rate_php  NUMERIC(12, 4) NOT NULL,
    PRIMARY KEY (rate_date, currency)
);

CREATE TABLE clean.customers (
    customer_id  INTEGER PRIMARY KEY,
    full_name    TEXT NOT NULL,
    email        TEXT,
    corridor_id  TEXT NOT NULL REFERENCES clean.corridors(corridor_id),
    signup_date  DATE NOT NULL,
    channel      TEXT NOT NULL CHECK (channel IN ('organic', 'referral', 'paid_social', 'agent', 'unknown')),
    kyc_status   TEXT NOT NULL CHECK (kyc_status IN ('verified', 'pending', 'rejected'))
);

CREATE TABLE clean.transactions (
    transaction_id    INTEGER PRIMARY KEY,
    customer_id       INTEGER NOT NULL REFERENCES clean.customers(customer_id),
    corridor_id       TEXT NOT NULL REFERENCES clean.corridors(corridor_id),
    created_at        TIMESTAMP NOT NULL,
    payout_method     TEXT NOT NULL CHECK (payout_method IN ('bank', 'ewallet', 'cash_pickup', 'unknown')),
    amount_usd        NUMERIC(12, 2) NOT NULL CHECK (amount_usd > 0),
    send_amount       NUMERIC(14, 2) NOT NULL,
    currency          TEXT NOT NULL,
    applied_rate_php  NUMERIC(12, 4) NOT NULL,
    fee_usd           NUMERIC(10, 2) NOT NULL,
    partner_cost_usd  NUMERIC(10, 2) NOT NULL,
    status            TEXT NOT NULL CHECK (status IN ('completed', 'failed', 'pending')),
    failure_reason    TEXT,
    CHECK (status = 'failed' OR failure_reason IS NULL)
);

CREATE TABLE clean.support_tickets (
    ticket_id       INTEGER PRIMARY KEY,
    transaction_id  INTEGER NOT NULL REFERENCES clean.transactions(transaction_id),
    customer_id     INTEGER NOT NULL REFERENCES clean.customers(customer_id),
    created_at      TIMESTAMP NOT NULL,
    category        TEXT NOT NULL CHECK (category IN ('where_is_my_money', 'refund', 'kyc', 'fx_rate', 'other'))
);

\copy clean.corridors FROM 'data/clean/corridors.csv' WITH (FORMAT csv, HEADER true);
\copy clean.fx_rates FROM 'data/clean/fx_rates.csv' WITH (FORMAT csv, HEADER true);
\copy clean.customers FROM 'data/clean/customers.csv' WITH (FORMAT csv, HEADER true);
\copy clean.transactions FROM 'data/clean/transactions.csv' WITH (FORMAT csv, HEADER true);
\copy clean.support_tickets FROM 'data/clean/support_tickets.csv' WITH (FORMAT csv, HEADER true);