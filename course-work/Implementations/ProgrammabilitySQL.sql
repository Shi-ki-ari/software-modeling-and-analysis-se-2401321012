CREATE OR REPLACE FUNCTION fn_calculate_unrealized_pnl(
    p_account_id INT,
    p_instrument_id INT,
    p_current_price DECIMAL(18,4)
)
RETURNS DECIMAL(18,2)
LANGUAGE plpgsql
AS $$
DECLARE
    v_qty DECIMAL(18,6);
    v_avg_cost DECIMAL(18,4);
BEGIN
    SELECT quantity, avg_cost_basis
    INTO v_qty, v_avg_cost
    FROM positions
    WHERE account_id = p_account_id AND instrument_id = p_instrument_id;

    IF NOT FOUND THEN
        RETURN 0.00;
    END IF;

    RETURN ROUND((p_current_price - v_avg_cost) * v_qty, 2);
END;
$$;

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
DECLARE
    v_cash DECIMAL(18,2);
    v_held_qty DECIMAL(18,6);
BEGIN
    IF p_side = 'Buy' THEN
        SELECT cash_balance INTO v_cash FROM accounts WHERE account_id = p_account_id;
        IF v_cash IS NULL THEN
            RAISE EXCEPTION 'Account % not found', p_account_id;
        END IF;
        IF p_limit_price IS NOT NULL AND v_cash < (p_quantity * p_limit_price) THEN
            RAISE EXCEPTION 'Insufficient cash balance (Available: %, Required: %)', v_cash, (p_quantity * p_limit_price);
        END IF;
    ELSIF p_side = 'Sell' THEN
        SELECT COALESCE(quantity, 0) INTO v_held_qty
        FROM positions
        WHERE account_id = p_account_id AND instrument_id = p_instrument_id;

        IF COALESCE(v_held_qty, 0) < p_quantity THEN
            RAISE EXCEPTION 'Insufficient shares to sell (Held: %, Requested: %)', COALESCE(v_held_qty, 0), p_quantity;
        END IF;
    ELSE
        RAISE EXCEPTION 'Invalid order side: %. Must be Buy or Sell.', p_side;
    END IF;

    INSERT INTO orders (account_id, instrument_id, order_type, side, quantity, limit_price, status)
    VALUES (p_account_id, p_instrument_id, p_order_type, p_side, p_quantity, p_limit_price, 'Submitted');
END;
$$;

CREATE OR REPLACE FUNCTION fn_process_trade_execution()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_account_id INT;
    v_instrument_id INT;
    v_side VARCHAR(10);
    v_gross_amount DECIMAL(18,2);
BEGIN
    SELECT account_id, instrument_id, side
    INTO v_account_id, v_instrument_id, v_side
    FROM orders
    WHERE order_id = NEW.order_id;

    v_gross_amount := ROUND(NEW.executed_price * NEW.executed_qty, 2);

    UPDATE orders
    SET status = 'Filled'
    WHERE order_id = NEW.order_id;

    IF v_side = 'Buy' THEN
        UPDATE accounts
        SET cash_balance = cash_balance - (v_gross_amount + NEW.commission)
        WHERE account_id = v_account_id;

        INSERT INTO positions (account_id, instrument_id, quantity, avg_cost_basis, updated_at)
        VALUES (v_account_id, v_instrument_id, NEW.executed_qty, NEW.executed_price, NEW.executed_at)
        ON CONFLICT (account_id, instrument_id) DO UPDATE
        SET
            avg_cost_basis = ((positions.quantity * positions.avg_cost_basis) + (NEW.executed_qty * NEW.executed_price))
                             / (positions.quantity + NEW.executed_qty),
            quantity = positions.quantity + NEW.executed_qty,
            updated_at = NEW.executed_at;

    ELSIF v_side = 'Sell' THEN
        UPDATE accounts
        SET cash_balance = cash_balance + (v_gross_amount - NEW.commission)
        WHERE account_id = v_account_id;

        UPDATE positions
        SET quantity = quantity - NEW.executed_qty,
            updated_at = NEW.executed_at
        WHERE account_id = v_account_id AND instrument_id = v_instrument_id;

        DELETE FROM positions
        WHERE account_id = v_account_id AND instrument_id = v_instrument_id AND quantity <= 0;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_after_trade_insert ON trades;

CREATE TRIGGER trg_after_trade_insert
AFTER INSERT ON trades
FOR EACH ROW
EXECUTE FUNCTION fn_process_trade_execution();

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