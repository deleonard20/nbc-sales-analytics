-- ============================================================
-- NBC Sales Analytics -- Layer 1: Sales Performance Analysis
-- Teknik: Descriptive Analysis + Trend Analysis
-- Menjawab: "Bagaimana performa penjualan NBC?"
-- ============================================================

-- ── 1.1 EXECUTIVE SUMMARY: Revenue & Profit Overview ────────
-- Digunakan untuk KPI cards di Power BI (card visual)

SELECT
    COUNT(DISTINCT transaction_id)                        AS total_transaksi,
    COUNT(DISTINCT distributor_id)                        AS total_distributor_aktif,
    SUM(net_revenue)                                      AS total_net_revenue,
    SUM(gross_profit)                                     AS total_gross_profit,
    ROUND(SUM(gross_profit)::NUMERIC / NULLIF(SUM(net_revenue), 0) * 100, 2)
                                                          AS gross_margin_pct,
    SUM(discount_amount)                                  AS total_diskon,
    ROUND(SUM(discount_amount)::NUMERIC / NULLIF(SUM(gross_revenue), 0) * 100, 2)
                                                          AS diskon_rate_pct,
    SUM(return_amount)                                    AS total_retur,
    ROUND(SUM(return_amount)::NUMERIC / NULLIF(SUM(gross_revenue), 0) * 100, 2)
                                                          AS retur_rate_pct
FROM fact_transactions;


-- ── 1.2 MONTHLY REVENUE TREND ────────────────────────────────
-- Digunakan untuk line chart trend di Power BI

SELECT
    TO_CHAR(order_date, 'YYYY-MM')                        AS bulan,
    DATE_TRUNC('month', order_date)                       AS bulan_date,
    SUM(net_revenue)                                      AS net_revenue,
    SUM(gross_profit)                                     AS gross_profit,
    ROUND(SUM(gross_profit)::NUMERIC / NULLIF(SUM(net_revenue), 0) * 100, 2)
                                                          AS gross_margin_pct,
    COUNT(DISTINCT distributor_id)                        AS distributor_aktif,
    -- MoM Growth menggunakan LAG window function
    LAG(SUM(net_revenue)) OVER (ORDER BY DATE_TRUNC('month', order_date))
                                                          AS prev_month_revenue,
    ROUND(
        (SUM(net_revenue) - LAG(SUM(net_revenue)) OVER (ORDER BY DATE_TRUNC('month', order_date)))
        ::NUMERIC
        / NULLIF(LAG(SUM(net_revenue)) OVER (ORDER BY DATE_TRUNC('month', order_date)), 0) * 100
    , 2)                                                  AS mom_growth_pct
FROM fact_transactions
GROUP BY TO_CHAR(order_date, 'YYYY-MM'), DATE_TRUNC('month', order_date)
ORDER BY bulan_date;


-- ── 1.3 REVENUE BY REGION ─────────────────────────────────────
-- Digunakan untuk bar chart regional di Power BI

SELECT
    r.region_name,
    COUNT(DISTINCT t.distributor_id)                      AS n_distributor,
    SUM(t.net_revenue)                                    AS net_revenue,
    SUM(t.gross_profit)                                   AS gross_profit,
    ROUND(SUM(t.gross_profit)::NUMERIC / NULLIF(SUM(t.net_revenue), 0) * 100, 2)
                                                          AS gross_margin_pct,
    -- Kontribusi % terhadap total
    ROUND(SUM(t.net_revenue)::NUMERIC
          / SUM(SUM(t.net_revenue)) OVER () * 100, 2)    AS revenue_share_pct,
    -- Rank
    RANK() OVER (ORDER BY SUM(t.net_revenue) DESC)        AS revenue_rank
FROM fact_transactions t
JOIN dim_regions r ON t.region_id = r.region_id
GROUP BY r.region_name
ORDER BY net_revenue DESC;


-- ── 1.4 REVENUE BY CHANNEL ────────────────────────────────────

SELECT
    ch.channel_name,
    SUM(t.net_revenue)                                    AS net_revenue,
    SUM(t.gross_profit)                                   AS gross_profit,
    ROUND(SUM(t.gross_profit)::NUMERIC / NULLIF(SUM(t.net_revenue), 0) * 100, 2)
                                                          AS gross_margin_pct,
    ROUND(SUM(t.net_revenue)::NUMERIC
          / SUM(SUM(t.net_revenue)) OVER () * 100, 2)    AS revenue_share_pct,
    ROUND(AVG(t.discount_pct) * 100, 2)                  AS avg_discount_pct
FROM fact_transactions t
JOIN dim_channels ch ON t.channel_id = ch.channel_id
GROUP BY ch.channel_name
ORDER BY net_revenue DESC;


-- ── 1.5 REVENUE BY SKU / KATEGORI ────────────────────────────
-- Pareto analysis: 80% revenue dari berapa SKU?

WITH sku_revenue AS (
    SELECT
        s.sku_name,
        s.category,
        SUM(t.net_revenue)                                AS net_revenue,
        SUM(t.gross_profit)                               AS gross_profit,
        ROUND(SUM(t.gross_profit)::NUMERIC / NULLIF(SUM(t.net_revenue), 0) * 100, 2)
                                                          AS gross_margin_pct,
        SUM(t.qty_ordered)                                AS total_qty
    FROM fact_transactions t
    JOIN dim_skus s ON t.sku_id = s.sku_id
    GROUP BY s.sku_name, s.category
),
pareto AS (
    SELECT *,
        ROUND(net_revenue::NUMERIC / SUM(net_revenue) OVER () * 100, 2)
                                                          AS revenue_share_pct,
        ROUND(SUM(net_revenue) OVER (ORDER BY net_revenue DESC)::NUMERIC
              / SUM(net_revenue) OVER () * 100, 2)        AS cumulative_pct,
        RANK() OVER (ORDER BY net_revenue DESC)           AS revenue_rank
    FROM sku_revenue
)
SELECT * FROM pareto ORDER BY revenue_rank;


-- ── 1.6 YoY COMPARISON: 2023 vs H1 2024 ─────────────────────
-- Annualized comparison untuk storytelling

WITH yearly AS (
    SELECT
        EXTRACT(YEAR FROM order_date)::INT                AS tahun,
        r.region_name,
        SUM(t.net_revenue)                                AS net_revenue,
        SUM(t.gross_profit)                               AS gross_profit
    FROM fact_transactions t
    JOIN dim_regions r ON t.region_id = r.region_id
    WHERE EXTRACT(YEAR FROM order_date) IN (2023, 2024)
    GROUP BY EXTRACT(YEAR FROM order_date), r.region_name
)
SELECT
    region_name,
    MAX(CASE WHEN tahun = 2023 THEN net_revenue END)      AS revenue_2023,
    MAX(CASE WHEN tahun = 2024 THEN net_revenue END)      AS revenue_2024_h1,
    ROUND(
        (MAX(CASE WHEN tahun = 2024 THEN net_revenue END)
         - MAX(CASE WHEN tahun = 2023 THEN net_revenue END))
        ::NUMERIC
        / NULLIF(MAX(CASE WHEN tahun = 2023 THEN net_revenue END), 0) * 100
    , 2)                                                  AS yoy_growth_pct
FROM yearly
GROUP BY region_name
ORDER BY revenue_2023 DESC NULLS LAST;
