# Part 4: SQL, sentiment vs price questions

The data is synthetic (made by the program team's generator). Nothing here is
a finding about the real crypto market or investment advice.

## Tools used
- MySQL 8.0 and MySQL Workbench: the reference tool, used for the schema, the
  loading and every query.
- Python with sqlite3 (Google Colab): runs the same .sql files on SQLite for
  the cross-check against Pandas. This also shows the SQL is portable.

## Files and run order
| Order | File | Purpose |
|---|---|---|
| 1 | 01_schema.sql | Drops and recreates the 4 tables |
| 2 | (loading) | Import the 4 CSV files from data/ (see Loading) |
| 3 | 02_checks.sql | Row counts and foreign-key check |
| 4 | 03_queries.sql | The 13 queries (Q1 to Q13) |
| 5 | part4_crosscheck.ipynb | SQL vs Pandas cross-check |

In Workbench I first ran `CREATE DATABASE cryptowatch; USE cryptowatch;`
(Workbench only, so it is not in the portable .sql files), then 01_schema.sql.
The queries were run one at a time with Ctrl+Enter.

## How the data tables were prepared
The four CSV files in data/ were exported from my Part 2 notebook (task 9):
coins, prices_daily (valid price rows only, ISO dates, day_no), daily_sentiment
(one row per coin-day with at least one human English post; the 3-post trusted
rule is applied in the queries) and posts_scored (one row per English post and
mentioned coin). They come from the synthetic CSVs cleaned in Parts 1 and 2.

## Loading
- coins: 8 rows inserted with an INSERT statement.
- prices_daily, daily_sentiment, posts_scored: Workbench Table Data Import
  Wizard. For prices_daily I mapped open, high, low, close to open_price,
  high_price, low_price, close_price.
- The wizard silently skipped the 34 price rows with a blank volume (4266 rows
  loaded instead of 4300), so I inserted those 34 rows with an INSERT
  statement, with volume_usd = NULL.

| Table | Rows in MySQL | Rows in Pandas |
|---|---|---|
| coins | 8 | 8 |
| prices_daily | 4300 | 4300 |
| daily_sentiment | 4245 | 4245 |
| posts_scored | 28081 | 28081 |

Foreign-key check (02_checks.sql): 0 orphan rows in all three child tables.

## Schema design decisions
- coins is the parent table. prices_daily, daily_sentiment and posts_scored
  each have a foreign key to coins(symbol).
- Primary keys: coins(symbol); prices_daily and daily_sentiment
  (symbol, trade_date); posts_scored (post_id, symbol), because one post can
  mention several coins.
- All columns are NOT NULL except volume_usd, which is blank for 34 rows.
- open, high, low, close became open_price, high_price, low_price,
  close_price to stay clear of reserved words.
- daily_sentiment has a foreign key to coins only, not to prices_daily,
  because some days have sentiment but no valid price.
- is_bot is stored as 0 or 1; dates use the DATE type.

## Portability rules followed
Only INNER JOIN and LEFT JOIN; no RIGHT or FULL OUTER JOIN; no CORR() or
SQRT(); no date functions, so "tomorrow" is day_no + 1. The only maths
function is LN(), which exists in MySQL and in SQLite 3.35 or later (the
notebook registers it for older builds).

## Queries and real output

Every query is in 03_queries.sql under the label shown. All were run in MySQL
Workbench.

### Q1: WHERE, ORDER BY, LIMIT, column aliases
The five BTC days with the highest traded volume.
```sql
SELECT trade_date AS day,
       close_price AS btc_close,
       volume_usd AS volume
FROM prices_daily
WHERE symbol = 'BTC' AND volume_usd IS NOT NULL
ORDER BY volume_usd DESC
LIMIT 5;
```
```text
day         btc_close     volume
2025-11-02  28200.205135  1004021349022
2026-01-26  37196.795327   385972763909
2025-03-02  45037.301581   337530746787
2025-04-24  34007.500454   311394994624
2025-10-01  30873.686153   295299196986
```
The highest-volume BTC day is 2 November 2025, the trough of the late-October
sell-off, with nearly three times the volume of the next day.

### Q2: DISTINCT
Which platforms appear in the scored posts?
```sql
SELECT DISTINCT source AS platform
FROM posts_scored
ORDER BY platform;
```
```text
platform
news
reddit
telegram
twitter
```

### Q3: GROUP BY with several aggregates
Posts, bot share and average mood by source.
```sql
SELECT source,
       COUNT(*) AS post_rows,
       ROUND(AVG(is_bot), 3) AS bot_share,
       ROUND(AVG(compound), 3) AS avg_compound
FROM posts_scored
GROUP BY source
ORDER BY source;
```
```text
source    post_rows  bot_share  avg_compound
news           3682      0.011        -0.018
reddit         6156      0.012        -0.028
telegram       5326      0.306         0.204
twitter       12917      0.137         0.076
```
Telegram has about 31% bot-like rows and the most positive mood; news and
Reddit have about 1% and a slightly negative mood.

### Q4: GROUP BY with HAVING
Coins with at least 400 trusted days (3 or more human posts).
```sql
SELECT symbol,
       COUNT(*) AS trusted_days,
       ROUND(AVG(avg_score), 3) AS mean_mood
FROM daily_sentiment
WHERE n_posts >= 3
GROUP BY symbol
HAVING COUNT(*) >= 400
ORDER BY trusted_days DESC;
```
```text
symbol  trusted_days  mean_mood
BTC              545     -0.005
ETH              536     -0.042
SOL              473     -0.022
DOGE             465     -0.029
XRP              458     -0.031
```
WHERE filters rows before grouping; HAVING filters groups after grouping, so
only HAVING can test COUNT(*). BNB, ADA and LINK (342, 312 and 257 trusted
days) are removed.

### Q5: INNER JOIN
Mood on the days that have both a price and a sentiment row.
```sql
SELECT p.symbol,
       COUNT(*) AS days_with_both,
       ROUND(AVG(s.avg_score), 3) AS mean_mood
FROM prices_daily p
INNER JOIN daily_sentiment s
        ON s.symbol = p.symbol AND s.day_no = p.day_no
GROUP BY p.symbol
ORDER BY p.symbol;
```
```text
symbol  days_with_both  mean_mood
ADA                504     -0.045
BNB                514     -0.021
BTC                538     -0.005
DOGE               530     -0.026
ETH                538     -0.044
LINK               497     -0.011
SOL                528     -0.022
XRP                532     -0.035
```
Why INNER JOIN: we only want to analyse mood on days where both a price and a
mood exist; INNER JOIN keeps exactly the matching rows. A LEFT JOIN would add
price days with no mood, which would only contribute empty values.

### Q6: LEFT JOIN
How many price days have no sentiment row?
```sql
SELECT p.symbol,
       COUNT(*) AS price_days,
       COUNT(s.day_no) AS with_sentiment,
       COUNT(*) - COUNT(s.day_no) AS without_sentiment
FROM prices_daily p
LEFT JOIN daily_sentiment s
       ON s.symbol = p.symbol AND s.day_no = p.day_no
GROUP BY p.symbol
ORDER BY without_sentiment DESC, p.symbol;
```
```text
symbol  price_days  with_sentiment  without_sentiment
LINK           537             497                 40
ADA            535             504                 31
BNB            537             514                 23
XRP            542             532                 10
DOGE           538             530                  8
SOL            535             528                  7
BTC            538             538                  0
ETH            538             538                  0
```
Why LEFT JOIN: we want to count the price days that have no mood. A LEFT JOIN
keeps every price row even when nothing matches, and COUNT(s.day_no) counts
only the matches because COUNT(column) skips NULLs. An INNER JOIN would drop
the unmatched days, so the gaps would be hidden. In total 119 of 4300 price
days have no sentiment row.

### Q7: CTE with LAG
The ten worst one-day price falls. The guard `prev_day_no = day_no - 1`
ensures the previous row is really the previous calendar day, so a gap never
creates a fake fall.
```sql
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
```
```text
symbol  trade_date  pct_change
DOGE    2025-11-16      -18.70
DOGE    2025-11-02      -18.40
XRP     2025-11-02      -15.15
DOGE    2025-10-29      -14.65
LINK    2026-05-20      -14.49
XRP     2025-10-31      -13.33
XRP     2025-11-03      -13.18
ADA     2025-11-01      -13.03
DOGE    2026-04-09      -12.97
DOGE    2026-06-26      -12.47
```
Six of the ten worst falls are between 29 October and 3 November 2025, the
late-October sell-off.

### Q8: CTE with a moving average (AVG OVER ... ROWS BETWEEN)
BTC mood and its 7-day moving average around the sell-off.
```sql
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
```
```text
trade_date  btc_close     mood_today  mood_7day_avg
2025-10-23  34698.396041      -0.281          0.033
2025-10-24  34222.581915      -0.161         -0.013
2025-10-25  34395.516027      -0.242         -0.033
2025-10-26  33558.311694      -0.243         -0.087
2025-10-27  33912.652483       0.009         -0.122
2025-10-28  33063.690715      -0.175         -0.163
2025-10-29  32720.810804      -0.126         -0.174
2025-10-30  32189.84677       -0.040         -0.140
2025-10-31  31129.659816      -0.331         -0.164
2025-11-01  30781.917906      -0.300         -0.172
2025-11-02  28200.205135      -0.348         -0.187
2025-11-04  28196.389866      -0.112         -0.203
2025-11-05  28931.393645       0.144         -0.165
2025-11-06  30129.19464        0.068         -0.150
2025-11-07  30679.172255       0.103         -0.088
```
BTC falls from about 34,700 to 28,200 and its 7-day mood average keeps
falling, reaching its lowest (-0.203) on 4 November, after the price trough.
Mood recovers after the price does, which agrees with the result that mood
follows price. 3 November is missing because BTC has no valid price that day.
ROWS BETWEEN counts the previous 6 rows, which equals 6 days only because BTC
has a sentiment row on every day.

### Q9: CTE with ROW_NUMBER
The two most positive trusted days for each coin.
```sql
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
```
```text
symbol  trade_date  mood   n_posts  position
ADA     2025-09-10  0.554        4         1
ADA     2026-03-26  0.538        5         2
BNB     2026-06-18  0.550        3         1
BNB     2025-05-24  0.532        3         2
BTC     2026-01-04  0.473       12         1
BTC     2026-03-27  0.461        6         2
DOGE    2026-06-02  0.609        4         1
DOGE    2025-07-02  0.555        4         2
ETH     2025-09-15  0.555        7         1
ETH     2026-06-02  0.476       10         2
LINK    2025-01-24  0.628        3         1
LINK    2025-11-14  0.589        3         2
SOL     2025-12-29  0.607        3         1
SOL     2026-05-10  0.542        3         2
XRP     2025-11-11  0.557        3         1
XRP     2025-01-15  0.548        3         2
```
The most positive days often rest on only 3 to 5 posts, which shows how noisy
a daily average of few posts is. Adding day_no to the ORDER BY breaks ties the
same way in MySQL and SQLite.

### Q10: the central query (CTE, NTILE)
Mood today on trusted days against the return tomorrow (log return from the
price of day_no + 1, so both prices must exist), in five mood quintiles.
```sql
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
```
```text
quintile  n_days  mean_mood  avg_next_ret_bps  up_share
1            658     -0.350             -13.9     0.485
2            657     -0.155             -36.5     0.441
3            657     -0.025              -9.6     0.492
4            657      0.103              41.2     0.560
5            657      0.295              20.9     0.530
```
The average next-day return does not rise step by step with mood: quintile 2
is below quintile 1, and quintile 4 is above quintile 5. This repeats the
Part 3 chart (d). The Part 3 chart used 3,237 rows because it also required a
return today; this query needs only mood today and the prices of today and
tomorrow, so it has 3,286 rows.

### Q11: correlation ingredients
Averages of x (mood), y (return), x*y, x*x and y*y for the lead (tomorrow's
return) and the same-day link (today's return). CORR() and SQRT() are not
allowed in SQL, so Python computes the correlation from these numbers.
```sql
(see 03_queries.sql, Q11: two CTEs, lead_rows and same_rows, joined by UNION ALL)
```
```text
link              n     mean_x       mean_y       mean_xy     mean_xx    mean_yy
lead (tomorrow)   3286  -0.02632208  0.00004182   0.00036654  0.0533373  0.00113981
same day (today)  3283  -0.02604799 -0.00025892   0.00200627  0.0532997  0.00129312
```
Correlation = (mean_xy - mean_x*mean_y) / sqrt((mean_xx - mean_x^2) *
(mean_yy - mean_y^2)), giving 0.0475 for the lead and 0.2424 for the same day.

### Q12: bot impact per coin
Mean daily mood from human posts only against all posts (bots included).
```sql
SELECT symbol,
       ROUND(AVG(avg_score), 3) AS human_only,
       ROUND(AVG(avg_score_all), 3) AS all_posts,
       ROUND(AVG(avg_score_all) - AVG(avg_score), 3) AS bot_effect
FROM daily_sentiment
GROUP BY symbol
ORDER BY bot_effect DESC;
```
```text
symbol  human_only  all_posts  bot_effect
DOGE        -0.027      0.097       0.124
ADA         -0.045      0.018       0.064
SOL         -0.022      0.023       0.045
BNB         -0.022     -0.021       0.001
BTC         -0.005     -0.004       0.000
LINK        -0.013     -0.013       0.000
XRP         -0.035     -0.035       0.000
ETH         -0.043     -0.044      -0.001
```
Bots change the mood of only three coins: DOGE, ADA and SOL.

### Q13: up days vs down days, by half of the day
Average mood of human posts posted early (UTC 00-11) or late (12-23) on days
when the price rose or fell (one row per post and coin mentioned).
```sql
(see 03_queries.sql, Q13: CTEs day_ret and human_posts, joined on symbol and date)
```
```text
day_type  half           post_rows  avg_compound
up day    early (00-11)       4595        -0.007
up day    late (12-23)        7128         0.054
down day  early (00-11)       4677        -0.040
down day  late (12-23)        7398        -0.104
```
The gap between up and down days is 0.158 for late posts but only 0.033 for
early posts, so late-day mood tracks the same day's price move much more,
as in the Part 3 time-of-day analysis.

## Cross-check: SQL vs Pandas

part4_crosscheck.ipynb loads the same CSV files into SQLite (through sqlite3),
runs the same SQL from 01_schema.sql and 03_queries.sql, and computes the same
quantities in Pandas, using the same definition of return (log of the price on
day_no + 1 over the price on day_no, only when both days exist).

```text
Row counts       coins 8 | prices_daily 4300 | daily_sentiment 4245 | posts_scored 28081
                 (SQL = Pandas for every table; 0 foreign-key violations)

                   rows SQL  rows Pandas  corr SQL  corr Pandas
mood vs tomorrow       3286         3286  0.047461     0.047461
mood vs today          3283         3283  0.242404     0.242404
```
Both correlations agree to 9 decimal places, the five quintile groups add up
to the same 3286 rows as the Pandas table, and the values equal the lag-correlation
profile of Part 3 at k = +1 (0.0475) and k = 0 (0.2424).

Differences, explained:
- The quintile table (Q10) has 3286 rows, while the Part 3 chart (d) has 3237,
  because Part 3 also required a return today.
- Quintile boundaries can differ slightly from pd.qcut, because NTILE splits
  the sorted rows into groups of equal size and breaks ties by symbol and day_no.
- Workbench (MySQL) and SQLite returned the same results for Q10 and Q11.

## Summary for management

**To:** Head of Research

**Does market mood lead price or follow it?** It follows it. Mood is closely
tied to what the price did on the same day, and only very weakly tied to what
the price does the next day.

**Size of the effect.** On a scale where 0 means no link and 1 means a perfect
link, mood and the same day's price move score 0.24, while mood and the next
day's move score 0.05. That next-day link explains only about 0.2% of
tomorrow's movement. When we sort days into five groups from gloomiest to
happiest, tomorrow's average return does not rise steadily from group to
group. Around the late-October 2025 fall, mood kept sinking for a couple of
days after the price had stopped falling.

**Biggest data-quality caveat.** About one in nine posts comes from bot-like
accounts that cheer for DOGE, ADA and SOL, so we removed them. Also, 119 of
4,300 price days have no mood reading, and many daily averages rest on only
three to five posts.

**Limits.** The data is synthetic, so none of this describes the real market.
Each coin has few usable days, and we made many analysis choices, so some
results may be chance.

**Recommendation.** Do not treat this mood score as an early signal. Repeat the
test on fresh data, with every setting chosen in advance, before drawing any
conclusion.