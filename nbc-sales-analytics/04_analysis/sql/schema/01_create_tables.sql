-- ============================================================
-- NBC (Nusantara Beverages Co.) -- Sales Analytics Project
-- Schema: DDL v1.0
-- Author: Deleonard Simanjorang
-- Date  : 2024-07
-- ============================================================

-- Drop jika sudah ada (urutan FK-safe)
DROP TABLE IF EXISTS fact_transactions CASCADE;
DROP TABLE IF EXISTS dim_distributors  CASCADE;
DROP TABLE IF EXISTS dim_skus          CASCADE;
DROP TABLE IF EXISTS dim_channels      CASCADE;
DROP TABLE IF EXISTS dim_regions       CASCADE;

-- ── DIMENSION: REGION ────────────────────────────────────────
CREATE TABLE dim_regions (
    region_id   CHAR(3)      PRIMARY KEY,
    region_name VARCHAR(100) NOT NULL
);

COMMENT ON TABLE  dim_regions              IS 'Master wilayah distribusi NBC';
COMMENT ON COLUMN dim_regions.region_id    IS 'Kode region: R01-R08';
COMMENT ON COLUMN dim_regions.region_name  IS 'Nama provinsi / wilayah';

-- ── DIMENSION: CHANNEL ───────────────────────────────────────
CREATE TABLE dim_channels (
    channel_id   CHAR(4)      PRIMARY KEY,
    channel_name VARCHAR(100) NOT NULL
);

COMMENT ON TABLE  dim_channels               IS 'Master channel distribusi';
COMMENT ON COLUMN dim_channels.channel_id    IS 'CH01=Modern Trade, CH02=General Trade, CH03=HoReCa, CH04=E-commerce';

-- ── DIMENSION: SKU ───────────────────────────────────────────
CREATE TABLE dim_skus (
    sku_id      VARCHAR(10)  PRIMARY KEY,
    sku_name    VARCHAR(150) NOT NULL,
    category    VARCHAR(50)  NOT NULL,
    unit_hpp    INTEGER      NOT NULL,   -- Harga Pokok Produksi (Rp)
    unit_hrg    INTEGER      NOT NULL,   -- Harga jual ke distributor (Rp)
    launch_date DATE,
    is_active   SMALLINT     NOT NULL DEFAULT 1
);

COMMENT ON TABLE  dim_skus           IS 'Master produk NBC';
COMMENT ON COLUMN dim_skus.unit_hpp  IS 'Cost per unit (Rp) -- digunakan untuk hitung gross profit';
COMMENT ON COLUMN dim_skus.unit_hrg  IS 'Harga jual normal sebelum diskon (Rp)';

-- ── DIMENSION: DISTRIBUTOR ────────────────────────────────────
CREATE TABLE dim_distributors (
    distributor_id   VARCHAR(10)  PRIMARY KEY,
    distributor_name VARCHAR(150) NOT NULL,
    region_id        CHAR(3)      NOT NULL REFERENCES dim_regions(region_id),
    channel_id       CHAR(4)      NOT NULL REFERENCES dim_channels(channel_id),
    tier             VARCHAR(10)  NOT NULL CHECK (tier IN ('Gold','Silver','Bronze')),
    join_date        DATE         NOT NULL,
    city             VARCHAR(100),
    is_active        SMALLINT     NOT NULL DEFAULT 1
);

COMMENT ON TABLE  dim_distributors            IS 'Master distributor / mitra dagang NBC';
COMMENT ON COLUMN dim_distributors.tier       IS 'Gold=volume tinggi, Silver=medium, Bronze=kecil';
COMMENT ON COLUMN dim_distributors.is_active  IS '1=aktif, 0=tidak aktif / churn';

-- ── FACT: TRANSACTIONS ────────────────────────────────────────
CREATE TABLE fact_transactions (
    transaction_id  VARCHAR(15)    PRIMARY KEY,
    order_date      DATE           NOT NULL,
    distributor_id  VARCHAR(10)    NOT NULL REFERENCES dim_distributors(distributor_id),
    region_id       CHAR(3)        NOT NULL REFERENCES dim_regions(region_id),
    channel_id      CHAR(4)        NOT NULL REFERENCES dim_channels(channel_id),
    sku_id          VARCHAR(10)    NOT NULL REFERENCES dim_skus(sku_id),

    -- Volume
    qty_ordered     INTEGER        NOT NULL,

    -- Pricing
    unit_price      INTEGER        NOT NULL,   -- Rp per unit (before discount)
    discount_pct    NUMERIC(6,4)   NOT NULL DEFAULT 0,
    discount_amount INTEGER        NOT NULL DEFAULT 0,
    gross_revenue   BIGINT         NOT NULL,   -- qty * unit_price
    net_revenue     BIGINT         NOT NULL,   -- gross_revenue - discount_amount

    -- Profitability
    cogs            BIGINT         NOT NULL,   -- qty * unit_hpp
    gross_profit    BIGINT         NOT NULL,   -- net_revenue - cogs

    -- Returns
    is_return       SMALLINT       NOT NULL DEFAULT 0,
    return_qty      INTEGER        NOT NULL DEFAULT 0,
    return_amount   INTEGER        NOT NULL DEFAULT 0
);

-- Index untuk query performa
CREATE INDEX idx_txn_order_date     ON fact_transactions(order_date);
CREATE INDEX idx_txn_distributor    ON fact_transactions(distributor_id);
CREATE INDEX idx_txn_region         ON fact_transactions(region_id);
CREATE INDEX idx_txn_channel        ON fact_transactions(channel_id);
CREATE INDEX idx_txn_sku            ON fact_transactions(sku_id);
CREATE INDEX idx_txn_date_region    ON fact_transactions(order_date, region_id);

COMMENT ON TABLE  fact_transactions                IS 'Tabel transaksi penjualan NBC ke distributor (Jan 2023 - Jun 2024)';
COMMENT ON COLUMN fact_transactions.gross_revenue  IS 'Revenue sebelum diskon: qty * unit_price';
COMMENT ON COLUMN fact_transactions.net_revenue    IS 'Revenue setelah diskon: gross_revenue - discount_amount';
COMMENT ON COLUMN fact_transactions.gross_profit   IS 'Gross profit: net_revenue - cogs';
COMMENT ON COLUMN fact_transactions.is_return      IS '1 = ada retur pada transaksi ini';
