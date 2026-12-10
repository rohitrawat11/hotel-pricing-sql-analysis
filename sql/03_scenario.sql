-- 03_scenario.sql
-- Scenario: charge a first-night non-refundable deposit on bookings made more than 90 days ahead
-- that currently pay no deposit.
--
-- Base case (conservative): guests cancel exactly as before; the hotel keeps the first night
-- on every cancelled booking in the segment.
-- Upside: the deposit also discourages some cancellations; those stays are then fully realized.
-- Assumed reduction in cancellations: 0%, 10%, 25% (an assumption, not measured in the data).
-- Not modelled: guests who book elsewhere because of the deposit (see README, "Risks").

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
        SUM(CASE WHEN is_canceled = 1 THEN adr END)                AS first_night
    FROM bookings
    WHERE deposit_type = 'No Deposit' AND lead_time > 90
),
cases(case_name, cancel_reduction) AS (
    VALUES ('Deposit kept only', 0.00),
           ('+10% fewer cancellations', 0.10),
           ('+25% fewer cancellations', 0.25)
)
SELECT
    case_name,
    cancel_reduction,
    -- deposits kept on the cancellations that still happen
    -- + full stays (incl. first night) on cancellations that no longer happen
    ROUND((1 - cancel_reduction) * first_night + cancel_reduction * lost, 0) AS revenue_protected,
    ROUND(lost, 0)                                                          AS revenue_lost_today
FROM seg, cases
ORDER BY cancel_reduction;
