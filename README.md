# Hotel cancellations: where the revenue goes and what to test first

A revenue management analysis of **117,398 public hotel bookings** (July 2015 to August 2017) from a city hotel and a resort hotel, built with **SQL, Python and Power BI**.

**Recommendation:** make the first night non-refundable on online travel agent bookings made more than 90 days ahead at the city hotel, and run it as a controlled pilot. These bookings cancel **46.1%** of the time and pay no deposit today. The change pays off as long as it loses fewer than **19.4%** of them (assuming a lost booking's room is not resold).

## Dashboard

### 1. Revenue performance

January to August 2017 against the same months of 2016: room revenue **€9.8m (+23.2%)**, ADR **€113.9 (+12.7%)**, room nights **86.1k (+9.3%)**. The cancellation rate rose from **35.1% to 39.0%**.

![Revenue performance page](images/hotel-dashboard-1-performance.jpg)

### 2. Cancellation risk

Of **€16.7m** in cancelled booking value, **€7.0m (42%)** came from no-deposit bookings made more than 90 days ahead. Online travel agents account for €5.5m of that €7.0m.

![Cancellation risk page](images/hotel-dashboard-2-cancellation-risk.jpg)

### 3. Action plan

![Action plan page](images/hotel-dashboard-3-action-plan.jpg)

## What a deposit could be worth

All no-deposit bookings made more than 90 days ahead: 39,169 bookings, 14,307 cancelled, both hotels, 26 months.

| If cancellations | Value protected | Break-even booking loss |
| --- | ---: | ---: |
| stay the same | €1.58m | 12.2% |
| fall by 10% | €2.12m | 15.8% |
| fall by 25% | €2.94m | 20.6% |

"Value protected" assumes no booking is lost to the new rule. The break-even column shows how much booking loss each case can absorb. The 10% and 25% reductions are assumptions, not measured results.

### Why start with online travel agents

| Channel (early, no-deposit) | Bookings | Cancel rate | First nights at stake | Break-even booking loss |
| --- | ---: | ---: | ---: | ---: |
| Online travel agents | 20,666 | 47.8% | €1.21m | 18.5% |
| Offline agents and tour operators | 9,703 | 19.1% | €0.16m | 4.5% |
| Groups | 5,947 | 32.5% | €0.13m | 11.0% |
| Direct | 2,637 | 21.0% | €0.07m | 4.8% |

### Pilot plan

1. Apply the rule to city hotel online agent rates booked more than 90 days ahead.
2. Pair similar arrival weeks (same season, similar demand) and randomly give one week in each pair the new rule. The other week is the control. Run it across a full season.
3. Track bookings made, cancellation rate, net room revenue and ADR against the control.
4. Stop if bookings fall by more than the break-even, about 19%.

## Other findings

- **Lead time drives risk.** Bookings made within a week of arrival cancel 10% of the time, against 57% for those made more than 180 days ahead.
- **Direct is the strongest channel.** It earns €126 per room night against €116 from online agents, and cancels 15% of the time against 37%.
- **The resort depends on summer.** Its average daily rate runs from €50 in January to €184 in August.
- **City and resort behave differently.** Cancellation rates are 42.2% and 28.1%.

![Cancellation by lead time](charts/01_lead_time_cancellation.png)

![Deposit scenarios](charts/02_deposit_scenario.png)

![Cancellation by channel](charts/03_channel_cancellation.png)

![Average daily rate by month](charts/04_seasonality_adr.png)

## Data checks and limits

- "Non Refund" bookings show a 99.4% cancellation rate and 97% are from Portugal. This looks like a recording issue, so the deposit analysis uses no-deposit bookings only. It also inflates the group cancellation rate.
- The data has no room inventory, so there is no occupancy or RevPAR.
- It has no commission or cost data, so figures are not net revenue.
- It has no competitor rates or on-the-books snapshots, so there is no comp set or pace view.
- Some cancelled rooms are resold, so cancelled value is not the same as lost revenue.
- The history is from 2015 to 2017. Treat the recommendation as something to test.

## How to run

```bash
pip install -r requirements.txt
python scripts/run_analysis.py
```

To open the dashboard, open `powerbi/hotel-dashboard-v2.pbip` in Power BI Desktop and select **Refresh**. It loads the data from this repository.

## Project structure

```
data/hotels.csv            raw data (119,390 bookings)
sql/01_clean.sql           cleaning rules that build the bookings table
sql/02_analysis.sql        8 analysis queries (CASE, CTE, window functions)
sql/03_scenario.sql        deposit scenarios, break-even by channel, pilot group
scripts/run_analysis.py    loads the CSV into SQLite, runs the SQL, saves results and charts
results/                   output of every query
charts/                    charts shown above
images/                    dashboard screenshots
powerbi/                   Power BI project, DAX measures and Power Query
```

## Definitions

- **Cleaning:** removed 1,992 rows (1.7%) with no guests, no nights, or a daily rate of zero or less, or above €1,000.
- **Room revenue:** daily rate x nights for completed stays.
- **ADR:** room revenue divided by room nights sold. The seasonality chart uses the simple average daily rate of completed bookings.
- **Cancelled value:** daily rate x nights for cancelled bookings.
- **Break-even booking loss:** gain / (current room revenue + gain) for the bookings in scope.

## Data source

Antonio, Almeida and Nunes, *Hotel booking demand datasets*, Data in Brief (2019), via [TidyTuesday](https://github.com/rfordatascience/tidytuesday/tree/master/data/2020/2020-02-11). Hotels are anonymised and the currency is EUR.

---

*Built by Rohit Rawat: Revenue and Pricing Team Leader with nearly 4 years total experience, including 3+ years in B2B and B2C travel distribution pricing.*
