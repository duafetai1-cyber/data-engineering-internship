
CREATE TABLE audit_log (
    audit_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    procedure_name VARCHAR(100) NOT NULL,
    execution_status VARCHAR(20) NOT NULL,
    rows_loaded INTEGER,
    error_message TEXT,
    execution_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


CREATE OR REPLACE PROCEDURE full_load_sales()
LANGUAGE plpgsql
AS $$
DECLARE
    v_rows_loaded INTEGER := 0;
    v_error_message TEXT;
BEGIN

    BEGIN

        DELETE FROM staging_sales;

        INSERT INTO staging_sales
            (sale_id, product_name, quantity, price, sale_date)
        SELECT
            sale_id,
            product_name,
            quantity,
            price,
            sale_date
        FROM landing_sales;

        GET DIAGNOSTICS v_rows_loaded = ROW_COUNT;

    EXCEPTION WHEN OTHERS THEN

        GET STACKED DIAGNOSTICS
            v_error_message = MESSAGE_TEXT;

        INSERT INTO audit_log (
            procedure_name,
            execution_status,
            rows_loaded,
            error_message
        )
        VALUES (
            'full_load_sales',
            'FAILED',
            0,
            v_error_message
        );

        RAISE NOTICE 'Full Load failed: %', v_error_message;
        RETURN;

    END;

    INSERT INTO audit_log (
        procedure_name,
        execution_status,
        rows_loaded,
        error_message
    )
    VALUES (
        'full_load_sales',
        'SUCCESS',
        v_rows_loaded,
        NULL
    );

END;
$$;


SELECT *
FROM audit_log
ORDER BY audit_id DESC;