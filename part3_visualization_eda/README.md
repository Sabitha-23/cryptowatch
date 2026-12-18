# Part 3: Visualisation, EDA and Business Thinking

The data is synthetic (made by the program team's generator). No result here
is a finding about the real crypto market or investment advice.

## Install and run
1. Open part3_cryptowatch.ipynb in Google Colab.
2. Create a folder named data and upload the five CSV files from data/.
3. Run Runtime > Restart and run all. Charts are saved in charts/.
The notebook rebuilds the coin x day panel itself, using the Part 2 code.

## Where everything is
All chart interpretations, the outlier decision, the lead-or-lag conclusion,
the time-of-day analysis, the bootstrap and permutation explanations, the
regime comment, the business memo and the limitations are written in the
notebook's text cells. The sensitivity table and the main numbers are repeated
below.

## Panel and modelling rows
- Panel: 8 coins x 546 days = 4368 rows, 30 columns.
- Modelling rows (trusted mood, return today and tomorrow): 3237.
- Trusted mood needs at least 3 human English posts that day.

## Charts (charts/ folder)
a rebased prices | b post volume | c distributions | d mood vs next-day return
e lag-correlation profile | f coin x lag heatmap | g per-coin intervals
h sensitivity | i rolling 90-day correlation

## Main findings
- Mood mostly follows price: the largest correlation is at k = -1 (0.28), the
  same-day link is 0.24, and the lead (k = +1) is 0.05.
- Early mood relates to yesterday's return (0.27); late mood to the same day's
  return (0.28). Both are weak with the next day's return.
- Lead bootstrap interval: 0.009 to 0.085 (2000 date-cluster resamples,
  seed 42); permutation p-value 0.0085. It explains about 0.2% of tomorrow's
  return.
- IQR outliers: 73 returns (1.72%), kept because they are real big moves.
  Skew: returns -0.25, sentiment -0.02.

## Sensitivity
| Variant | Same day | Lead | Days used |
|---|---|---|---|
| Baseline (extended, humans only, 3+ posts) | 0.2424 | 0.0475 | 3388 |
| Starter lexicon | 0.2221 | 0.0495 | 3388 |
| Bots kept | 0.1923 | 0.0354 | 3458 |
| Min 1 post | 0.2069 | 0.0445 | 4245 |
| Min 5 posts | 0.2876 | 0.0748 | 2252 |
| Min 10 posts | 0.3949 | 0.1229 | 658 |

The posts threshold matters most and the lexicon least. In every variant the
lead is much smaller than the same-day link.

## Regimes
Lead correlation: calm 0.060, normal 0.061, turbulent 0.014; all intervals
include or touch zero. The rolling 90-day value ranges from -0.038 to 0.117.

## Avoiding look-ahead
Each day's mood uses only posts from that UTC day. Every shift moves one
calendar day (asserted), and sent_lag1 equals the previous day's value
(asserted). Next-day returns are used only as the outcome.