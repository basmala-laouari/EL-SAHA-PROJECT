-- ============================================================================
-- 52_tx_stock.sql
-- Lot 5 — Scenario 3: Concurrent stock update with SAVEPOINT
-- Two sessions on LABO: TEST_USER_A and TEST_USER_B
-- Demonstrates: row lock preventing lost update + SAVEPOINT partial rollback
-- ============================================================================
-- Prerequisites (run once on LABO as SYSTEM):
--   CREATE USER TEST_USER_A IDENTIFIED BY "TestA2026!";
--   CREATE USER TEST_USER_B IDENTIFIED BY "TestB2026!";
--   GRANT CREATE SESSION TO TEST_USER_A;
--   GRANT CREATE SESSION TO TEST_USER_B;
--   GRANT SELECT, UPDATE ON ELSAHA_ADMIN.MEDICAMENT TO TEST_USER_A;
--   GRANT SELECT, UPDATE ON ELSAHA_ADMIN.MEDICAMENT TO TEST_USER_B;
-- ============================================================================
-- Notes on data hygiene:
--   Reset the target stock to a known baseline before starting:
--     UPDATE MEDICAMENT SET STOCK = 250 WHERE ID_MEDICAMENT = 1;
--     UPDATE MEDICAMENT SET STOCK = 100 WHERE ID_MEDICAMENT = 2;
--     COMMIT;
-- ============================================================================

SET TIMING ON
SET LINESIZE 200

-- ============================================================================
-- WINDOW A — connect as TEST_USER_A@LABO
-- ============================================================================
PROMPT ============================================================
PROMPT WINDOW A (TEST_USER_A)
PROMPT ============================================================

PROMPT --- A1. Read baseline stock ---
SELECT ID_MEDICAMENT, STOCK
FROM ELSAHA_ADMIN.MEDICAMENT
WHERE ID_MEDICAMENT = 1;
-- Expected: 1 | 250

PROMPT --- A2. Start the transaction: decrement #1 (do NOT commit) ---
UPDATE ELSAHA_ADMIN.MEDICAMENT
SET STOCK = STOCK - 10
WHERE ID_MEDICAMENT = 1;
-- Expected: 1 row updated (STOCK=240, uncommitted, row lock held on #1)

PROMPT --- A3. Create a savepoint before the second update ---
SAVEPOINT before_second_update;

PROMPT --- A4. Decrement #2 (also uncommitted) ---
UPDATE ELSAHA_ADMIN.MEDICAMENT
SET STOCK = STOCK - 5
WHERE ID_MEDICAMENT = 2;
-- Expected: 1 row updated (#2 = 95, uncommitted)

PROMPT --- A5. Partial rollback: undo only the second update ---
ROLLBACK TO SAVEPOINT before_second_update;
-- Expected: Rollback complete. #2 is back to 100. #1 is still at 240 (uncommitted).

PROMPT --- A6. LEAVE WINDOW A OPEN (do not commit yet).

PROMPT --- A7. After Window B hangs (Step B2), come back and commit ---
COMMIT;
-- Expected: Commit complete. #1 is now 240.

-- ============================================================================
-- WINDOW B — connect as TEST_USER_B@LABO
-- ============================================================================
PROMPT ============================================================
PROMPT WINDOW B (TEST_USER_B)
PROMPT ============================================================

PROMPT --- B1. Read stock (A's update is uncommitted, so B sees 250) ---
SELECT ID_MEDICAMENT, STOCK
FROM ELSAHA_ADMIN.MEDICAMENT
WHERE ID_MEDICAMENT = 1;
-- Expected: 1 | 250 (isolation proof — B sees pre-A value)

PROMPT --- B2. Try to decrement the same row — should HANG ---
UPDATE ELSAHA_ADMIN.MEDICAMENT
SET STOCK = STOCK - 5
WHERE ID_MEDICAMENT = 1;
-- Expected: HANGS (spinner) — waiting on A's row lock on #1

PROMPT --- B3. After A commits (Step A7), the update executes ---
-- Expected: 1 row updated (B sees 240, writes 235)

PROMPT --- B4. Commit B ---
COMMIT;

-- ============================================================================
-- VERIFICATION (run on LABO as ELSAHA_ADMIN)
-- ============================================================================
PROMPT ============================================================
PROMPT VERIFICATION
PROMPT ============================================================
PROMPT SELECT ID_MEDICAMENT, STOCK
PROMPT FROM MEDICAMENT
PROMPT WHERE ID_MEDICAMENT IN (1, 2)
PROMPT ORDER BY ID_MEDICAMENT;
PROMPT -- Expected:
PROMPT --   #1 = 235 (250 − 10 − 5, no updates lost)
PROMPT --   #2 = 100 (SAVEPOINT rollback undid the −5)

-- ============================================================================
-- CLEANUP
-- ============================================================================
PROMPT UPDATE MEDICAMENT SET STOCK = 250 WHERE ID_MEDICAMENT = 1;
PROMPT COMMIT;