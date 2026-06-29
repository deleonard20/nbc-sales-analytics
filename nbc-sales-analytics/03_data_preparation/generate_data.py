import pandas as pd
import numpy as np
from datetime import datetime, timedelta
import random
import os

np.random.seed(42)
random.seed(42)

# ── MASTER DIMENSIONS ─────────────────────────────────────────────────────────

regions = {
    'R01': 'Jawa Barat',
    'R02': 'Jawa Tengah',
    'R03': 'Jawa Timur',
    'R04': 'Sumatera Utara',
    'R05': 'Sumatera Selatan',
    'R06': 'Kalimantan Timur',
    'R07': 'Kalimantan Selatan',
    'R08': 'Sulawesi Selatan',
}

channels = {
    'CH01': 'Modern Trade',    # Alfamart, Indomaret, Hypermarket
    'CH02': 'General Trade',   # Warung, toko kelontong
    'CH03': 'HoReCa',          # Hotel, Restaurant, Cafe
    'CH04': 'E-commerce',      # Tokopedia, Shopee
}

skus = {
    'SKU001': {'name': 'NBC Sparkling Water 600ml',    'category': 'Sparkling',   'hpp': 3200,  'hrg': 5500},
    'SKU002': {'name': 'NBC Sparkling Water 1500ml',   'category': 'Sparkling',   'hpp': 5800,  'hrg': 9500},
    'SKU003': {'name': 'NBC Green Tea RTD 350ml',      'category': 'Tea',         'hpp': 2100,  'hrg': 4000},
    'SKU004': {'name': 'NBC Green Tea RTD 1000ml',     'category': 'Tea',         'hpp': 4500,  'hrg': 8000},
    'SKU005': {'name': 'NBC Isotonic Sport 500ml',     'category': 'Isotonic',    'hpp': 2800,  'hrg': 5000},
    'SKU006': {'name': 'NBC Isotonic Sport 1000ml',    'category': 'Isotonic',    'hpp': 4800,  'hrg': 8500},
    'SKU007': {'name': 'NBC Mineral Water 600ml',      'category': 'Mineral',     'hpp': 1200,  'hrg': 2500},
    'SKU008': {'name': 'NBC Mineral Water 1500ml',     'category': 'Mineral',     'hpp': 1800,  'hrg': 3500},
    'SKU009': {'name': 'NBC Mineral Water 19L',        'category': 'Mineral',     'hpp': 8500,  'hrg': 14000},
    'SKU010': {'name': 'NBC Energy Drink 250ml',       'category': 'Energy',      'hpp': 4200,  'hrg': 7000},
}

# ── DISTRIBUTOR MASTER ─────────────────────────────────────────────────────────

dist_names_base = [
    'PT Maju Jaya Distribusi', 'CV Sumber Rejeki', 'PT Nusantara Niaga',
    'CV Berkah Mandiri', 'PT Surya Agung Perdana', 'CV Citra Usaha',
    'PT Prima Distribusi', 'CV Karya Bersama', 'PT Anugerah Sejahtera',
    'CV Duta Niaga', 'PT Mandiri Perkasa', 'CV Usaha Maju Bersama',
    'PT Bintang Raya', 'CV Sinar Terang', 'PT Metro Distribusi',
    'CV Abadi Jaya', 'PT Fortuna Niaga', 'CV Sukses Makmur',
    'PT Gemilang Usaha', 'CV Pratama Distribusi',
]

distributors = []
dist_id = 1
for reg_code, reg_name in regions.items():
    n_dist = random.randint(10, 16)
    for i in range(n_dist):
        base = random.choice(dist_names_base)
        # tier affects baseline order frequency and volume
        tier = np.random.choice(['Gold', 'Silver', 'Bronze'], p=[0.2, 0.45, 0.35])
        join_date = datetime(2021, 1, 1) + timedelta(days=random.randint(0, 730))
        distributors.append({
            'distributor_id': f'D{dist_id:04d}',
            'distributor_name': f'{base} {reg_name.split()[0]}',
            'region_id': reg_code,
            'region_name': reg_name,
            'tier': tier,
            'channel_id': random.choice(list(channels.keys())),
            'join_date': join_date.strftime('%Y-%m-%d'),
            'city': reg_name,
            'is_active': 1 if random.random() > 0.08 else 0,
        })
        dist_id += 1

df_dist = pd.DataFrame(distributors)
print(f"Distributors: {len(df_dist)}")

# ── TRANSACTION DATA (18 months: Jan 2023 - Jun 2024) ─────────────────────────

start_date = datetime(2023, 1, 1)
end_date   = datetime(2024, 6, 30)
date_range = pd.date_range(start_date, end_date, freq='D')

transactions = []
txn_id = 1

# Seasonality multiplier per month (FMCG beverage pattern)
month_multiplier = {
    1: 0.85, 2: 0.82, 3: 0.90,
    4: 0.95, 5: 1.05, 6: 1.20,   # Ramadan/Lebaran lift
    7: 1.00, 8: 0.95, 9: 0.90,
    10: 0.88, 11: 0.92, 12: 1.15  # Year-end lift
}

