-- ============================================================
-- NBC Sales Analytics -- Layer 3: Revenue Leakage Analysis
-- Teknik: Root Cause Analysis versi Revenue
-- Menjawab: "Dari total potensi revenue, berapa yang hilang
--            dan di mana titik kebocorannya?"
-- ============================================================

-- ── 3.1 REVENUE WATERFALL: Potensi vs Aktual ─────────────────
-- Gross Revenue -> Diskon -> Retur -> Net Revenue -> COGS -> Gross Profit
-- Digunakan untuk waterfall chart di Power BI

SELECT
    'Gross Revenue (Potensi)'                             AS komponen,
    1                                                     AS urutan,
    SUM(gross_revenue)                                    AS nilai,
    NULL                                                  AS pct_dari_gross
FROM fact_transactions

UNION ALL

SELECT
    'Diskon Diberikan',
    2,
    -SUM(discount_amount),
    ROUND(-SUM(discount_amount)::NUMERIC / NULLIF((SELECT SUM(gross_revenue) FROM fact_transactions), 0) * 100, 2)
FROM fact_transactions

UNION ALL

SELECT
    'Gross Revenue setelah Diskon',
    3,
    SUM(net_revenue),
    ROUND(SUM(net_revenue)::NUMERIC / NULLIF((SELECT SUM(gross_revenue) FROM fact_transactions), 0) * 100, 2)
FROM fact_transactions

UNION ALL

SELECT
    'Retur Barang',
    4,
    -SUM(return_amount),
    ROUND(-SUM(return_amount)::NUMERIC / NULLIF((SELECT SUM(gross_revenue) FROM fact_transactions), 0) * 100, 2)
FROM fact_transactions

UNION ALL

SELECT
    'Net Revenue (Actual)',
    5,
    SUM(net_revenue) - SUM(return_amount),
    ROUND((SUM(net_revenue) - SUM(return_amount))::NUMERIC
          / NULLIF((SELECT SUM(gross_revenue) FROM fact_transactions), 0) * 100, 2)
FROM fact_transactions

UNION ALL

SELECT
    'COGS',
    6,
    -SUM(cogs),
    ROUND(-SUM(cogs)::NUMERIC / NULLIF((SELECT SUM(gross_revenue) FROM fact_transactions), 0) * 100, 2)
FROM fact_transactions

UNION ALL

SELECT
    'Gross Profit',
    7,
    SUM(gross_profit),
    ROUND(SUM(gross_profit)::NUMERIC / NULLIF((SELECT SUM(gross_revenue) FROM fact_transactions), 0) * 100, 2)
FROM fact_transactions

ORDER BY urutan;


-- ── 3.2 DISKON BERLEBIH: Siapa yang dapat diskon terbesar? ────
-- Distributor dengan avg_discount > 2x median diskon tier-nya

WITH tier_median AS (
    SELECT
        d.tier,
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY t.discount_pct)
                                                          AS median_discount
    FROM fact_transactions t
    JOIN dim_distributors d ON t.distributor_id = d.distributor_id
    GROUP BY d.tier
),
dist_discount AS (
    SELECT
        t.distributor_id,
        d.distributor_name,
        d.tier,
        r.region_name,
        ROUND(AVG(t.discount_pct) * 100, 2)              AS avg_discount_pct,
        SUM(t.discount_amount)                            AS total_diskon_diberikan,
        SUM(t.net_revenue)                                AS net_revenue,
        COUNT(t.transaction_id)                           AS n_transaksi
    FROM fact_transactions t
    JOIN dim_distributors d ON t.distributor_id = d.distributor_id
    JOIN dim_regions r       ON t.region_id = r.region_id
    GROUP BY t.distributor_id, d.distributor_name, d.tier, r.region_name
)
SELECT
    dd.*,
    ROUND(tm.median_discount * 100, 2)                    AS median_diskon_tier,
    ROUND((dd.avg_discount_pct / 100 - tm.median_discount)
          / NULLIF(tm.median_discount, 0) * 100, 1)       AS pct_diatas_median,
    -- Potensi recovery jika diskon diturunkan ke median tier
    ROUND((dd.avg_discount_pct / 100 - tm.median_discount)
          * dd.net_revenue)                               AS estimated_recovery_rp
