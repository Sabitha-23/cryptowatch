-- Row counts of every table
SELECT 'coins' AS table_name, COUNT(*) AS n_rows FROM coins
UNION ALL SELECT 'prices_daily', COUNT(*) FROM prices_daily
UNION ALL SELECT 'daily_sentiment', COUNT(*) FROM daily_sentiment
UNION ALL SELECT 'posts_scored', COUNT(*) FROM posts_scored;

-- Foreign-key check: rows whose symbol is not in coins (should all be 0)
SELECT 'prices_daily' AS child_table, COUNT(*) AS orphan_rows
FROM prices_daily p LEFT JOIN coins c ON c.symbol = p.symbol
WHERE c.symbol IS NULL
UNION ALL
SELECT 'daily_sentiment', COUNT(*)
FROM daily_sentiment d LEFT JOIN coins c ON c.symbol = d.symbol
WHERE c.symbol IS NULL
UNION ALL
SELECT 'posts_scored', COUNT(*)
FROM posts_scored s LEFT JOIN coins c ON c.symbol = s.symbol
WHERE c.symbol IS NULL;