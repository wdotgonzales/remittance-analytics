-- Question 2: how often do transfers fail, why, and what does it cost?
-- failure rate = failed transfers / all transfers (pending included)

-- A. Failures by reason
SELECT failure_reason,
       COUNT(*) AS failed_count,
       ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS share_of_failures_pct
FROM clean.transactions
WHERE status = 'failed'
GROUP BY failure_reason
ORDER BY failed_count DESC;

-- B. Failure rate by payout method
SELECT payout_method,
       COUNT(*) AS total_count,
       COUNT(*) FILTER (WHERE status = 'failed') AS failed_count,
       ROUND(COUNT(*) FILTER (WHERE status = 'failed') * 100.0 / COUNT(*), 2) AS failure_rate_pct
FROM clean.transactions
GROUP BY payout_method
ORDER BY failure_rate_pct DESC;

-- C. Failure rate by corridor
SELECT corridor_id,
       COUNT(*) AS total_count,
       COUNT(*) FILTER (WHERE status = 'failed') AS failed_count,
       ROUND(COUNT(*) FILTER (WHERE status = 'failed') * 100.0 / COUNT(*), 2) AS failure_rate_pct
FROM clean.transactions
GROUP BY corridor_id
ORDER BY failure_rate_pct DESC;

-- D. Weekly failure rate (weeks start on Monday)
SELECT DATE_TRUNC('week', created_at)::date AS week_start,
       COUNT(*) AS total_count,
       COUNT(*) FILTER (WHERE status = 'failed') AS failed_count,
       ROUND(COUNT(*) FILTER (WHERE status = 'failed') * 100.0 / COUNT(*), 2) AS failure_rate_pct
FROM clean.transactions
GROUP BY 1
ORDER BY 1;

-- E. Spike week (2026-08-10) against all other weeks, by payout method
WITH flagged AS (
    SELECT payout_method,
           status,
           DATE_TRUNC('week', created_at)::date = DATE '2026-08-10' AS is_spike
    FROM clean.transactions
)
SELECT payout_method,
       COUNT(*) FILTER (WHERE is_spike) AS spike_total,
       ROUND(COUNT(*) FILTER (WHERE is_spike AND status = 'failed') * 100.0
             / NULLIF(COUNT(*) FILTER (WHERE is_spike), 0), 2) AS spike_rate_pct,
       ROUND(COUNT(*) FILTER (WHERE NOT is_spike AND status = 'failed') * 100.0
             / NULLIF(COUNT(*) FILTER (WHERE NOT is_spike), 0), 2) AS other_weeks_rate_pct
FROM flagged
GROUP BY payout_method
ORDER BY spike_rate_pct DESC;

-- F. Reason mix: spike week against all other weeks (failed only)
WITH by_reason AS (
    SELECT failure_reason,
           COUNT(*) FILTER (WHERE DATE_TRUNC('week', created_at)::date = DATE '2026-08-10') AS spike_failed,
           COUNT(*) FILTER (WHERE DATE_TRUNC('week', created_at)::date <> DATE '2026-08-10') AS other_failed
    FROM clean.transactions
    WHERE status = 'failed'
    GROUP BY failure_reason
)
SELECT failure_reason,
       spike_failed,
       ROUND(spike_failed * 100.0 / NULLIF(SUM(spike_failed) OVER (), 0), 2) AS spike_share_pct,
       ROUND(other_failed * 100.0 / NULLIF(SUM(other_failed) OVER (), 0), 2) AS other_weeks_share_pct
FROM by_reason
ORDER BY spike_failed DESC;

-- G. Revenue and margin missed on failed transfers (an upper bound: some were retried)
SELECT t.failure_reason,
       COUNT(*) AS failed_count,
       ROUND(SUM(t.fee_usd + t.amount_usd * c.fx_margin_pct), 2) AS missed_revenue_usd,
       ROUND(SUM(t.fee_usd + t.amount_usd * c.fx_margin_pct - t.partner_cost_usd), 2) AS missed_margin_usd
FROM clean.transactions t
JOIN clean.corridors c ON c.corridor_id = t.corridor_id
WHERE t.status = 'failed'
GROUP BY t.failure_reason
ORDER BY missed_revenue_usd DESC;
