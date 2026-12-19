-- Q1: WHERE, ORDER BY, LIMIT and column aliases
-- The five BTC days with the highest traded volume.
SELECT trade_date AS day,
       close_price AS btc_close,
       volume_usd AS volume
FROM prices_daily
WHERE symbol = 'BTC' AND volume_usd IS NOT NULL
ORDER BY volume_usd DESC
LIMIT 5;

-- Q2: DISTINCT
-- Which platforms appear in the scored posts?
SELECT DISTINCT source AS platform
FROM posts_scored
ORDER BY platform;

-- Q3: GROUP BY with several aggregates
-- Posts, bot share and average mood by source.
SELECT source,
       COUNT(*) AS post_rows,
       ROUND(AVG(is_bot), 3) AS bot_share,
       ROUND(AVG(compound), 3) AS avg_compound
FROM posts_scored
GROUP BY source
ORDER BY source;

-- Q4: GROUP BY with HAVING
-- Coins with at least 400 trusted days (3 or more human posts).
SELECT symbol,
       COUNT(*) AS trusted_days,
       ROUND(AVG(avg_score), 3) AS mean_mood
FROM daily_sentiment
WHERE n_posts >= 3
GROUP BY symbol
HAVING COUNT(*) >= 400
ORDER BY trusted_days DESC;

-- Q5: INNER JOIN
-- Mood on the days that have BOTH a price and a sentiment row.
SELECT p.symbol,
       COUNT(*) AS days_with_both,
       ROUND(AVG(s.avg_score), 3) AS mean_mood
FROM prices_daily p
INNER JOIN daily_sentiment s
        ON s.symbol = p.symbol AND s.day_no = p.day_no
GROUP BY p.symbol
ORDER BY p.symbol;

-- Q6: LEFT JOIN
-- How many price days have no sentiment row at all?
SELECT p.symbol,
       COUNT(*) AS price_days,
       COUNT(s.day_no) AS with_sentiment,
       COUNT(*) - COUNT(s.day_no) AS without_sentiment
FROM prices_daily p
LEFT JOIN daily_sentiment s
       ON s.symbol = p.symbol AND s.day_no = p.day_no
GROUP BY p.symbol
ORDER BY without_sentiment DESC, p.symbol;

-- Q7: CTE + LAG
-- The ten worst one-day price falls. The guard (prev_day_no = day_no - 1)
-- makes sure the previous row really is the previous calendar day.
WITH moves AS (
    SELECT symbol, trade_date, day_no, close_price,
           LAG(close_price) OVER (PARTITION BY symbol ORDER BY day_no) AS prev_close,
           LAG(day_no)      OVER (PARTITION BY symbol ORDER BY day_no) AS prev_day_no
    FROM prices_daily
)
SELECT symbol, trade_date,
       ROUND((close_price / prev_close - 1) * 100, 2) AS pct_change
FROM moves
WHERE prev_day_no = day_no - 1
ORDER BY pct_change ASC
LIMIT 10;

-- Q8: CTE + moving average (AVG OVER ... ROWS BETWEEN)
-- BTC mood and its 7-day moving average around the late-October 2025 sell-off.
WITH mood AS (
    SELECT symbol, trade_date, day_no, avg_score,
           AVG(avg_score) OVER (PARTITION BY symbol ORDER BY day_no
                                ROWS BETWEEN 6 PRECEDING AND CURRENT ROW) AS mood_7d
    FROM daily_sentiment
    WHERE symbol = 'BTC'
)
SELECT m.trade_date,
       p.close_price AS btc_close,
       ROUND(m.avg_score, 3) AS mood_today,
       ROUND(m.mood_7d, 3) AS mood_7day_avg
FROM mood m
INNER JOIN prices_daily p ON p.symbol = m.symbol AND p.day_no = m.day_no
WHERE m.day_no BETWEEN 295 AND 310
ORDER BY m.day_no;

-- Q9: CTE + ROW_NUMBER
-- The two most positive trusted days for each coin.
WITH ranked AS (
    SELECT symbol, trade_date, avg_score, n_posts,
           ROW_NUMBER() OVER (PARTITION BY symbol
                              ORDER BY avg_score DESC, day_no) AS rn
    FROM daily_sentiment
    WHERE n_posts >= 3
)
SELECT symbol, trade_date, ROUND(avg_score, 3) AS mood, n_posts, rn AS position
FROM ranked
WHERE rn <= 2
ORDER BY symbol, rn;

