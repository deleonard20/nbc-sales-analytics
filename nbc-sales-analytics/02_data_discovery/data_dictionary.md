# Data Dictionary

## fact_transactions (12,120 rows)
| Column | Type | Description |
|---|---|---|
| transaction_id | VARCHAR | Primary key |
| order_date | DATE | Tanggal order |
| distributor_id | VARCHAR | FK ke dim_distributors |
| region_id | CHAR(3) | FK ke dim_regions |
| channel_id | CHAR(4) | FK ke dim_channels |
| sku_id | VARCHAR | FK ke dim_skus |
| qty_ordered | INTEGER | Jumlah unit dipesan |
| unit_price | INTEGER | Harga jual per unit (Rp) |
| discount_pct | NUMERIC | Persentase diskon |
| discount_amount | INTEGER | Nilai diskon (Rp) |
| gross_revenue | BIGINT | qty x unit_price |
| net_revenue | BIGINT | gross_revenue - discount_amount |
| cogs | BIGINT | qty x unit_hpp |
| gross_profit | BIGINT | net_revenue - cogs |
| is_return | SMALLINT | 1 = ada retur |
| return_qty | INTEGER | Jumlah unit retur |
| return_amount | INTEGER | Nilai retur (Rp) |

## dim_distributors (114 rows)
| Column | Type | Description |
|---|---|---|
| distributor_id | VARCHAR | Primary key |
| distributor_name | VARCHAR | Nama perusahaan distributor |
| region_id | CHAR(3) | FK ke dim_regions |
| channel_id | CHAR(4) | FK ke dim_channels |
| tier | VARCHAR | Gold / Silver / Bronze |
| join_date | DATE | Tanggal bergabung |
| is_active | SMALLINT | 1=aktif, 0=churn |

## dim_skus (10 rows)
| Column | Type | Description |
|---|---|---|
| sku_id | VARCHAR | Primary key |
| sku_name | VARCHAR | Nama produk |
| category | VARCHAR | Sparkling/Tea/Isotonic/Mineral/Energy |
| unit_hpp | INTEGER | Harga pokok produksi per unit (Rp) |
| unit_hrg | INTEGER | Harga jual normal per unit (Rp) |