FROM dist_discount dd
JOIN tier_median tm ON dd.tier = tm.tier
WHERE dd.avg_discount_pct / 100 > tm.median_discount * 1.5  -- 50% di atas median
ORDER BY estimated_recovery_rp DESC
LIMIT 20;


-- ── 3.3 RETUR ANALYSIS: SKU dan Region dengan retur tertinggi ─

WITH retur_by_sku AS (
    SELECT
        s.sku_name,
        s.category,
        COUNT(CASE WHEN t.is_return = 1 THEN 1 END)      AS n_transaksi_retur,
        COUNT(t.transaction_id)                           AS n_transaksi_total,
        ROUND(COUNT(CASE WHEN t.is_return = 1 THEN 1 END)::NUMERIC
              / COUNT(t.transaction_id) * 100, 2)         AS retur_rate_pct,
        SUM(t.return_amount)                              AS total_nilai_retur,
        SUM(t.net_revenue)                                AS net_revenue
    FROM fact_transactions t
    JOIN dim_skus s ON t.sku_id = s.sku_id
    GROUP BY s.sku_name, s.category
)
SELECT *,
    ROUND(total_nilai_retur::NUMERIC / NULLIF(net_revenue, 0) * 100, 2)
                                                          AS retur_value_pct
FROM retur_by_sku
WHERE n_transaksi_retur > 0
ORDER BY total_nilai_retur DESC;


-- ── 3.4 UNDERPERFORMING REGIONS: MoM Decline dua bulan berurut ─

WITH monthly_region AS (
    SELECT
        r.region_name,
        DATE_TRUNC('month', t.order_date)                 AS bulan,
        SUM(t.net_revenue)                                AS net_revenue
    FROM fact_transactions t
    JOIN dim_regions r ON t.region_id = r.region_id
    GROUP BY r.region_name, DATE_TRUNC('month', t.order_date)
),
with_growth AS (
    SELECT *,
        LAG(net_revenue) OVER (PARTITION BY region_name ORDER BY bulan)
                                                          AS prev_revenue,
        ROUND((net_revenue - LAG(net_revenue) OVER (PARTITION BY region_name ORDER BY bulan))
              ::NUMERIC
              / NULLIF(LAG(net_revenue) OVER (PARTITION BY region_name ORDER BY bulan), 0) * 100
        , 2)                                              AS mom_growth_pct
    FROM monthly_region
),
consecutive_decline AS (
    SELECT *,
        CASE WHEN mom_growth_pct < 0
             AND LAG(mom_growth_pct) OVER (PARTITION BY region_name ORDER BY bulan) < 0
             THEN 1 ELSE 0 END                            AS dua_bulan_turun
    FROM with_growth
)
SELECT
    region_name,
    TO_CHAR(bulan, 'YYYY-MM')                             AS bulan,
    net_revenue,
    prev_revenue,
    mom_growth_pct,
    dua_bulan_turun
FROM consecutive_decline
WHERE dua_bulan_turun = 1
ORDER BY region_name, bulan;


-- ── 3.5 RINGKASAN REVENUE LEAKAGE ────────────────────────────
-- Satu query untuk Power BI card: total kebocoran revenue

SELECT
    'Total Revenue Leakage'                               AS metrik,
    SUM(discount_amount) + SUM(return_amount)             AS total_leakage_rp,
    SUM(gross_revenue)                                    AS gross_revenue_potential,
    ROUND((SUM(discount_amount) + SUM(return_amount))::NUMERIC
          / NULLIF(SUM(gross_revenue), 0) * 100, 2)       AS leakage_pct,
    SUM(discount_amount)                                  AS leakage_dari_diskon,
    SUM(return_amount)                                    AS leakage_dari_retur,
    -- Estimasi recovery jika diskon dioptimalkan 30%
    ROUND(SUM(discount_amount) * 0.30)                    AS estimated_recovery_diskon,
    -- Estimasi recovery jika retur dikurangi 50%
    ROUND(SUM(return_amount) * 0.50)                      AS estimated_recovery_retur
FROM fact_transactions;
