-- 03_scenario.sql
-- Scenario: make the first night non-refundable on bookings made more than 90 days ahead
-- that pay no deposit today.
--
-- Base case: guests cancel exactly as before and the hotel keeps the first night on every
-- cancelled booking in the segment.
-- Upside: the deposit also prevents some cancellations, and those stays are then paid in full.
-- The 10% and 25% reductions are assumptions, not measured in the data.
--
-- Break-even booking loss: the share of bookings the hotel can lose to the new rule before
-- it earns less than today = gain / (revenue from completed stays + gain).
-- It assumes a lost booking's room is not resold.

-- name: s1_segment
SELECT
    COUNT(*)                                                    AS bookings,
    SUM(is_canceled)                                            AS cancelled,
    ROUND(100.0 * AVG(is_canceled), 1)                          AS cancel_rate_pct,
    ROUND(SUM(CASE WHEN is_canceled = 1 THEN adr * total_nights END), 0) AS lost_revenue,
    ROUND(SUM(CASE WHEN is_canceled = 1 THEN adr END), 0)       AS first_night_on_cancelled
FROM bookings
WHERE deposit_type = 'No Deposit'
  AND lead_time > 90;

-- name: s2_scenarios
WITH seg AS (
    SELECT
        SUM(CASE WHEN is_canceled = 1 THEN adr * total_nights END) AS lost,
        SUM(CASE WHEN is_canceled = 1 THEN adr END)                AS first_night,
        SUM(realized_revenue)                                      AS kept
    FROM bookings
    WHERE deposit_type = 'No Deposit' AND lead_time > 90
),
cases(case_name, cancel_reduction) AS (
    VALUES ('Same cancellations', 0.00),
           ('10% fewer cancellations', 0.10),
           ('25% fewer cancellations', 0.25)
),
gains AS (
    SELECT
        case_name,
        cancel_reduction,
        (1 - cancel_reduction) * first_night + cancel_reduction * lost AS gain,
        lost,
        kept
    FROM seg, cases
)
SELECT
    case_name,
    cancel_reduction,
    ROUND(gain, 0)                        AS revenue_protected,
    ROUND(lost, 0)                        AS revenue_lost_today,
    ROUND(100.0 * gain / (kept + gain), 1) AS break_even_booking_loss_pct
FROM gains
ORDER BY cancel_reduction;

-- name: s3_by_segment
-- Break-even by booking channel, same segment
SELECT
    market_segment,
    COUNT(*)                                                              AS bookings,
    ROUND(100.0 * AVG(is_canceled), 1)                                    AS cancel_rate_pct,
    ROUND(SUM(CASE WHEN is_canceled = 1 THEN adr ELSE 0 END), 0)          AS first_night_on_cancelled,
    ROUND(100.0 * SUM(CASE WHEN is_canceled = 1 THEN adr ELSE 0 END)
          / (SUM(realized_revenue)
             + SUM(CASE WHEN is_canceled = 1 THEN adr ELSE 0 END)), 1)    AS break_even_booking_loss_pct
FROM bookings
WHERE deposit_type = 'No Deposit' AND lead_time > 90
  AND market_segment IN ('Online TA', 'Offline TA/TO', 'Groups', 'Direct')
GROUP BY market_segment
ORDER BY first_night_on_cancelled DESC;

-- name: s4_pilot
-- Proposed pilot group: city hotel, online travel agents, booked 90+ days ahead, no deposit
SELECT
    COUNT(*)                                                              AS bookings,
    ROUND(100.0 * AVG(is_canceled), 2)                                    AS cancel_rate_pct,
    ROUND(SUM(CASE WHEN is_canceled = 1 THEN adr ELSE 0 END), 0)          AS first_night_on_cancelled,
    ROUND(100.0 * SUM(CASE WHEN is_canceled = 1 THEN adr ELSE 0 END)
          / (SUM(realized_revenue)
             + SUM(CASE WHEN is_canceled = 1 THEN adr ELSE 0 END)), 2)    AS break_even_booking_loss_pct
FROM bookings
WHERE deposit_type = 'No Deposit' AND lead_time > 90
  AND hotel = 'City Hotel' AND market_segment = 'Online TA';
