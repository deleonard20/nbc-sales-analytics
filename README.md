# 🏭 NBC Sales Analytics
### Sales Analytics Project — Nusantara Beverages Co.

![PostgreSQL](https://img.shields.io/badge/PostgreSQL-4169E1?style=flat&logo=postgresql&logoColor=white)
![PowerBI](https://img.shields.io/badge/Power%20BI-F2C811?style=flat&logo=powerbi&logoColor=black)
![Python](https://img.shields.io/badge/Python-3776AB?style=flat&logo=python&logoColor=white)
![Status](https://img.shields.io/badge/Status-Completed-brightgreen)

---

## 📌 Project Overview

This project analyzes 18 months of sales transactions at **Nusantara Beverages Co. (NBC)**, an FMCG beverage manufacturer distributing across 8 regions in Indonesia through 114 distributor partners.

With **Rp 1.19B in revenue leakage** (12.5% of gross revenue) driven by discount over-allocation and product returns, and **8 At Risk distributors** representing Rp 214M in annualized revenue exposure, NBC's sales team lacks the data visibility to prioritize interventions.

This analysis identifies where revenue is leaking, which distributors are at risk of churning, and delivers actionable recommendations projected to **recover Rp 373M annually**.

---

## ❓ Problem Statement

NBC lacks systematic visibility into revenue leakage sources and distributor health, making it impossible to prioritize sales interventions or optimize discount strategy. Without structured segmentation, high-value distributors quietly churn while discount budgets are allocated without ROI accountability.

---

## 🎯 SMART Objective

To identify and quantify NBC's revenue leakage, segment 114 distributors by RFM risk profile, and deliver data-driven recommendations projected to recover **Rp 373M annually**, monitored via a 3-page interactive Power BI dashboard.

---

## 🔍 Key Findings

| # | Finding | Impact |
|---|---------|--------|
| 1 | **Revenue leakage of Rp 1.19B** — 11.7% from discount over-allocation, 0.7% from product returns | 12.5% of gross revenue lost before reaching profit |
| 2 | **8 At Risk distributors** identified via RFM — high historical revenue but recency > 60 days | Rp 214M annualized revenue exposure |
| 3 | **Champions (31 distributors) generate 64.3% of revenue** — high concentration risk | Top 27% of accounts drive nearly two-thirds of revenue |
| 4 | **Seasonal spike of +45% in June** (Ramadan/Lebaran) and +25% in December | Supply chain and discount strategy must align with seasonal calendar |

---

## 💡 Recommendations

**1. Discount Optimization — Recover Rp 337M**
- Set tier-based discount ceiling: Gold ≤15%, Silver ≤10%, Bronze ≤6%
- Quarterly audit: flag distributors receiving >1.5x their tier median discount with no volume uplift
- Require Regional Sales Manager approval for any exception above ceiling

**2. At Risk Distributor Retention — Preserve Rp 160M+**
- Immediate outreach to all 8 At Risk distributors within 2 weeks
- Automate monthly RFM refresh in Power BI with 45-day recency alert trigger
- Design tier-based loyalty incentive to prevent Champion drift to lower segments

**3. Return Rate Reduction — Recover Rp 36M**
- Implement structured return reason codes in order system
- Cross-reference 3 high-return SKUs with delivery regions for cold-chain audit
- Require distributor to log return reason on every transaction

---

## 💰 Business Impact

| Metric | Value |
|--------|-------|
| Gross Revenue Potential (18 months) | Rp 9.59B |
| Total Revenue Leakage | Rp 1.19B (12.5%) |
| Leakage from Discount Over-allocation | Rp 1.12B |
| Leakage from Product Returns | Rp 71.5M |
| At Risk Distributor Revenue Exposure (annualized) | Rp 214M |
| **Estimated Total Recovery Potential** | **Rp 373M annually** |

*(Recovery assumes: 30% discount optimization toward tier median + 50% return rate reduction)*

---

## 🛠 Tools & Methodology

| Stage | Tool | Activity |
|-------|------|----------|
| Data Generation | Python | Synthetic dataset: 12,120 transactions, 114 distributors, 8 regions, 18 months |
| Schema Design | PostgreSQL | Star schema DDL: 1 fact table + 4 dimension tables, FK constraints, indexes |
| Data Loading | PostgreSQL | COPY commands, row count verification, FK integrity check |
| Sales Performance | PostgreSQL | MoM trend (LAG window function), Pareto SKU, regional breakdown, YoY comparison |
| RFM Segmentation | PostgreSQL | NTILE quintile scoring, B2B segment classification, revenue at risk quantification |
| Revenue Leakage | PostgreSQL | Waterfall decomposition, discount deviation analysis (PERCENTILE_CONT), return RCA |
| Dashboard | Power BI | 3-page dark theme dashboard with DAX measures, drill-through, slicer interactivity |

---

## 📊 Analysis Deep Dive

### Layer 1 — Sales Performance Analysis

| Metric | Value |
|--------|-------|
| Net Revenue (18 months) | Rp 8.47B |
| Gross Profit | Rp 2.94B |
| Gross Margin | 34.7% |
| Top Region | Jawa Timur (17.5% share) |
| Top SKU | NBC Mineral Water 19L (21.0% of net revenue) |
| Top Channel | HoReCa (33.1% share, highest margin) |

**Critical Insight:** Top 3 regions (Jawa Timur, Jawa Barat, Sulawesi Selatan) contribute 48.7% of total revenue — high geographic concentration warrants regional diversification strategy.

---

### Layer 2 — Distributor RFM Segmentation

B2B RFM applied at distributor level (not end consumer), scored via NTILE quintile on Recency, Frequency, and Monetary dimensions.

| Segment | Distributors | % Count | Revenue | % Revenue |
|---------|-------------|---------|---------|-----------|
| Champions | 31 | 27% | Rp 5.45B | 64.3% |
| Loyal | 15 | 13% | Rp 1.81B | 21.4% |
| Potential Loyalist | 22 | 19% | Rp 0.62B | 7.3% |
| At Risk | 8 | 7% | Rp 0.32B | 3.8% |
| Hibernating | 30 | 26% | Rp 0.24B | 2.8% |
| Others | 8 | 7% | Rp 0.03B | 0.4% |

**Critical Insight:** 8 At Risk distributors have historically strong revenue but recency > 60 days. Without proactive retention outreach in Q3 2024, Rp 214M in annualized revenue is at risk of silent churn.

---

### Layer 3 — Revenue Leakage Analysis

```
Gross Revenue (potential)      Rp 9.59B   (100%)
  (-) Discount given           Rp 1.12B   (11.7%)
Net Revenue post-discount      Rp 8.47B   (88.3%)
  (-) Returns                  Rp 0.07B   ( 0.7%)
Net Revenue actual             Rp 8.40B   (87.5%)
  (-) COGS                     Rp 5.53B   (57.6%)
Gross Profit                   Rp 2.94B   (30.7%)
```

**Root Cause 1 — Discount Over-allocation:**
Several distributors receive discounts 50%+ above their tier median with no corresponding uplift in order frequency or volume. Identified via `PERCENTILE_CONT` tier median benchmarking in PostgreSQL.

**Root Cause 2 — Return Concentration:**
3 SKUs account for disproportionate return value, correlating with specific regions — likely a logistics or cold-chain storage issue rather than product quality defect.

---

## 📊 Dashboard Preview

### Page 1 — Executive Summary
![Executive Summary](05_communication/screenshots/01_executive_summary.png)

### Page 2 — Regional & SKU Performance
![Regional SKU](05_communication/screenshots/02_regional_sku.png)

### Page 3 — Distributor Segmentation
![Distributor Segmentation](05_communication/screenshots/03_distributor_segmentation.png)

**Dashboard Features:**
- **Page 1:** 6 KPI cards · Monthly revenue trend (MoM growth) · Revenue by region · Revenue share by channel
- **Page 2:** Monthly revenue heatmap by region (conditional formatting) · Top SKU Pareto · Revenue vs Gross Profit by category
- **Page 3:** RFM segment KPIs · Distributor donut chart · Revenue by segment bar chart · At Risk priority retention table

---

## 📁 Data Model

**Star Schema — 1 Fact Table + 4 Dimension Tables**

```
dim_regions      ──┐
dim_channels     ──┤
                   ├──  fact_transactions  (12,120 rows)
dim_skus         ──┤
dim_distributors ──┘
```

| Table | Rows | Description |
|-------|------|-------------|
| fact_transactions | 12,120 | Transaction-level: revenue, cost, discount, return |
| dim_distributors | 114 | Distributor master: tier, region, channel, active status |
| dim_skus | 10 | Product master: category, HPP, HRG |
| dim_channels | 4 | Modern Trade, General Trade, HoReCa, E-commerce |
| dim_regions | 8 | 8 provinces: Jawa, Sumatera, Kalimantan, Sulawesi |

**Data Period:** Jan 2023 – Jun 2024 (18 months)
**Dataset:** Synthetic, generated with Python to reflect realistic FMCG distribution patterns in Indonesia

---

## 🔑 SQL Techniques Used

| Technique | Applied In |
|-----------|-----------|
| `LAG()` window function | MoM revenue growth calculation |
| `NTILE(5)` window function | RFM quintile scoring |
| `PERCENTILE_CONT` | Tier median discount benchmarking |
| `RANK()` / `DENSE_RANK()` | SKU Pareto ranking |
| Multi-step CTEs | RFM pipeline, leakage waterfall |
| Conditional aggregation (`CASE WHEN`) | YoY comparison, return flagging |
| `PARTITION BY` | Regional MoM decline detection |

---

## 📁 Project Structure

```
nbc-sales-analytics/
├── 01_define/
│   └── business_brief.md
├── 02_data_discovery/
│   └── data_dictionary.md
├── 03_data_preparation/
│   └── generate_data.py
├── 04_analysis/
│   └── sql/
│       ├── schema/
│       │   └── 01_create_tables.sql
│       └── queries/
│           ├── 01_sales_performance.sql
│           ├── 02_rfm_segmentation.sql
│           └── 03_revenue_leakage.sql
├── 05_communication/
│   └── screenshots/
│       ├── 01_executive_summary.png
│       ├── 02_regional_sku.png
│       └── 03_distributor_segmentation.png
├── 06_action/
│   └── recommendations.md
├── data/
│   └── raw/
│       ├── fact_transactions.csv
│       ├── dim_distributors.csv
│       ├── dim_skus.csv
│       ├── dim_channels.csv
│       └── dim_regions.csv
├── deck/
│   └── NBC_Sales_Analytics_Deck.pptx
└── README.md
```

---

## 🎯 6-Month Implementation Roadmap

**Phase 1: Implement (Month 1–2)**
- Set discount ceiling by distributor tier
- Launch At Risk distributor outreach (8 accounts)
- Implement return reason codes in order system

**Phase 2: Monitor (Month 3–4)**
- Track leakage rate reduction via Power BI dashboard
- Monthly RFM refresh — identify new at-risk accounts
- Validate return root cause via logistics audit findings

**Phase 3: Evaluate (Month 5–6)**
- Measure recovery vs Rp 373M target
- Adjust discount strategy if needed
- Report ROI to Sales Director

---

## 🔗 Connect

**Deleonard Simanjorang**
Data Analyst | Sales Analytics & People Analytics

📧 deleonard20@gmail.com
💼 [LinkedIn](https://www.linkedin.com/in/deleonard-simanjorang)
📱 WhatsApp: +62 812 4154 4992
🐙 [GitHub](https://github.com/deleonard20)

---

**⭐ If you found this analysis helpful, please consider starring this repository!**
