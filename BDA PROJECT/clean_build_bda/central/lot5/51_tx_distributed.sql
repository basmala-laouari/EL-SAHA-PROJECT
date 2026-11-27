-- ============================================================================
-- 51_tx_distributed.sql  — DESIGN ONLY
-- Lot 5 — Scenario 2 (original design): distributed write with site failure
-- Status: designed and scripted, execution deferred (VM shutdown risk).
--         Replaced in the executed deliverable by 51_tx_read_consistency.sql.
-- ============================================================================
-- This file demonstrates the two-phase commit (2PC) in-doubt scenario:
--   1. Session A inserts on SOINS via LINK_SOINS (uncommitted)
--   2. Admin shuts down SOINS
--   3. Session A inserts locally on CENTRAL
--   4. Session A issues COMMIT → ORA-02054 (in-doubt)
--   5. Admin restarts SOINS
--   6. Session A resolves the transaction via COMMIT FORCE or ROLLBACK FORCE
--   7. Verification: both rows present, or both absent
-- ============================================================================
-- SETUP (once on CENTRAL as ELSAHA_ADMIN):
--   CREATE TABLE TEST_DISTRIBUTED_LOCAL  (ID NUMBER(8) PRIMARY KEY,
--                                          DESCRIPTION VARCHAR2(100),
--                                          CREATED_AT DATE DEFAULT SYSDATE);
-- SETUP (once on SOINS as ELSAHA_ADMIN):
--   CREATE TABLE TEST_DISTRIBUTED_REMOTE (ID NUMBER(8) PRIMARY KEY,
--                                          DESCRIPTION VARCHAR2(100),
--                                          CREATED_AT DATE DEFAULT SYSDATE);
-- SETUP (once on SOINS as SYSTEM):
--   GRANT SELECT, INSERT, UPDATE, DELETE
--       ON ELSAHA_ADMIN.TEST_DISTRIBUTED_REMOTE TO LNK_CENTRAL;
--   CREATE OR REPLACE PUBLIC SYNONYM TEST_DISTRIBUTED_REMOTE
--       FOR ELSAHA_ADMIN.TEST_DISTRIBUTED_REMOTE;
-- If the DB Link was created before the table, refresh its metadata:
--   DROP DATABASE LINK LINK_SOINS;
--   CREATE DATABASE LINK LINK_SOINS CONNECT TO LNK_CENTRAL
--     IDENTIFIED BY "link1" USING 'SOINS_DB';
-- ============================================================================

SET TIMING ON
SET LINESIZE 200

PROMPT ============================================================
PROMPT 0. Baseline
PROMPT ============================================================
SELECT COUNT(*) AS LOCAL_ROWS  FROM TEST_DISTRIBUTED_LOCAL;
SELECT COUNT(*) AS REMOTE_ROWS FROM TEST_DISTRIBUTED_REMOTE@LINK_SOINS;

PROMPT ============================================================
PROMPT 1. Session A opens the distributed transaction (insert on SOINS)
PROMPT ============================================================
INSERT INTO TEST_DISTRIBUTED_REMOTE@LINK_SOINS (ID, DESCRIPTION)
VALUES (1, 'Test distributed rollback');
-- Expected: 1 row inserted. SOINS holds a lock on ID=1.

PROMPT ============================================================
PROMPT 2. ADMIN SHUTS DOWN THE SOINS VM NOW (VirtualBox → Machine → Shut Down)
PROMPT     Wait until SOINS is unreachable.
PROMPT ============================================================
PROMPT Verify from CENTRAL:
PROMPT   SELECT 1 FROM DUAL@LINK_SOINS;   -- expect ORA-12170 or ORA-12541

PROMPT ============================================================
PROMPT 3. Session A inserts locally (works because CENTRAL is up)
PROMPT ============================================================
INSERT INTO TEST_DISTRIBUTED_LOCAL (ID, DESCRIPTION)
VALUES (1, 'Local part of distributed tx');
-- Expected: 1 row inserted.

PROMPT ============================================================
PROMPT 4. Session A attempts COMMIT — must fail with in-doubt error
PROMPT ============================================================
COMMIT;
-- Expected: ORA-02054 (transaction in-doubt)
--        OR ORA-02068 (following severe error from LINK_SOINS)
--        OR ORA-12170 (TNS:Connect timeout)

PROMPT ============================================================
PROMPT 5. Inspect the in-doubt transaction
PROMPT ============================================================
SELECT LOCAL_TRAN_ID, GLOBAL_TRAN_ID, STATE, MIXED, HOST
FROM DBA_2PC_PENDING;
-- Expected: 1 row with STATE = 'prepared' or 'collecting'
-- NOTE THE LOCAL_TRAN_ID (format X.Y.Z) — you need it in Step 7.

PROMPT ============================================================
PROMPT 6. ADMIN RESTARTS SOINS
PROMPT     Wait for Oracle and the listener to come up, then verify:
PROMPT     SELECT 1 FROM DUAL@LINK_SOINS;    -- expect 1
PROMPT ============================================================

PROMPT ============================================================
PROMPT 7. Decide and resolve
PROMPT ============================================================
PROMPT First check the remote side:
PROMPT   SELECT COUNT(*) FROM TEST_DISTRIBUTED_REMOTE@LINK_SOINS WHERE ID = 1;
PROMPT   -- If 1: the remote was prepared → COMMIT FORCE
PROMPT   -- If 0: the remote rolled back  → ROLLBACK FORCE

PROMPT Resolve (replace X.Y.Z with the LOCAL_TRAN_ID):
PROMPT   COMMIT FORCE   'X.Y.Z';    -- commit path
PROMPT   ROLLBACK FORCE 'X.Y.Z';    -- rollback path

PROMPT ============================================================
PROMPT 8. Verify consistency — both rows or neither
PROMPT ============================================================
SELECT
  (SELECT COUNT(*) FROM TEST_DISTRIBUTED_LOCAL         WHERE ID = 1) AS LOCAL_ROWS,
  (SELECT COUNT(*) FROM TEST_DISTRIBUTED_REMOTE@LINK_SOINS WHERE ID = 1) AS REMOTE_ROWS
FROM DUAL;
-- Expected: both 1 (committed) OR both 0 (rolled back). Never one of each.

PROMPT ============================================================
PROMPT 9. Cleanup (after resolution)
PROMPT ============================================================
PROMPT On CENTRAL:
PROMPT   DELETE FROM TEST_DISTRIBUTED_LOCAL WHERE ID = 1;
PROMPT   COMMIT;
PROMPT On SOINS:
PROMPT   DELETE FROM TEST_DISTRIBUTED_REMOTE WHERE ID = 1;
PROMPT   COMMIT;