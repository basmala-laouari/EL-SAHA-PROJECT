-- ============================================================================
-- 24_fragment_facture.sql  (SITE_CENTRAL, ELSAHA_ADMIN)
-- Lot 3 — Derived horizontal fragmentation of FACTURE and PAIEMENT
-- Predicate: parent CONSULTATION.DATE_CONSULTATION / HOSPITALISATION.DATE_ENTREE
--   Recent  (>= 2026-09-15) → CENTRAL
--   Archive (<  2026-09-15) → SOINS
-- PAIEMENT follows FACTURE via 3-level derived chain.
-- Prerequisites: 25_fragment_views.sql must be run first
-- ============================================================================

SET SERVEROUTPUT ON

PROMPT ============================================================
PROMPT 0. Baseline
PROMPT ============================================================
SELECT 'CENTRAL FACTURE' AS T, COUNT(*) AS NB FROM FACTURE
UNION ALL
SELECT 'SOINS FACTURE', COUNT(*) FROM FACTURE@LINK_SOINS
UNION ALL
SELECT 'CENTRAL PAIEMENT', COUNT(*) FROM PAIEMENT
UNION ALL
SELECT 'SOINS PAIEMENT', COUNT(*) FROM PAIEMENT@LINK_SOINS;

PROMPT ============================================================
PROMPT 1. Clean SOINS fragments (idempotent)
PROMPT ============================================================
DELETE FROM PAIEMENT@LINK_SOINS;
DELETE FROM FACTURE@LINK_SOINS;
COMMIT;

PROMPT ============================================================
PROMPT 2. Insert ARCHIVE FACTURE into SOINS
PROMPT    Archive = parent consultation or hospitalization before 2026-09-15
PROMPT ============================================================
INSERT INTO FACTURE@LINK_SOINS
SELECT * FROM FACTURE
WHERE (ID_CONSULTATION IS NOT NULL AND ID_CONSULTATION IN (
        SELECT ID_CONSULTATION FROM CONSULTATION@LINK_SOINS
        WHERE DATE_CONSULTATION < DATE '2026-09-15'))
   OR (ID_HOSPITALISATION IS NOT NULL AND ID_HOSPITALISATION IN (
        SELECT ID_HOSPITALISATION FROM HOSPITALISATION@LINK_SOINS
        WHERE DATE_ENTREE < DATE '2026-09-15'));
COMMIT;

PROMPT --- SOINS FACTURE archive count (expected ~40) ---
SELECT COUNT(*) AS NB_SOINS_FACTURE_ARCHIVE FROM FACTURE@LINK_SOINS;

PROMPT ============================================================
PROMPT 3. Delete ARCHIVE FACTURE from CENTRAL (keeps only RECENT)
PROMPT ============================================================
DELETE FROM FACTURE
WHERE (ID_CONSULTATION IS NOT NULL AND ID_CONSULTATION IN (
        SELECT ID_CONSULTATION FROM CONSULTATION@LINK_SOINS
        WHERE DATE_CONSULTATION < DATE '2026-09-15'))
   OR (ID_HOSPITALISATION IS NOT NULL AND ID_HOSPITALISATION IN (
        SELECT ID_HOSPITALISATION FROM HOSPITALISATION@LINK_SOINS
        WHERE DATE_ENTREE < DATE '2026-09-15'));
COMMIT;

PROMPT ============================================================
PROMPT 4. Insert ARCHIVE PAIEMENT into SOINS
PROMPT    PAIEMENT follows FACTURE (3-level derived chain)
PROMPT ============================================================
INSERT INTO PAIEMENT@LINK_SOINS
SELECT p.* FROM PAIEMENT p
WHERE p.ID_FACTURE IN (SELECT ID_FACTURE FROM FACTURE@LINK_SOINS);
COMMIT;

PROMPT --- SOINS PAIEMENT archive count (expected ~32) ---
SELECT COUNT(*) AS NB_SOINS_PAIEMENT_ARCHIVE FROM PAIEMENT@LINK_SOINS;

PROMPT ============================================================
PROMPT 5. Delete ARCHIVE PAIEMENT from CENTRAL
PROMPT ============================================================
DELETE FROM PAIEMENT
WHERE ID_FACTURE IN (SELECT ID_FACTURE FROM FACTURE@LINK_SOINS);
COMMIT;

PROMPT ============================================================
PROMPT 6. Final verification (per fragment + global view)
PROMPT ============================================================
SELECT 'CENTRAL FACTURE (recent)' AS T, COUNT(*) AS NB FROM FACTURE
UNION ALL
SELECT 'SOINS FACTURE (archive)', COUNT(*) FROM FACTURE@LINK_SOINS
UNION ALL
SELECT 'V_FACTURE_GLOBAL',        COUNT(*) FROM V_FACTURE_GLOBAL
UNION ALL
SELECT 'CENTRAL PAIEMENT (recent)', COUNT(*) FROM PAIEMENT
UNION ALL
SELECT 'SOINS PAIEMENT (archive)', COUNT(*) FROM PAIEMENT@LINK_SOINS
UNION ALL
SELECT 'V_PAIEMENT_GLOBAL',        COUNT(*) FROM V_PAIEMENT_GLOBAL;

PROMPT ============================================================
PROMPT Expected (from 2026-11-15 run):
PROMPT   CENTRAL FACTURE   = 40
PROMPT   SOINS FACTURE     = 40
PROMPT   V_FACTURE_GLOBAL  = 80
PROMPT   CENTRAL PAIEMENT  = 30
PROMPT   SOINS PAIEMENT    = 32
PROMPT   V_PAIEMENT_GLOBAL = 62
PROMPT ============================================================