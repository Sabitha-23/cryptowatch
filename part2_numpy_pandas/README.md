# Part 2: NumPy and Pandas

The data is synthetic. Nothing here is a finding about the real crypto market
or investment advice.

## Install and run
1. Open part2_cryptowatch.ipynb in Google Colab.
2. Create a folder named data and upload the five CSV files from data/.
3. Run Runtime > Restart and run all. The exports are downloaded as a zip.

## Price cleaning (4341 rows to 4300, same as Part 1)
| Rule | Count | Reason |
|---|---|---|
| Symbols upper-cased, -USD removed | - | One name per coin |
| Two date formats parsed | - | One date type |
| Blank volume kept as NaN | 34 | Unknown is not zero |
| Duplicate symbol and date, keep last | 30 | Project rule |
| Unit errors rescaled (more than 20x from median) | 7 | Wrong unit |
| High/low swapped | 8 | High cannot be below low |
| Stale rows dropped | 11 | Frozen price feed |

## Post cleaning (33904 rows to 32426, same as Part 1)
| Rule | Count | Reason |
|---|---|---|
| Exact duplicate post_id, keep first | 501 | Same post twice |
| Near duplicates within 15 minutes of the previous copy | 977 | Copy-paste |
| Bot-like: age under 60 days and followers under 150 | 3748 | Hype accounts |
| Only English posts scored | 27568 | The lexicon is English |

Mean compound score: bot-like 0.675, others -0.026.

## Design decisions
- Calendar: all 8 coins x 546 days, so missing days (68) are visible as NaN.
- Returns are log returns between consecutive days only.
- Volatility: 7-day (min_periods 5) and 30-day (min_periods 20).
- Daily sentiment uses human English posts. Bot-inclusive, early and late
  versions are also computed.
- Trusted sentiment needs 3 or more posts: 77.6% of coin-days. A higher
  threshold is more reliable but loses days.
- Merge: left join onto the calendar, validated one-to-one, row count asserted.
- Regimes are cut using each coin's whole period, so they are descriptive only.

## Checks passed
- Price and post counts equal Part 1.
- Every shift moves one calendar day.
- sent_lag1 equals the previous day's sentiment.
- ret_next equals the next day's return.

## Exports (exports/ folder)
coins (8), prices_daily (4300), daily_sentiment (4245), posts_scored (28081).
Posts without a coin or timestamp are left out of posts_scored.