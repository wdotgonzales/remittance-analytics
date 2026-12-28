-- Question 1: which corridors drive revenue and margin? (completed transfers only)
-- revenue = fee + amount * FX margin; margin = revenue - partner cost

-- A. Corridor ranking
WITH corridor_totals AS (
    SELECT t.corridor_id,
           COUNT(*) AS completed_count,
           SUM(t.fee_usd + t.amount_usd * c.fx_margin_pct) AS revenue_usd,
           SUM(t.fee_usd + t.amount_usd * c.fx_margin_pct - t.partner_cost_usd) AS margin_usd
    FROM clean.transactions t
    JOIN clean.corridors c ON c.corridor_id = t.corridor_id
    WHERE t.status = 'completed'
    GROUP BY t.corridor_id
)
SELECT corridor_id,
       completed_count,
       ROUND(revenue_usd, 2) AS revenue_usd,
       ROUND(margin_usd, 2) AS margin_usd,
       ROUND(margin_usd / SUM(margin_usd) OVER () * 100, 2) AS margin_share_pct,
       RANK() OVER (ORDER BY margin_usd DESC) AS margin_rank
FROM corridor_totals
ORDER BY margin_rank;

-- B. Monthly margin, month-over-month growth and 3-month rolling average
WITH monthly AS (
    SELECT TO_CHAR(t.created_at, 'YYYY-MM') AS month,
           SUM(t.fee_usd + t.amount_usd * c.fx_margin_pct - t.partner_cost_usd) AS margin_usd
    FROM clean.transactions t
    JOIN clean.corridors c ON c.corridor_id = t.corridor_id
    WHERE t.status = 'completed'
    GROUP BY 1
),
with_window AS (
    SELECT month,
           margin_usd,
           LAG(margin_usd) OVER (ORDER BY month) AS previous_margin_usd,
           -- the first two months average fewer than three values
           AVG(margin_usd) OVER (ORDER BY month ROWS BETWEEN 2 PRECEDING AND CURRENT ROW) AS rolling_3m_avg
    FROM monthly
)
SELECT month,
       ROUND(margin_usd, 2) AS margin_usd,
       ROUND(previous_margin_usd, 2) AS previous_margin_usd,
       ROUND((margin_usd - previous_margin_usd) / NULLIF(previous_margin_usd, 0) * 100, 2) AS growth_pct,
       ROUND(rolling_3m_avg, 2) AS rolling_3m_avg
FROM with_window
ORDER BY month;
