-- ============================================================
-- NBC Sales Analytics -- Layer 2: RFM Distributor Segmentation
-- Teknik: Segmentation Analysis (RFM B2B)
-- Menjawab: "Distributor mana yang paling valuable, dan siapa
--            yang mulai menghilang?"
-- ============================================================
-- Snapshot date: 2024-06-30 (hari terakhir data)
-- ============================================================

-- ── 2.1 HITUNG RFM RAW METRICS ───────────────────────────────

WITH snapshot_date AS (
    SELECT DATE '2024-06-30' AS snap
),

rfm_raw AS (
    SELECT
        t.distributor_id,
        d.distributor_name,
        d.region_id,
        r.region_name,
        d.tier,
        ch.channel_name,

        -- RECENCY: hari sejak order terakhir
        (SELECT snap FROM snapshot_date) - MAX(t.order_date)
                                                          AS recency_days,

        -- FREQUENCY: jumlah transaksi (order lines)
        COUNT(t.transaction_id)                           AS frequency,

        -- MONETARY: total net revenue selama periode
        SUM(t.net_revenue)                                AS monetary,

        -- Tambahan metrics untuk context
        SUM(t.gross_profit)                               AS total_gross_profit,
        ROUND(SUM(t.gross_profit)::NUMERIC
              / NULLIF(SUM(t.net_revenue), 0) * 100, 2)  AS gross_margin_pct,
        ROUND(AVG(t.discount_pct) * 100, 2)              AS avg_discount_pct,
        SUM(CASE WHEN t.is_return = 1 THEN 1 ELSE 0 END) AS n_retur,
        MIN(t.order_date)                                 AS first_order,
        MAX(t.order_date)                                 AS last_order

    FROM fact_transactions t
    JOIN dim_distributors d  ON t.distributor_id = d.distributor_id
    JOIN dim_regions r       ON t.region_id = r.region_id
    JOIN dim_channels ch     ON t.channel_id = ch.channel_id
    GROUP BY
        t.distributor_id, d.distributor_name,
        d.region_id, r.region_name,
        d.tier, ch.channel_name
),

-- ── 2.2 SCORING R, F, M (Quintile 1-5) ─────────────────────
-- Recency: semakin KECIL hari = semakin baik = skor tinggi
-- Frequency & Monetary: semakin BESAR = semakin baik = skor tinggi

rfm_scored AS (
    SELECT *,
        -- R Score: rendah recency_days = skor 5
        NTILE(5) OVER (ORDER BY recency_days DESC)        AS r_score,
        -- F Score
        NTILE(5) OVER (ORDER BY frequency ASC)            AS f_score,
        -- M Score
        NTILE(5) OVER (ORDER BY monetary ASC)             AS m_score
    FROM rfm_raw
),

-- ── 2.3 COMPOSITE SCORE & SEGMENTASI ────────────────────────

rfm_segmented AS (
    SELECT *,
        ROUND((r_score + f_score + m_score)::NUMERIC / 3, 2) AS rfm_avg_score,
        CONCAT(r_score::TEXT, f_score::TEXT, m_score::TEXT)  AS rfm_cell,

        CASE
            -- Champions: beli baru-baru ini, sering, dan besar
            WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4
                THEN 'Champions'

            -- Loyal: frekuensi tinggi meski monetary sedang
            WHEN f_score >= 4 AND m_score >= 3
                THEN 'Loyal'

            -- Potential Loyalist: recency bagus, frekuensi sedang
            WHEN r_score >= 3 AND f_score >= 2 AND m_score >= 2
                THEN 'Potential Loyalist'

            -- At Risk: dulu bagus tapi sekarang jarang order
            WHEN r_score <= 2 AND f_score >= 3
                THEN 'At Risk'

            -- Cannot Lose: dulu high-value, sekarang tidak aktif
            WHEN r_score = 1 AND m_score >= 4
                THEN 'Cannot Lose'

            -- Hibernating: recency buruk, semua metrik rendah
            WHEN r_score <= 2 AND f_score <= 2
                THEN 'Hibernating'

            -- New Customer: baru bergabung
            WHEN r_score >= 4 AND f_score <= 2
                THEN 'New Customer'

            ELSE 'Needs Attention'
        END AS rfm_segment
    FROM rfm_scored
)

-- ── 2.4 OUTPUT UTAMA: Tabel RFM lengkap per distributor ──────
SELECT
    distributor_id,
    distributor_name,
    region_name,
    tier,
    channel_name,
    recency_days,
    frequency,
    monetary,
    total_gross_profit,
    gross_margin_pct,
    avg_discount_pct,
    n_retur,
    r_score,
    f_score,
    m_score,
    rfm_avg_score,
    rfm_cell,
    rfm_segment,
    first_order,
    last_order