-- Q10: the central query
-- Mood today (trusted days) vs the return tomorrow, in five mood quintiles.
WITH base AS (
    SELECT s.symbol, s.day_no, s.avg_score,
           LN(p1.close_price / p0.close_price) AS ret_next
    FROM daily_sentiment s
    INNER JOIN prices_daily p0 ON p0.symbol = s.symbol AND p0.day_no = s.day_no
    INNER JOIN prices_daily p1 ON p1.symbol = s.symbol AND p1.day_no = s.day_no + 1
    WHERE s.n_posts >= 3
),
q AS (
    SELECT symbol, day_no, avg_score, ret_next,
           NTILE(5) OVER (ORDER BY avg_score, symbol, day_no) AS quintile
    FROM base
)
SELECT quintile,
       COUNT(*) AS n_days,
       ROUND(AVG(avg_score), 3) AS mean_mood,
       ROUND(AVG(ret_next) * 10000, 1) AS avg_next_ret_bps,
       ROUND(AVG(CASE WHEN ret_next > 0 THEN 1.0 ELSE 0.0 END), 3) AS up_share
FROM q
GROUP BY quintile
ORDER BY quintile;

-- Q11: ingredients for the correlation of mood with tomorrow's return (lead)
-- and with today's return (same day). x = mood, y = return.
WITH lead_rows AS (
    SELECT s.avg_score AS x,
           LN(p1.close_price / p0.close_price) AS y
    FROM daily_sentiment s
    INNER JOIN prices_daily p0 ON p0.symbol = s.symbol AND p0.day_no = s.day_no
    INNER JOIN prices_daily p1 ON p1.symbol = s.symbol AND p1.day_no = s.day_no + 1
    WHERE s.n_posts >= 3
),
same_rows AS (
    SELECT s.avg_score AS x,
           LN(p0.close_price / pm.close_price) AS y
    FROM daily_sentiment s
    INNER JOIN prices_daily p0 ON p0.symbol = s.symbol AND p0.day_no = s.day_no
    INNER JOIN prices_daily pm ON pm.symbol = s.symbol AND pm.day_no = s.day_no - 1
    WHERE s.n_posts >= 3
)
SELECT 'lead (tomorrow)' AS link, COUNT(*) AS n,
       AVG(x) AS mean_x, AVG(y) AS mean_y,
       AVG(x * y) AS mean_xy, AVG(x * x) AS mean_xx, AVG(y * y) AS mean_yy
FROM lead_rows
UNION ALL
SELECT 'same day (today)', COUNT(*),
       AVG(x), AVG(y), AVG(x * y), AVG(x * x), AVG(y * y)
FROM same_rows;

-- Q12: bot impact per coin
-- Mean daily mood from human posts only vs from all posts (bots included).
SELECT symbol,
       ROUND(AVG(avg_score), 3) AS human_only,
       ROUND(AVG(avg_score_all), 3) AS all_posts,
       ROUND(AVG(avg_score_all) - AVG(avg_score), 3) AS bot_effect
FROM daily_sentiment
GROUP BY symbol
ORDER BY bot_effect DESC;

-- Q13: up days vs down days, by half of the day
-- Average mood of human posts posted early (00-11) or late (12-23 UTC)
-- on days when the price rose or fell.
WITH day_ret AS (
    SELECT p0.symbol, p0.trade_date,
           CASE WHEN LN(p0.close_price / pm.close_price) > 0
                THEN 'up day' ELSE 'down day' END AS day_type
    FROM prices_daily p0
    INNER JOIN prices_daily pm ON pm.symbol = p0.symbol AND pm.day_no = p0.day_no - 1
),
human_posts AS (
    SELECT symbol, post_date, compound,
           CASE WHEN post_hour < 12 THEN 'early (00-11)' ELSE 'late (12-23)' END AS half
    FROM posts_scored
    WHERE is_bot = 0
)
SELECT d.day_type, h.half,
       COUNT(*) AS post_rows,
       ROUND(AVG(h.compound), 3) AS avg_compound
FROM human_posts h
INNER JOIN day_ret d ON d.symbol = h.symbol AND d.trade_date = h.post_date
GROUP BY d.day_type, h.half
ORDER BY d.day_type DESC, h.half;