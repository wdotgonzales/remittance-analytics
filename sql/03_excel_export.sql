-- Remove exact duplicate rows from raw.transactions
with step_1a as (
    select distinct
        t.transaction_id,
        t.customer_id,
        t.corridor_id,
        t.created_at,
        t.payout_method,
        t.amount_usd,
        t.fee_usd,
        t.partner_cost_usd,
        t.status
    from raw.transactions t
),
-- Convert created_at to a timestamp, using a different format rule for each style
step_1b as (
    select
        transaction_id,
        customer_id,
        corridor_id,
        case
            -- Matches '2026-03-27 09:59:35' (YYYY-MM-DD HH24:MI:SS)
            when created_at ~ '^\d{4}-\d{2}-\d{2}' then to_timestamp(created_at, 'YYYY-MM-DD HH24:MI:SS')::timestamp
            -- Matches '17/05/2025 20:49' (DD/MM/YYYY HH24:MI)
            when created_at ~ '^\d{2}/\d{2}/\d{4}' then to_timestamp(created_at, 'DD/MM/YYYY HH24:MI')::timestamp
            else null
        end as created_at,
        payout_method,
        amount_usd,
        fee_usd,
        partner_cost_usd,
        status
    from step_1a
),
-- Keep only November 2026, using a start date (inclusive) and an end date (exclusive)
step_1c as (
	select * from step_1b where created_at >= '2026-11-01 00:00:00.000' and created_at < '2026-12-01 00:00:00.000'
),
-- Clean status, amount_usd and payout_method
step_1d as (
	select
        transaction_id,
        customer_id,
        corridor_id,
       	created_at,
        CASE 
	        WHEN payout_method IS NULL OR TRIM(payout_method) = '' THEN 'unknown' 
	        ELSE payout_method 
        END AS payout_method,
        nullif(regexp_replace(trim(amount_usd), '[$,]', '', 'g'), '')::numeric(18, 2) as amount_usd,
       	fee_usd::numeric as fee_usd,
        partner_cost_usd:: numeric as partner_cost_usd,
        trim(lower(status)) as status
    from
		step_1c 
)
select 
    transaction_id,
   	customer_id,
    corridor_id,
    created_at,
    payout_method,
    amount_usd,
    fee_usd,
    partner_cost_usd,
    status
from step_1d;