FROM rfm_segmented
ORDER BY rfm_avg_score DESC, monetary DESC;


-- ── 2.5 SEGMENT SUMMARY ──────────────────────────────────────
-- Digunakan untuk donut/bar chart segmen di Power BI

WITH snapshot_date AS (SELECT DATE '2024-06-30' AS snap),
rfm_raw AS (
    SELECT t.distributor_id,
        (SELECT snap FROM snapshot_date) - MAX(t.order_date) AS recency_days,
        COUNT(t.transaction_id)  AS frequency,
        SUM(t.net_revenue)       AS monetary
    FROM fact_transactions t
    GROUP BY t.distributor_id
),
rfm_scored AS (
    SELECT *,
        NTILE(5) OVER (ORDER BY recency_days DESC) AS r_score,
        NTILE(5) OVER (ORDER BY frequency ASC)     AS f_score,
        NTILE(5) OVER (ORDER BY monetary ASC)      AS m_score
    FROM rfm_raw
),
rfm_segmented AS (
    SELECT *,
        CASE
            WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4 THEN 'Champions'
            WHEN f_score >= 4 AND m_score >= 3                   THEN 'Loyal'
            WHEN r_score >= 3 AND f_score >= 2 AND m_score >= 2  THEN 'Potential Loyalist'
            WHEN r_score <= 2 AND f_score >= 3                   THEN 'At Risk'
            WHEN r_score = 1  AND m_score >= 4                   THEN 'Cannot Lose'
            WHEN r_score <= 2 AND f_score <= 2                   THEN 'Hibernating'
            WHEN r_score >= 4 AND f_score <= 2                   THEN 'New Customer'
            ELSE 'Needs Attention'
        END AS rfm_segment
    FROM rfm_scored
)
SELECT
    rfm_segment,
    COUNT(*)                                              AS n_distributor,
    ROUND(COUNT(*)::NUMERIC / SUM(COUNT(*)) OVER () * 100, 1)
                                                          AS pct_distributor,
    SUM(monetary)                                         AS total_monetary,
    ROUND(SUM(monetary)::NUMERIC / SUM(SUM(monetary)) OVER () * 100, 1)
                                                          AS pct_revenue,
    ROUND(AVG(monetary))                                  AS avg_monetary_per_dist,
    ROUND(AVG(frequency), 1)                              AS avg_frequency,
    ROUND(AVG(recency_days), 0)                           AS avg_recency_days
FROM rfm_segmented
GROUP BY rfm_segment
ORDER BY total_monetary DESC;


-- ── 2.6 REVENUE AT RISK: Distributor "At Risk" + "Cannot Lose" ──
-- Digunakan untuk quantify potensi revenue leakage di Power BI

WITH snapshot_date AS (SELECT DATE '2024-06-30' AS snap),
rfm_raw AS (
    SELECT t.distributor_id, d.distributor_name, r.region_name, d.tier,
        (SELECT snap FROM snapshot_date) - MAX(t.order_date) AS recency_days,
        COUNT(t.transaction_id)  AS frequency,
        SUM(t.net_revenue)       AS monetary,
        SUM(t.gross_profit)      AS total_gp
    FROM fact_transactions t
    JOIN dim_distributors d ON t.distributor_id = d.distributor_id
    JOIN dim_regions r       ON t.region_id = r.region_id
    GROUP BY t.distributor_id, d.distributor_name, r.region_name, d.tier
),
rfm_scored AS (
    SELECT *,
        NTILE(5) OVER (ORDER BY recency_days DESC) AS r_score,
        NTILE(5) OVER (ORDER BY frequency ASC)     AS f_score,
        NTILE(5) OVER (ORDER BY monetary ASC)      AS m_score
    FROM rfm_raw
)
SELECT
    distributor_id,
    distributor_name,
    region_name,
    tier,
    recency_days,
    frequency,
    monetary                                              AS historical_revenue,
    total_gp                                              AS historical_gp,
    -- Annualized revenue estimate (proyeksikan ke 12 bulan)
    ROUND(monetary::NUMERIC / 18 * 12)                    AS annualized_revenue_est,
    CASE
        WHEN r_score <= 2 AND f_score >= 3 THEN 'At Risk'
        WHEN r_score = 1  AND m_score >= 4 THEN 'Cannot Lose'
    END AS segment_risiko
FROM rfm_scored
WHERE
    (r_score <= 2 AND f_score >= 3)   -- At Risk
    OR (r_score = 1 AND m_score >= 4) -- Cannot Lose
ORDER BY monetary DESC;
