-- 02_analysis.sql
-- Each query starts with a name tag line so scripts/run_analysis.py can run and save it separately.

-- name: q1_overview
-- Headline KPIs by hotel type
SELECT
    hotel,
    COUNT(*)                                            AS bookings,
    ROUND(100.0 * AVG(is_canceled), 1)                  AS cancel_rate_pct,
    ROUND(AVG(CASE WHEN is_canceled = 0 THEN adr END), 2) AS avg_adr,
    ROUND(SUM(realized_revenue), 0)                     AS realized_revenue,
    ROUND(AVG(lead_time), 0)                            AS avg_lead_time_days
FROM bookings
GROUP BY hotel;

-- name: q2_seasonality
-- ADR and demand by arrival month (non-cancelled stays)
SELECT
    hotel,
    arr_month_num,
    arr_month,
    COUNT(*)                     AS stays,
    ROUND(AVG(adr), 2)           AS avg_adr
FROM bookings
WHERE is_canceled = 0
GROUP BY hotel, arr_month_num, arr_month
ORDER BY hotel, arr_month_num;

-- name: q3_lead_time_cancellation
-- Cancellation risk rises with lead time
SELECT
    CASE
        WHEN lead_time <= 7   THEN '1. 0-7 days'
        WHEN lead_time <= 30  THEN '2. 8-30 days'
        WHEN lead_time <= 90  THEN '3. 31-90 days'
        WHEN lead_time <= 180 THEN '4. 91-180 days'
        ELSE                       '5. 180+ days'
    END                                     AS lead_time_band,
    COUNT(*)                                AS bookings,
    ROUND(100.0 * AVG(is_canceled), 1)      AS cancel_rate_pct,
    ROUND(AVG(adr), 2)                      AS avg_adr
FROM bookings
GROUP BY lead_time_band
ORDER BY lead_time_band;

-- name: q4_channel_mix
-- Which segments bring volume, price and revenue
SELECT
    market_segment,
    COUNT(*)                                            AS bookings,
    ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM bookings), 1) AS share_pct,
    ROUND(100.0 * AVG(is_canceled), 1)                  AS cancel_rate_pct,
    ROUND(AVG(CASE WHEN is_canceled = 0 THEN adr END), 2) AS avg_adr,
    ROUND(SUM(realized_revenue), 0)                     AS realized_revenue,
    ROUND(SUM(realized_revenue)
          / SUM(CASE WHEN is_canceled = 0 THEN total_nights END), 2) AS revenue_per_room_night
FROM bookings
GROUP BY market_segment
ORDER BY realized_revenue DESC;

-- name: q5_deposit_policy
-- Does the deposit policy change cancellation behaviour?
SELECT
    deposit_type,
    COUNT(*)                                AS bookings,
    ROUND(100.0 * AVG(is_canceled), 1)      AS cancel_rate_pct,
    ROUND(AVG(lead_time), 0)                AS avg_lead_time_days
FROM bookings
GROUP BY deposit_type
ORDER BY bookings DESC;

-- name: q6_repeat_guests
-- Repeat vs new guests: loyalty value
SELECT
    CASE is_repeated_guest WHEN 1 THEN 'Repeat' ELSE 'New' END AS guest_type,
    COUNT(*)                                            AS bookings,
    ROUND(100.0 * AVG(is_canceled), 1)                  AS cancel_rate_pct,
    ROUND(AVG(CASE WHEN is_canceled = 0 THEN adr END), 2) AS avg_adr
FROM bookings
GROUP BY guest_type;

-- name: q7_revenue_at_risk
-- Revenue lost to cancellations by month (window function: running total)
WITH monthly AS (
    SELECT
        arr_year, arr_month_num,
        ROUND(SUM(CASE WHEN is_canceled = 1 THEN adr * total_nights END), 0) AS lost_revenue,
        ROUND(SUM(realized_revenue), 0)                                    AS realized_revenue
    FROM bookings
    GROUP BY arr_year, arr_month_num
)
SELECT
    arr_year, arr_month_num, lost_revenue, realized_revenue,
    ROUND(100.0 * lost_revenue / (lost_revenue + realized_revenue), 1) AS lost_share_pct,
    SUM(lost_revenue) OVER (ORDER BY arr_year, arr_month_num)          AS cumulative_lost
FROM monthly
ORDER BY arr_year, arr_month_num;

-- name: q8_year_on_year
-- January to August, 2017 against 2016 (the months both years cover)
SELECT
    arr_year,
    ROUND(SUM(realized_revenue), 0)                                 AS room_revenue,
    SUM(CASE WHEN is_canceled = 0 THEN total_nights END)            AS room_nights,
    ROUND(SUM(realized_revenue)
          / SUM(CASE WHEN is_canceled = 0 THEN total_nights END), 2) AS adr_per_room_night,
    ROUND(100.0 * AVG(is_canceled), 2)                              AS cancel_rate_pct
FROM bookings
WHERE arr_month_num <= 8 AND arr_year IN (2016, 2017)
GROUP BY arr_year
ORDER BY arr_year;
