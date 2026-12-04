-- function
CREATE OR REPLACE FUNCTION fn_calculate_unrealized_pnl(
    p_account_id INT,
    p_instrument_id INT,
    p_current_price DECIMAL(18,4)
)
RETURNS DECIMAL(18,2)
LANGUAGE sql
AS $$
    SELECT COALESCE(
        (SELECT ROUND((p_current_price - avg_cost_basis) * quantity, 2)
         FROM positions
         WHERE account_id = p_account_id AND instrument_id = p_instrument_id),
        0.00
    );
$$;

-- stored procedure
CREATE OR REPLACE PROCEDURE sp_place_order(
    p_account_id INT,
    p_instrument_id INT,
    p_order_type VARCHAR(20),
    p_side VARCHAR(10),
    p_quantity DECIMAL(18,6),
    p_limit_price DECIMAL(18,4) DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO orders (account_id, instrument_id, order_type, side, quantity, limit_price, status)
    VALUES (p_account_id, p_instrument_id, p_order_type, p_side, p_quantity, p_limit_price, 'Submitted');
END;
$$;

-- trigger
CREATE OR REPLACE FUNCTION fn_mark_order_filled()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    UPDATE orders
    SET status = 'Filled'
    WHERE order_id = NEW.order_id;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_after_trade_insert ON trades;

CREATE TRIGGER trg_after_trade_insert
AFTER INSERT ON trades
FOR EACH ROW
EXECUTE FUNCTION fn_mark_order_filled();

-- view
CREATE OR REPLACE VIEW vw_trade_analytics AS
SELECT
    t.trade_id,
    t.executed_at,
    DATE(t.executed_at) AS trade_date,
    o.order_type,
    o.side,
    t.executed_qty,
    t.executed_price,
    ROUND(t.executed_qty * t.executed_price, 2) AS gross_amount,
    t.commission,
    i.ticker,
    i.name AS instrument_name,
    i.asset_class,
    i.sector,
    i.currency AS instrument_currency,
    e.mic_code,
    e.name AS exchange_name,
    a.account_number,
    a.account_type,
    a.base_currency,
    u.country_code AS user_country
FROM trades t
JOIN orders o       ON t.order_id = o.order_id
JOIN accounts a     ON o.account_id = a.account_id
JOIN users u        ON a.user_id = u.user_id
JOIN instruments i  ON o.instrument_id = i.instrument_id
JOIN exchanges e    ON i.exchange_id = e.exchange_id;
