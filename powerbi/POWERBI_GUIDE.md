# Power BI dashboard guide

Build the dashboard in Power BI Desktop from `data/hotels.csv`, then save the `.pbix` here and add a screenshot to the main README.

## 1. Load and clean (Power Query)

1. **Get Data → Text/CSV →** `data/hotels.csv`
2. Replace `NULL` with null in `children`, `agent`, `company`
3. Add columns:
   - `Total Nights = [stays_in_weekend_nights] + [stays_in_week_nights]`
   - `Arrival Date = #date([arrival_date_year], Date.Month(Date.FromText("1 " & [arrival_date_month] & " 2000")), [arrival_date_day_of_month])`
4. Filter rows to match `sql/01_clean.sql`: guests > 0, Total Nights > 0, 0 < adr ≤ 1000
5. Create a **Date** table (`CALENDAR(DATE(2015,1,1), DATE(2017,12,31))`), mark it as a date table, and relate it to `Arrival Date`

## 2. DAX measures

```DAX
Bookings = COUNTROWS(hotels)

Cancel Rate % = DIVIDE(CALCULATE([Bookings], hotels[is_canceled] = 1), [Bookings])

ADR = CALCULATE(AVERAGE(hotels[adr]), hotels[is_canceled] = 0)

Realized Revenue =
    SUMX(FILTER(hotels, hotels[is_canceled] = 0), hotels[adr] * hotels[Total Nights])

Lost Revenue =
    SUMX(FILTER(hotels, hotels[is_canceled] = 1), hotels[adr] * hotels[Total Nights])

Lost Share % = DIVIDE([Lost Revenue], [Lost Revenue] + [Realized Revenue])

Revenue YoY % =
    VAR prev = CALCULATE([Realized Revenue], SAMEPERIODLASTYEAR('Date'[Date]))
    RETURN DIVIDE([Realized Revenue] - prev, prev)
```

### Deposit scenario (what-if)

Create a what-if parameter **Cancel Reduction** (Modeling → New parameter → Numeric range, 0 to 0.5, step 0.05).

```DAX
Early No-Deposit Lost =
    CALCULATE([Lost Revenue], hotels[deposit_type] = "No Deposit", hotels[lead_time] > 90)

Early First Night On Cancelled =
    CALCULATE(SUM(hotels[adr]), hotels[is_canceled] = 1,
              hotels[deposit_type] = "No Deposit", hotels[lead_time] > 90)

Revenue Protected =
    VAR r = 'Cancel Reduction'[Cancel Reduction Value]
    RETURN (1 - r) * [Early First Night On Cancelled] + r * [Early No-Deposit Lost]
```

Check: with the slider at 0 → €1.58m; at 0.10 → €2.12m; at 0.25 → €2.94m (`results/s2_scenarios.csv`).

## 3. Page layout

**Page 0: Recommendation (lead with this; use its screenshot for LinkedIn)**
- Title text: "A first-night deposit on early bookings protects €1.6m–2.9m"
- KPI cards: Early No-Deposit Lost, Revenue Protected
- Slider: Cancel Reduction
- Column chart: Cancel Rate % by lead-time band (highlight 90+ bands)
- Bar chart: Cancel Rate % by market_segment, with ADR in the tooltip

**Page 1: Overview**
- KPI cards: Bookings, Cancel Rate %, ADR, Realized Revenue, Lost Revenue
- Line chart: ADR by month, legend = hotel
- Stacked column: Realized vs Lost Revenue by month
- Slicers: hotel, year, market_segment

**Page 2: Channels & risk**
- Bar chart: Realized Revenue by market_segment
- Matrix: market_segment × (Bookings, Cancel Rate %, ADR)
- Column chart: Cancel Rate % by lead-time band (add a calculated column with the same bands as `q3`)

Check that the cards match `results/q1_overview.csv` before publishing.
