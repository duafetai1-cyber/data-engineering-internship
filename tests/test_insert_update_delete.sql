-- ============================================
-- INSERT, UPDATE, DELETE - Integration Test
-- Run ONLY in internship_setup_test
-- ============================================

-- Prerequisites:
-- landing_sales, staging_sales and audit_log must exist.
-- insert_update_delete_sales() must be created.
-- Execute the entire script in order.
-- Part 1 tests insert, update, delete. Part 2 tests the empty-source guard.

-- ============================================
-- PART 1: insert, update, delete
-- ============================================
BEGIN;

DO $$
BEGIN
    IF current_database() <>
