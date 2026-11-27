-- ============================================================================
-- 23_fragment_demande_analyse.sql  (SITE_CENTRAL, ELSAHA_ADMIN)
-- Lot 3 — Derived horizontal fragmentation of DEMANDE_ANALYSE
-- Predicate: parent CONSULTATION.DATE_CONSULTATION
--   Recent  (>= 2026-10-01) → LABO
--   Archive (<  2026-10-01) → CENTRAL
-- Prerequisites: 25_fragment_views.sql must be run first
-- Idempotent: cleans CENTRAL fragment before re-inserting
-- ============================================================================

SET SERVEROUTPUT ON

PROMPT ============================================================
PROMPT 0. Baseline
PROMPT ============================================================
SELECT 'LABO'    AS SITE, COUNT(*) AS NB FROM DEMANDE_ANALYSE@LINK_LABO
UNION ALL
SELECT 'CENTRAL', COUNT(*) FROM DEMANDE_ANALYSE
UNION ALL
SELECT 'GLOBAL (view)', COUNT(*) FROM V_DEMANDE_ANALYSE_GLOBAL;

PROMPT ============================================================
PROMPT 1. Clean CENTRAL fragment (idempotent)
PROMPT ============================================================
DELETE FROM DEMANDE_ANALYSE;
COMMIT;

PROMPT ============================================================
PROMPT 2. Move ARCHIVE rows from LABO to CENTRAL
PROMPT    Archive = parent consultation before 2026-10-01
PROMPT ============================================================
INSERT INTO DEMANDE_ANALYSE
SELECT * FROM DEMANDE_ANALYSE@LINK_LABO
WHERE ID_CONSULTATION IN (
    SELECT ID_CONSULTATION FROM CONSULTATION@LINK_SOINS
    WHERE DATE_CONSULTATION < DATE '2026-10-01'
);
COMMIT;

PROMPT --- CENTRAL archive fragment count (expected ~36) ---
SELECT COUNT(*) AS NB_CENTRAL_ARCHIVE FROM DEMANDE_ANALYSE;

PROMPT ============================================================
PROMPT 3. Delete ARCHIVE rows from LABO (keeps only RECENT)
PROMPT ============================================================
DELETE FROM DEMANDE_ANALYSE@LINK_LABO
WHERE ID_CONSULTATION IN (
    SELECT ID_CONSULTATION FROM CONSULTATION@LINK_SOINS
    WHERE DATE_CONSULTATION < DATE '2026-10-01'
);
COMMIT;

PROMPT ============================================================
PROMPT 4. Final verification
PROMPT ============================================================
SELECT 'LABO (recent)'    AS FRAGMENT, COUNT(*) AS NB FROM DEMANDE_ANALYSE@LINK_LABO
UNION ALL
SELECT 'CENTRAL (archive)', COUNT(*) FROM DEMANDE_ANALYSE
UNION ALL
SELECT 'GLOBAL (view)',     COUNT(*) FROM V_DEMANDE_ANALYSE_GLOBAL;

PROMPT ============================================================
PROMPT Expected (from 2026-11-15 run):
PROMPT   LABO(recent)    = 24
PROMPT   CENTRAL(archive)= 36
PROMPT   GLOBAL(view)    = 60
PROMPT ============================================================