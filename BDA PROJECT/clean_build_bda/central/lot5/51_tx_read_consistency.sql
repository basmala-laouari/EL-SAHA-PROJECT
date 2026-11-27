-- ============================================================================
-- 51_tx_read_consistency.sql
-- Lot 5 — Scenario 2 (executed replacement): distributed read consistency
-- Two sessions on CENTRAL: both as ELSAHA_ADMIN
-- Demonstrates: read-committed isolation + atomicity across LINK_SOINS
-- ============================================================================
-- Prerequisites:
--   LINK_SOINS exists on CENTRAL
--   V_GLOBAL_FULL_CONSULTATION exists (created in 32_global_views.sql)
-- ============================================================================
-- The global view V_GLOBAL_FULL_CONSULTATION joins PATIENT (CENTRAL) with
-- CONSULTATION@LINK_SOINS (SOINS). When session A inserts a new consultation
-- on SOINS, session B reading the same view must NOT see it until A commits.
-- This proves that read-committed isolation and atomicity hold across the
-- DB Link.
-- ============================================================================

SET TIMING ON
SET LINESIZE 200

-- ============================================================================
-- WINDOW A — connect as ELSAHA_ADMIN@CENTRAL (writer)
-- ============================================================================
PROMPT ============================================================
PROMPT WINDOW A (ELSAHA_ADMIN — writer)
PROMPT ============================================================

PROMPT --- A1. Baseline view count ---
SELECT COUNT(*) AS NB_GLOBAL_CONSULT FROM V_GLOBAL_FULL_CONSULTATION;
-- Expected: 70

PROMPT --- A2. Insert a new consultation on SOINS via LINK_SOINS ---
INSERT INTO CONSULTATION@LINK_SOINS
  (ID_CONSULTATION, ID_RDV, ID_PATIENT, ID_MEDECIN,
   DATE_CONSULTATION, HEURE_CONSULTATION, MOTIF,
   DUREE_MINUTES, TYPE_CONSULTATION, MONTANT_HONORAIRE)
VALUES
  (20002, NULL, 1, 1, SYSDATE, '14:00',
   'Distributed read consistency test',
   30, 'NORMALE', 3500);
-- Expected: 1 row inserted (on SOINS, uncommitted, lock held remotely)

PROMPT --- A3. LEAVE THIS WINDOW OPEN (do not commit yet).
PROMPT         Move to WINDOW B to read the view.

PROMPT --- A4. After Window B reads 70 (Step B1), come back and run: ---
PROMPT         COMMIT;

-- ============================================================================
-- WINDOW B — connect as ELSAHA_ADMIN@CENTRAL (reader)
-- ============================================================================
PROMPT ============================================================
PROMPT WINDOW B (ELSAHA_ADMIN — reader)
PROMPT ============================================================

PROMPT --- B1. Read the global view while A's insert is uncommitted ---
SELECT COUNT(*) AS NB_GLOBAL_CONSULT FROM V_GLOBAL_FULL_CONSULTATION;
-- Expected: 70 (isolation proof — B does not see A's uncommitted insert)

PROMPT --- B2. After A commits (Step A4), re-read the view ---
SELECT COUNT(*) AS NB_GLOBAL_CONSULT FROM V_GLOBAL_FULL_CONSULTATION;
-- Expected: 71 (atomicity proof — the commit propagates to the view)

PROMPT --- B3. Confirm the specific row is now visible via the link ---
SELECT ID_CONSULTATION, DATE_CONSULTATION, MOTIF
FROM CONSULTATION@LINK_SOINS
WHERE ID_CONSULTATION = 20002;
-- Expected: 1 row (MOTIF='Distributed read consistency test')

-- ============================================================================
-- CLEANUP (run on CENTRAL as ELSAHA_ADMIN)
-- ============================================================================
PROMPT ============================================================
PROMPT CLEANUP
PROMPT ============================================================
PROMPT DELETE FROM CONSULTATION@LINK_SOINS WHERE ID_CONSULTATION = 20002;
PROMPT COMMIT;
PROMPT SELECT COUNT(*) AS NB_AFTER_CLEANUP FROM V_GLOBAL_FULL_CONSULTATION;
-- Expected: 70