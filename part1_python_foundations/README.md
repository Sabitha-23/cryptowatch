# Part 1: Python Foundations and Data Structures

## Data note
The data is synthetic, made by the program team's generator. Nothing here is a
finding about the real crypto market or investment advice.

## Install and run
1. Open part1_cryptowatch.ipynb in Google Colab.
2. Create a folder named data and upload the five CSV files from data/.
3. Run Runtime > Restart and run all.
(Libraries are listed in requirements.txt.)

## Price cleaning (4341 rows to 4300)
| Rule | Count | Reason |
|---|---|---|
| Blank volume kept as None | 34 | Unknown is not zero |
| Duplicates removed (keep last) | 30 | Project rule |
| Unit errors rescaled | 7 | More than 20x from the coin's median |
| Unit errors dropped | 0 | All could be rescaled |
| High/low swapped | 8 | High cannot be below low |
| Stale rows dropped | 11 | Repeated close or zero volume |

Symbols are upper-cased with -USD removed. Two date formats are parsed.
All eight coins have a valid price on 480 of 546 days.

## Post cleaning (33904 rows to 32426)
| Rule | Count | Reason |
|---|---|---|
| Exact duplicate post_id removed (keep first) | 501 | Same post recorded twice |
| Near duplicates removed (15 minutes) | 977 | Copy-pasted text would be counted many times |
| Blank engagement kept as unknown | 1026 | Unknown is not zero |
| Blank timestamp kept without a date | 12 | No day can be assigned |

The 15 minutes are measured from the previous copy.

## Bot-like accounts
Rule: account age under 60 days and followers under 150.
3748 posts (11.6%) from 344 accounts were flagged.

## Scorer
Lexicon words add their score. An intensifier or dampener just before a word
multiplies it, and a negator in the 2 words before flips the sign.
Label: positive if total >= 1, negative if <= -1, otherwise neutral.
18 slang and emoji entries were added.

English posts: 27568. Coverage went from 54.0% to 70.7%.
Positive 10662, neutral 8791, negative 8115 (bot posts included).

## Interpretations
The bot discussion, hand-trace and data structure reasons are in the
notebook's text cells.