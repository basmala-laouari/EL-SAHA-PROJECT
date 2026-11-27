-- ============================================================================
-- 50_tx_slot.sql
-- Lot 5 — Scenario 1: Concurrent slot reservation
-- Two sessions on SOINS: TEST_USER_A and TEST_USER_B
-- Demonstrates: row lock + unique constraint preventing double booking
-- ============================================================================
-- Prerequisites (run once on SOINS as SYSTEM):
--   CREATE USER TEST_USER_A IDENTIFIED BY "TestA2026!";
--   CREATE USER TEST_USER_B IDENTIFIED BY "TestB2026!";
--   GRANT CREATE SESSION TO TEST_USER_A;
--   GRANT CREATE SESSION TO TEST_USER_B;
--   GRANT SELECT, INSERT, UPDATE ON ELSAHA_ADMIN.RENDEZ_VOUS TO TEST_USER_A;
--   GRANT SELECT, INSERT, UPDATE ON ELSAHA_ADMIN.RENDEZ_VOUS TO TEST_USER_B;
-- ============================================================================
-- Notes on data hygiene:
--   The slot (ID_MEDECIN=1, DATE_RDV=2026-11-25, HEURE_RDV=11:00) MUST
--   be empty before starting. If a previous test left a row, delete it:
--     DELETE FROM RENDEZ_VOUS
--     WHERE ID_MEDECIN=1 AND DATE_RDV=DATE '2026-11-25' AND HEURE_RDV='11:00';
--     COMMIT;
-- ============================================================================

SET TIMING ON
SET LINESIZE 200

-- ============================================================================
-- WINDOW A — connect as TEST_USER_A@SOINS
-- ============================================================================
PROMPT ============================================================
PROMPT WINDOW A (TEST_USER_A)
PROMPT ============================================================

PROMPT --- A1. Check the slot is free ---
SELECT ID_RDV, ID_PATIENT, DATE_RDV, HEURE_RDV
FROM ELSAHA_ADMIN.RENDEZ_VOUS
WHERE ID_MEDECIN = 1
  AND DATE_RDV  = DATE '2026-11-25'
  AND HEURE_RDV = '11:00';
-- Expected: 0 rows (slot is free)

PROMPT --- A2. Insert a booking (do NOT commit yet) ---
INSERT INTO ELSAHA_ADMIN.RENDEZ_VOUS
  (ID_RDV, ID_PATIENT, ID_MEDECIN, DATE_RDV, HEURE_RDV,
   MOTIF, STATUT, DATE_CREATION)
VALUES
  (90005, 1, 1, DATE '2026-11-25', '11:00',
   'Test slot A', 'PLANIFIE', SYSDATE);
-- Expected: 1 row inserted. A holds an uncommitted row lock.

PROMPT --- A3. LEAVE THIS WINDOW OPEN. Do NOT commit.
PROMPT         Move to WINDOW B to run the concurrent insert.

PROMPT --- A4. After Window B hangs, come back here and run: ---
PROMPT         COMMIT;

-- ============================================================================
-- WINDOW B — connect as TEST_USER_B@SOINS
-- ============================================================================
PROMPT ============================================================
PROMPT WINDOW B (TEST_USER_B)
PROMPT ============================================================

PROMPT --- B1. Check the slot (A's insert is uncommitted, so B sees 0) ---
SELECT ID_RDV, ID_PATIENT, DATE_RDV, HEURE_RDV
FROM ELSAHA_ADMIN.RENDEZ_VOUS
WHERE ID_MEDECIN = 1
  AND DATE_RDV  = DATE '2026-11-25'
  AND HEURE_RDV = '11:00';
-- Expected: 0 rows (isolation — B does not see A's uncommitted row)

PROMPT --- B2. Try to insert the same slot ---
INSERT INTO ELSAHA_ADMIN.RENDEZ_VOUS
  (ID_RDV, ID_PATIENT, ID_MEDECIN, DATE_RDV, HEURE_RDV,
   MOTIF, STATUT, DATE_CREATION)
VALUES
  (90006, 2, 1, DATE '2026-11-25', '11:00',
   'Test slot B', 'PLANIFIE', SYSDATE);
-- Expected: HANGS (spinner) — B is waiting for A's row lock on
-- (ID_MEDECIN, DATE_RDV, HEURE_RDV) enforced by UQ_RDV_MEDECIN_CRENEAU.

PROMPT --- B3. After A commits (Step A4), B's statement returns: ---
PROMPT         ORA-00001: unique constraint
PROMPT         (ELSAHA_ADMIN.UQ_RDV_MEDECIN_CRENEAU) violated

-- ============================================================================
-- CLEANUP (run on SOINS as ELSAHA_ADMIN)
-- ============================================================================
PROMPT ============================================================
PROMPT CLEANUP
PROMPT ============================================================
PROMPT DELETE FROM RENDEZ_VOUS WHERE ID_RDV IN (90005, 90006);
PROMPT COMMIT;