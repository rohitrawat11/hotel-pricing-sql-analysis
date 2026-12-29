# Where hotels lose revenue to cancellations, and one policy that wins back €1.6m–2.9m

A revenue-management analysis of **117,398 hotel bookings** (Jul 2015 – Aug 2017) for a city hotel and a resort hotel, built with **SQL, Python and Power BI**.

**The recommendation:** charge the first night non-refundable on bookings made more than 90 days ahead. Those bookings cancel at 37% (no deposit today) and cost **€7.0m** in lost room revenue over 26 months. A first-night deposit protects **€1.6m** even if guest behaviour doesn't change, and up to **€2.9m** if it cuts cancellations by a quarter.

![Deposit scenario](charts/02_deposit_scenario.png)

---

## Why this matters

**1. The earlier guests book, the more likely they cancel.** 10% of last-minute bookings cancel; 57% of bookings made 180+ days out do. Early bookings carry the most risk and usually pay nothing up front.

![Cancellation by lead time](charts/01_lead_time_cancellation.png)

**2. €16.7m of booked revenue never arrived**, against €26.0m realized. About 39% of all booked room revenue was lost to cancellations, which is a bigger lever than any rate change.

**3. Channel mix matters as much as price.** Direct bookings earn the same daily rate as online travel agents (€116 vs €115) but cancel at 15% instead of 37%. Groups cancel at 62% at the lowest rate (€80).

![Cancellation by channel](charts/03_channel_cancellation.png)

**4. The resort lives on summer.** Its rate swings from €50 in January to €184 in August (3.7x), so a cancelled August room costs nearly four times a January one.

![Seasonality](charts/04_seasonality_adr.png)

---

## The scenario (`sql/03_scenario.sql`)

| Case | Assumption | Revenue protected (26 months) |
| --- | --- | --- |
| Deposit kept only | Guests cancel exactly as before; hotel keeps the first night | **€1.58m** |
| + 10% fewer cancellations | Deposit discourages 1 in 10 cancellations | €2.12m |
| + 25% fewer cancellations | Deposit discourages 1 in 4 cancellations | €2.94m |

Segment: 39,169 bookings made 90+ days ahead with no deposit; 14,307 cancelled; €7.03m lost.

**Risks not modelled:** some guests will book elsewhere rather than pay a deposit. Before rolling out, I'd A/B test the policy on one channel (e.g. direct web bookings) and track conversion alongside cancellations. The 10% and 25% reductions are assumptions, not measured in this data.

---

## Power BI dashboard

The same numbers rebuilt in Power BI (Power Query load from this repo, DAX measures, what-if buttons for how much the deposit cuts cancellations). They match the SQL output: 117,398 bookings, €7.03m lost on early no-deposit bookings, €1.58m protected at 0% and €2.12m at 10%.

![Power BI dashboard](images/powerbi_dashboard.jpg)

---

## Other findings

| Finding | Number |
| --- | --- |
| Cancellation rate, city vs resort | 42.2% vs 28.1% |
| Repeat vs new guests cancel | 16.2% vs 38.1% (but repeat guests pay €75 vs €103 ADR) |
| Online TA share of bookings | 48% of bookings, €13.7m realized revenue |

> **Data note:** "Non Refund" deposits show a 99.4% cancellation rate. That is a known quirk of this public dataset, so the scenario uses no-deposit bookings only and doesn't rely on the dataset's deposit labels to estimate behaviour.

---

## Project structure

```
data/hotels.csv            raw data (119,390 bookings)
sql/01_clean.sql           cleaning rules -> `bookings` table
sql/02_analysis.sql        7 analysis queries (CASE, CTE, window functions)
sql/03_scenario.sql        deposit-policy scenario (CTE + VALUES table of cases)
scripts/run_analysis.py    loads CSV into SQLite, runs all SQL, saves results + charts
results/*.csv              output of every query
charts/*.png               charts used above
powerbi/POWERBI_GUIDE.md   data model, DAX measures and page layout for the dashboard
powerbi/hotels_query.m     Power Query (M) that loads and cleans the CSV
powerbi/measures.dax       DAX measures + check query
images/powerbi_dashboard.jpg  dashboard screenshot
```

## How to run

```bash
pip install -r requirements.txt
python scripts/run_analysis.py
```

## Method and definitions

- **Cleaning:** removed 1,992 rows (1.7%) with zero guests, zero nights, or ADR outside €0–1,000.
- **ADR:** average daily rate, over non-cancelled stays unless stated.
- **Realized revenue:** ADR × nights for stays that happened.
- **Lost revenue:** ADR × nights for cancelled bookings.
- **Deposit protected:** first night (1 × ADR) on cancellations that still happen + full stay on cancellations the deposit prevents.

## Data source

*Hotel booking demand datasets*, Antonio, Almeida & Nunes, *Data in Brief* (2019), via [TidyTuesday](https://github.com/rfordatascience/tidytuesday/tree/master/data/2020/2020-02-11). Hotels are anonymized; currency is EUR.

---

*Built by Rohit Rawat: Revenue and Pricing Team Leader with nearly 4 years total experience, including 3+ years in B2B and B2C travel distribution pricing.*
