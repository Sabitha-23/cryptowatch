# CryptoWatch: Market Sentiment Tracker

A mini project that asks: is the mood on social media related to crypto price
moves, and does mood lead price (an early signal) or lag it (a reaction)?
The analysis uses a rule-based sentiment scorer built from scratch (no
machine learning and no NLP libraries) and answers the question in Python,
Pandas, charts and SQL.

## Data note
The data is **synthetic**. It was produced with a fixed random seed by the
program team's generator and provided as CSV files. The coin names are real,
but the prices, posts and accounts are simulated, so no result here is a
finding about the real crypto market, and nothing here is investment advice.
"Real-time" in the title means a frozen snapshot (1 January 2025 to
30 June 2026); nothing is downloaded or updated.

## Parts
| Part | Folder | What it covers |
|---|---|---|
| 1 | [part1_python_foundations](part1_python_foundations/) | Cleaning prices and posts in core Python, bot-like accounts, the lexicon scorer |
| 2 | [part2_numpy_pandas](part2_numpy_pandas/) | The same cleaning in Pandas, returns and volatility, daily sentiment, lag features, exports |
| 3 | [part3_visualization_eda](part3_visualization_eda/) | Charts, lead or lag, uncertainty, sensitivity, regimes, the business memo |
| 4 | [part4_sql](part4_sql/) | The database, 13 SQL queries, the SQL vs Pandas cross-check, the management summary |

Each folder is self-contained, with its own data/, requirements.txt and
README.md.

## Main finding (on this synthetic data)
Mood mostly follows price. The same-day correlation is 0.24 and the largest
link is with the previous day's return (0.28), while mood today and the
return tomorrow have a correlation of only 0.05 (about 0.2% of the variation).
The result holds across the cleaning choices tested, and it is not a trading
edge.

## Repository history
Each Part was developed on its own feature branch (part1-cleaning,
part2-wrangling, part3-eda, part4-sql) with several commits and merged into
main (see git log --graph --all).

## Optional stretch: from snapshot to "real time"
Prices could come from a free public candle endpoint that needs no key (open,
high, low, close and volume mapped onto prices_daily, noting the different
column order) and headlines from public news RSS feeds (the "news" source).
A live feed would bring rate limits, outages, a different definition of a day,
other timestamp formats, duplicate headlines and bots. The cleaning rules to
re-check first are the duplicate, unit-error, stale-price and bot-like rules
and the 3-post trusted threshold. A live system must be re-validated before
anyone acts on a sentiment number, because the relationship found here, if
any, may not hold on real data.