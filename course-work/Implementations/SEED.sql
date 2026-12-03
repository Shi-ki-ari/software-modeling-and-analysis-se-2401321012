TRUNCATE TABLE
    trades, orders, positions, watchlist_items, watchlists,
    instruments, exchanges, accounts, users
RESTART IDENTITY CASCADE;

INSERT INTO users (email, password_hash, first_name, last_name, country_code, kyc_status, created_at) VALUES
('ivan.petrov@example.com', 'hash_01', 'Ivan', 'Petrov', 'BG', 'Verified', NOW() - INTERVAL '400 days'),
('elena.dimitrova@example.com', 'hash_02', 'Elena', 'Dimitrova', 'BG', 'Verified', NOW() - INTERVAL '390 days'),
('georgi.ivanov@example.com', 'hash_03', 'Georgi', 'Ivanov', 'BG', 'Verified', NOW() - INTERVAL '380 days'),
('maria.nikolova@example.com', 'hash_04', 'Maria', 'Nikolova', 'DE', 'Verified', NOW() - INTERVAL '370 days'),
('lukas.weber@example.com', 'hash_05', 'Lukas', 'Weber', 'DE', 'Verified', NOW() - INTERVAL '360 days'),
('sophie.martin@example.com', 'hash_06', 'Sophie', 'Martin', 'FR', 'Verified', NOW() - INTERVAL '350 days'),
('james.smith@example.com', 'hash_07', 'James', 'Smith', 'GB', 'Verified', NOW() - INTERVAL '340 days'),
('anna.kowalska@example.com', 'hash_08', 'Anna', 'Kowalska', 'PL', 'Verified', NOW() - INTERVAL '330 days'),
('david.miller@example.com', 'hash_09', 'David', 'Miller', 'US', 'Verified', NOW() - INTERVAL '320 days'),
('nikola.stoev@example.com', 'hash_10', 'Nikola', 'Stoev', 'BG', 'Pending', NOW() - INTERVAL '30 days');

INSERT INTO accounts (user_id, account_number, account_type, base_currency, cash_balance, opened_at) VALUES
(1, 'U1000451', 'Cash',   'USD', 120000.00, NOW() - INTERVAL '395 days'),
(1, 'U1000452', 'Margin', 'EUR',  85000.00, NOW() - INTERVAL '380 days'),
(2, 'U1000453', 'Cash',   'EUR',  95000.00, NOW() - INTERVAL '385 days'),
(3, 'U1000454', 'Margin', 'USD', 150000.00, NOW() - INTERVAL '375 days'),
(4, 'U1000455', 'Cash',   'EUR', 110000.00, NOW() - INTERVAL '365 days'),
(5, 'U1000456', 'Margin', 'EUR', 140000.00, NOW() - INTERVAL '355 days'),
(6, 'U1000457', 'Cash',   'EUR',  90000.00, NOW() - INTERVAL '345 days'),
(7, 'U1000458', 'Margin', 'GBP', 130000.00, NOW() - INTERVAL '335 days'),
(8, 'U1000459', 'Cash',   'USD',  80000.00, NOW() - INTERVAL '325 days'),
(9, 'U1000460', 'Margin', 'USD', 200000.00, NOW() - INTERVAL '315 days'),
(9, 'U1000461', 'Cash',   'USD',  75000.00, NOW() - INTERVAL '300 days'),
(10,'U1000462', 'Cash',   'EUR',  10000.00, NOW() - INTERVAL '25 days');

INSERT INTO exchanges (mic_code, name, country_code, timezone) VALUES
('XNAS', 'NASDAQ', 'US', 'America/New_York'),
('XNYS', 'New York Stock Exchange', 'US', 'America/New_York'),
('XETR', 'XETRA', 'DE', 'Europe/Berlin'),
('XLON', 'London Stock Exchange', 'GB', 'Europe/London'),
('XAMS', 'Euronext Amsterdam', 'NL', 'Europe/Amsterdam');

INSERT INTO instruments (exchange_id, ticker, name, asset_class, currency, sector) VALUES
(1, 'AAPL',  'Apple Inc.',                        'Stock', 'USD', 'Technology'),
(1, 'MSFT',  'Microsoft Corp.',                   'Stock', 'USD', 'Technology'),
(1, 'NVDA',  'NVIDIA Corp.',                      'Stock', 'USD', 'Technology'),
(1, 'AMZN',  'Amazon.com Inc.',                   'Stock', 'USD', 'Consumer Discretionary'),
(2, 'JPM',   'JPMorgan Chase & Co.',              'Stock', 'USD', 'Financials'),
(2, 'PFE',   'Pfizer Inc.',                       'Stock', 'USD', 'Healthcare'),
(2, 'XOM',   'Exxon Mobil Corp.',                 'Stock', 'USD', 'Energy'),
(2, 'VOO',   'Vanguard S&P 500 ETF',              'ETF',   'USD', 'Broad Market'),
(2, 'GLD',   'SPDR Gold Shares',                  'ETF',   'USD', 'Commodities'),
(2, 'TLT',   'iShares 20+ Year Treasury Bond ETF','Bond',  'USD', 'Fixed Income'),
(3, 'VWCE',  'Vanguard FTSE All-World UCITS ETF', 'ETF',   'EUR', 'Broad Market'),
(3, 'SAP',   'SAP SE',                            'Stock', 'EUR', 'Technology'),
(3, 'SIE',   'Siemens AG',                        'Stock', 'EUR', 'Industrials'),
(4, 'VUAA',  'Vanguard S&P 500 UCITS ETF',        'ETF',   'GBP', 'Broad Market'),
(5, 'ASML',  'ASML Holding N.V.',                 'Stock', 'EUR', 'Technology');

