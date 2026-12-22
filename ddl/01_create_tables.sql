
-- ============================================
-- Inspire11 Data Engineering Internship
-- Phase 1 - Database Setup
-- Database: internship_db
-- ============================================

-- 1. LANDING TABLE
-- Stores incoming source sales data.

CREATE TABLE public.landing_sales (
    sale_id INTEGER PRIMARY KEY,
    product_name VARCHAR(100),
    quantity INTEGER,
    price NUMERIC(10,2),
    sale_date DATE,
    change_version INTEGER DEFAULT 1
);


-- 2. STAGING TABLE
-- Stores processed and synchronized sales data.

CREATE TABLE public.staging_sales (
    sale_id INTEGER PRIMARY KEY,
    product_name VARCHAR(100),
    quantity INTEGER,
    price NUMERIC(10,2),
    sale_date DATE
);


-- 3. CONFIGURATION TABLE
-- Tracks the last processed version.

CREATE TABLE public.load_config (
    process_name VARCHAR(100) PRIMARY KEY,
    last_processed_version INTEGER NOT NULL
);


-- 4. AUDIT LOG TABLE
-- Records procedure execution results and errors.

CREATE TABLE public.audit_log (
    audit_id INTEGER GENERATED ALWAYS AS IDENTITY
        PRIMARY KEY,
    procedure_name VARCHAR(100) NOT NULL,
    execution_status VARCHAR(20) NOT NULL,
    rows_loaded INTEGER,
    error_message TEXT,
    execution_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- 5. SEED ROW
-- The incremental load needs a starting version.
-- Version 0 means "nothing processed yet", so the first run loads everything.
INSERT INTO public.load_config (process_name, last_processed_version)
VALUES ('incremental_sales', 0)
ON CONFLICT (process_name) DO NOTHING;