# Tier volume baseline (cases per order)
tier_volume = {'Gold': (80, 250), 'Silver': (30, 100), 'Bronze': (10, 45)}
tier_freq   = {'Gold': 0.65, 'Silver': 0.35, 'Bronze': 0.18}  # prob order on any given week

for _, dist in df_dist.iterrows():
    if dist['is_active'] == 0:
        # Inactive distributors: stopped ordering partway through
        cutoff = datetime(2023, 6, 1) + timedelta(days=random.randint(0, 200))
        active_range = [d for d in date_range if d <= cutoff]
    else:
        active_range = list(date_range)

    # Simulate weekly ordering behavior
    weeks = {}
    for d in active_range:
        week_key = d.strftime('%Y-W%U')
        if week_key not in weeks:
            weeks[week_key] = d

    base_freq = tier_freq[dist['tier']]
    for week_key, order_date in weeks.items():
        # Seasonal adjustment
        m_mult = month_multiplier.get(order_date.month, 1.0)
        # Stochastic: does this distributor order this week?
        if random.random() > base_freq * m_mult:
            continue

        # How many SKUs per order (Gold orders more variety)
        n_skus = {'Gold': random.randint(3, 7), 'Silver': random.randint(2, 5), 'Bronze': random.randint(1, 3)}[dist['tier']]
        selected_skus = random.sample(list(skus.keys()), min(n_skus, len(skus)))

        for sku_id in selected_skus:
            sku = skus[sku_id]
            vol_min, vol_max = tier_volume[dist['tier']]
            qty = int(random.uniform(vol_min, vol_max) * m_mult)

            # Discount logic: Gold gets bigger discounts, E-commerce channel pushes more
            base_discount = {'Gold': 0.12, 'Silver': 0.07, 'Bronze': 0.03}[dist['tier']]
            channel_extra = 0.04 if dist['channel_id'] == 'CH04' else 0.0
            discount_pct = round(min(base_discount + channel_extra + np.random.normal(0, 0.02), 0.25), 4)
            discount_pct = max(0, discount_pct)

            unit_price   = sku['hrg']
            gross_rev    = qty * unit_price
            discount_amt = round(gross_rev * discount_pct)
            net_rev      = gross_rev - discount_amt
            cogs         = qty * sku['hpp']
            gross_profit = net_rev - cogs

            # Return flag (rare: ~3% of transactions)
            is_return = 1 if random.random() < 0.03 else 0
            return_qty = int(qty * random.uniform(0.1, 0.4)) if is_return else 0
            return_amt = return_qty * unit_price if is_return else 0

            transactions.append({
                'transaction_id':  f'TXN{txn_id:07d}',
                'order_date':       order_date.strftime('%Y-%m-%d'),
                'distributor_id':   dist['distributor_id'],
                'region_id':        dist['region_id'],
                'channel_id':       dist['channel_id'],
                'sku_id':           sku_id,
                'qty_ordered':      qty,
                'unit_price':       unit_price,
                'discount_pct':     discount_pct,
                'discount_amount':  discount_amt,
                'gross_revenue':    gross_rev,
                'net_revenue':      net_rev,
                'cogs':             cogs,
                'gross_profit':     gross_profit,
                'is_return':        is_return,
                'return_qty':       return_qty,
                'return_amount':    return_amt,
            })
            txn_id += 1

df_txn = pd.DataFrame(transactions)
print(f"Transactions: {len(df_txn):,}")
print(f"Date range: {df_txn['order_date'].min()} to {df_txn['order_date'].max()}")
print(f"Total net revenue: Rp {df_txn['net_revenue'].sum():,.0f}")
print(f"Total gross profit: Rp {df_txn['gross_profit'].sum():,.0f}")

# ── SKU MASTER ─────────────────────────────────────────────────────────────────
sku_rows = []
for sku_id, info in skus.items():
    sku_rows.append({
        'sku_id':       sku_id,
        'sku_name':     info['name'],
        'category':     info['category'],
        'unit_hpp':     info['hpp'],
        'unit_hrg':     info['hrg'],
        'launch_date':  '2022-01-01',
        'is_active':    1,
    })
df_sku = pd.DataFrame(sku_rows)

# ── CHANNEL MASTER ─────────────────────────────────────────────────────────────
channel_rows = [{'channel_id': k, 'channel_name': v} for k, v in channels.items()]
df_channel = pd.DataFrame(channel_rows)

# ── REGION MASTER ──────────────────────────────────────────────────────────────
region_rows = [{'region_id': k, 'region_name': v} for k, v in regions.items()]
df_region = pd.DataFrame(region_rows)

# ── SAVE TO CSV ────────────────────────────────────────────────────────────────
out = '/home/claude/nbc_project/data/raw/'
df_txn.to_csv(f'{out}fact_transactions.csv', index=False)
df_dist.to_csv(f'{out}dim_distributors.csv', index=False)
df_sku.to_csv(f'{out}dim_skus.csv', index=False)
df_channel.to_csv(f'{out}dim_channels.csv', index=False)
df_region.to_csv(f'{out}dim_regions.csv', index=False)

print("\nAll CSVs saved.")
print(f"\nDistributor tiers: {df_dist['tier'].value_counts().to_dict()}")
print(f"Active distributors: {df_dist['is_active'].sum()} / {len(df_dist)}")