INSERT INTO watchlists (user_id, name) VALUES
(1, 'Core ETFs'),
(1, 'US Tech'),
(2, 'European Equities'),
(3, 'Dividends & Value'),
(4, 'Long-Term Hold'),
(5, 'Semiconductors'),
(7, 'UK & Global ETFs'),
(9, 'Macro Hedges');

INSERT INTO watchlist_items (watchlist_id, instrument_id) VALUES
(1, 8), (1, 11), (1, 9), (1, 14),
(2, 1), (2, 2), (2, 3), (2, 4),
(3, 11), (3, 12), (3, 13), (3, 15),
(4, 5), (4, 6), (4, 7),
(5, 8), (5, 11), (5, 10),
(6, 3), (6, 15), (6, 1),
(7, 14), (7, 11), (7, 9),
(8, 9), (8, 10), (8, 7);

DO $$
DECLARE
    v_i INT;
    v_acc_id INT;
    v_inst_id INT;
    v_order_id INT;
    v_order_type VARCHAR(20);
    v_qty DECIMAL(18,6);
    v_base_price DECIMAL(18,4);
    v_exec_price DECIMAL(18,4);
    v_comm DECIMAL(10,4);
    v_ts TIMESTAMP;
    v_held_qty DECIMAL(18,6);
    v_prices DECIMAL(18,4)[] := ARRAY[
        225.00, 420.00, 135.00, 195.00, 215.00,
        28.50, 118.00, 520.00, 245.00, 92.00,
        128.00, 210.00, 180.00, 105.00, 740.00
    ];
    v_types VARCHAR(20)[] := ARRAY['Market', 'Limit', 'Stop'];
BEGIN
    FOR v_i IN 1..180 LOOP
        v_acc_id     := 1 + floor(random() * 11)::INT;
        v_inst_id    := 1 + floor(random() * 15)::INT;
        v_order_type := v_types[1 + floor(random() * 3)::INT];
        v_qty        := 1 + floor(random() * 15)::INT;
        v_base_price := v_prices[v_inst_id];
        v_exec_price := ROUND((v_base_price * (0.85 + random() * 0.30))::NUMERIC, 2);
        v_comm       := ROUND((1.00 + random() * 3.50)::NUMERIC, 2);
        v_ts         := NOW() - (floor(random() * 360) || ' days')::INTERVAL
                              - (floor(random() * 8) || ' hours')::INTERVAL;

        INSERT INTO orders (account_id, instrument_id, order_type, side, quantity, limit_price, status, created_at)
        VALUES (
            v_acc_id, v_inst_id, v_order_type, 'Buy', v_qty,
            CASE WHEN v_order_type = 'Limit' THEN v_exec_price ELSE NULL END,
            'Submitted', v_ts
        )
        RETURNING order_id INTO v_order_id;

        INSERT INTO trades (order_id, executed_price, executed_qty, commission, executed_at)
        VALUES (v_order_id, v_exec_price, v_qty, v_comm, v_ts + INTERVAL '2 minutes');
    END LOOP;

    FOR v_i IN 1..40 LOOP
        SELECT account_id, instrument_id, quantity
        INTO v_acc_id, v_inst_id, v_held_qty
        FROM positions
        WHERE quantity >= 2
        ORDER BY random()
        LIMIT 1;

        EXIT WHEN NOT FOUND;

        v_qty        := GREATEST(1, floor(v_held_qty * (0.25 + random() * 0.45)))::INT;
        v_order_type := v_types[1 + floor(random() * 2)::INT];
        v_base_price := v_prices[v_inst_id];
        v_exec_price := ROUND((v_base_price * (0.90 + random() * 0.30))::NUMERIC, 2);
        v_comm       := ROUND((1.00 + random() * 3.50)::NUMERIC, 2);
        v_ts         := NOW() - (floor(random() * 90) || ' days')::INTERVAL;

        INSERT INTO orders (account_id, instrument_id, order_type, side, quantity, limit_price, status, created_at)
        VALUES (
            v_acc_id, v_inst_id, v_order_type, 'Sell', v_qty,
            CASE WHEN v_order_type = 'Limit' THEN v_exec_price ELSE NULL END,
            'Submitted', v_ts
        )
        RETURNING order_id INTO v_order_id;

        INSERT INTO trades (order_id, executed_price, executed_qty, commission, executed_at)
        VALUES (v_order_id, v_exec_price, v_qty, v_comm, v_ts + INTERVAL '1 minute');
    END LOOP;

    FOR v_i IN 1..20 LOOP
        v_acc_id     := 1 + floor(random() * 11)::INT;
        v_inst_id    := 1 + floor(random() * 15)::INT;
        v_base_price := v_prices[v_inst_id];
        v_ts         := NOW() - (floor(random() * 30) || ' days')::INTERVAL;

        INSERT INTO orders (account_id, instrument_id, order_type, side, quantity, limit_price, status, created_at)
        VALUES (
            v_acc_id, v_inst_id, 'Limit', 'Buy',
            1 + floor(random() * 10)::INT,
            ROUND((v_base_price * 0.80)::NUMERIC, 2),
            CASE WHEN v_i % 2 = 0 THEN 'Cancelled' ELSE 'Submitted' END,
            v_ts
        );
    END LOOP;
END $$;