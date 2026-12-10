-- 01_clean.sql
-- Builds a clean analysis table from the raw import (raw_bookings).
-- Rules:
--   * drop bookings with zero guests (adults + children + babies = 0)
--   * drop bookings with zero nights
--   * drop negative / extreme ADR outliers (adr <= 0 or adr > 1000)
--   * add arrival_date, total_nights, month number and revenue (non-cancelled only)

DROP TABLE IF EXISTS bookings;

CREATE TABLE bookings AS
SELECT
    hotel,
    is_canceled,
    lead_time,
    arrival_date_year                                   AS arr_year,
    arrival_date_month                                  AS arr_month,
    CASE arrival_date_month
        WHEN 'January' THEN 1  WHEN 'February' THEN 2  WHEN 'March' THEN 3
        WHEN 'April' THEN 4    WHEN 'May' THEN 5       WHEN 'June' THEN 6
        WHEN 'July' THEN 7     WHEN 'August' THEN 8    WHEN 'September' THEN 9
        WHEN 'October' THEN 10 WHEN 'November' THEN 11 WHEN 'December' THEN 12
    END                                                 AS arr_month_num,
    stays_in_weekend_nights + stays_in_week_nights      AS total_nights,
    adults, COALESCE(children, 0) AS children, babies,
    market_segment,
    distribution_channel,
    deposit_type,
    customer_type,
    is_repeated_guest,
    adr,
    CASE WHEN is_canceled = 0
         THEN adr * (stays_in_weekend_nights + stays_in_week_nights)
         ELSE 0 END                                     AS realized_revenue
FROM raw_bookings
WHERE adults + COALESCE(children, 0) + babies > 0
  AND stays_in_weekend_nights + stays_in_week_nights > 0
  AND adr > 0
  AND adr <= 1000;
