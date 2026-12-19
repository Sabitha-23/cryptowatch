-- CryptoWatch Part 4: schema (portable: MySQL and SQLite)
-- Drop child tables first, then the parent table.
DROP TABLE IF EXISTS posts_scored;
DROP TABLE IF EXISTS daily_sentiment;
DROP TABLE IF EXISTS prices_daily;
DROP TABLE IF EXISTS coins;

CREATE TABLE coins (
    symbol   VARCHAR(10) NOT NULL,
    name     VARCHAR(50) NOT NULL,
    category VARCHAR(50) NOT NULL,
    PRIMARY KEY (symbol)
);

CREATE TABLE prices_daily (
    symbol      VARCHAR(10) NOT NULL,
    trade_date  DATE        NOT NULL,
    day_no      INT         NOT NULL,
    open_price  DOUBLE      NOT NULL,
    high_price  DOUBLE      NOT NULL,
    low_price   DOUBLE      NOT NULL,
    close_price DOUBLE      NOT NULL,
    volume_usd  DOUBLE      NULL,
    PRIMARY KEY (symbol, trade_date),
    FOREIGN KEY (symbol) REFERENCES coins (symbol)
);

CREATE TABLE daily_sentiment (
    symbol        VARCHAR(10) NOT NULL,
    trade_date    DATE        NOT NULL,
    day_no        INT         NOT NULL,
    n_posts       INT         NOT NULL,
    avg_score     DOUBLE      NOT NULL,
    pos_share     DOUBLE      NOT NULL,
    neg_share     DOUBLE      NOT NULL,
    n_posts_all   INT         NOT NULL,
    avg_score_all DOUBLE      NOT NULL,
    PRIMARY KEY (symbol, trade_date),
    FOREIGN KEY (symbol) REFERENCES coins (symbol)
);

CREATE TABLE posts_scored (
    post_id    VARCHAR(10) NOT NULL,
    symbol     VARCHAR(10) NOT NULL,
    post_date  DATE        NOT NULL,
    post_hour  INT         NOT NULL,
    source     VARCHAR(20) NOT NULL,
    is_bot     INT         NOT NULL,
    raw_score  DOUBLE      NOT NULL,
    compound   DOUBLE      NOT NULL,
    label      VARCHAR(10) NOT NULL,
    PRIMARY KEY (post_id, symbol),
    FOREIGN KEY (symbol) REFERENCES coins (symbol)
);