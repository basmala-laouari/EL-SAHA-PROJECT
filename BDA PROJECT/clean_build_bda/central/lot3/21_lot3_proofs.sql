-- ============================================================================
-- 21_lot3_proofs.sql  (SITE_CENTRAL, ELSAHA_ADMIN)
-- Lot 3 — Formal proofs of fragmentation
--   Proof 1 — Completeness   (fragments sum = global count)
--   Proof 2 — Disjunction    (INTERSECT between fragments = 0 rows)
--   Proof 3 — Reconstruction (view total = fragment sum)
--   Proof 4 — Allocation     (fragment-site matrix)
--   Proof 5 — Derived predicate (archive rows reference old parents only)
-- Prerequisites: 23_, 24_, 25_ already run
-- ============================================================================

SET SERVEROUTPUT ON
SET LINESIZE 200
SET PAGESIZE 100

PROMPT ============================================================
PROMPT PROOF 1 — COMPLETENESS
PROMPT ============================================================

PROMPT 1a. DEMANDE_ANALYSE: LABO (recent) + CENTRAL (archive) must sum to 60
SELECT 'LABO'    AS SITE, COUNT(*) AS NB FROM DEMANDE_ANALYSE@LINK_LABO
UNION ALL
SELECT 'CENTRAL', COUNT(*) FROM DEMANDE_ANALYSE;

PROMPT 1b. FACTURE: CENTRAL (recent) + SOINS (archive) must sum to 80
SELECT 'CENTRAL' AS SITE, COUNT(*) AS NB FROM FACTURE
UNION ALL
SELECT 'SOINS', COUNT(*) FROM FACTURE@LINK_SOINS;

PROMPT 1c. PAIEMENT: CENTRAL (recent) + SOINS (archive) must sum to 62
SELECT 'CENTRAL' AS SITE, COUNT(*) AS NB FROM PAIEMENT
UNION ALL
SELECT 'SOINS', COUNT(*) FROM PAIEMENT@LINK_SOINS;

PROMPT ============================================================
PROMPT PROOF 2 — DISJUNCTION (fragments do not overlap)
PROMPT ============================================================

PROMPT 2a. DEMANDE_ANALYSE: INTERSECT must be 0 rows
SELECT d1.ID_DEMANDE FROM DEMANDE_ANALYSE d1
INTERSECT
SELECT d2.ID_DEMANDE FROM DEMANDE_ANALYSE@LINK_LABO d2;

PROMPT 2b. FACTURE: INTERSECT must be 0 rows
SELECT f1.ID_FACTURE FROM FACTURE f1
INTERSECT
SELECT f2.ID_FACTURE FROM FACTURE@LINK_SOINS f2;

PROMPT 2c. PAIEMENT: INTERSECT must be 0 rows
SELECT p1.ID_PAIEMENT FROM PAIEMENT p1
INTERSECT
SELECT p2.ID_PAIEMENT FROM PAIEMENT@LINK_SOINS p2;

PROMPT ============================================================
PROMPT PROOF 3 — RECONSTRUCTION (view total = fragment sum)
PROMPT ============================================================

PROMPT 3a. V_DEMANDE_ANALYSE_GLOBAL (expect 60)
SELECT 'V_DEMANDE_ANALYSE_GLOBAL' AS V, COUNT(*) AS NB FROM V_DEMANDE_ANALYSE_GLOBAL;

PROMPT 3b. V_FACTURE_GLOBAL (expect 80)
SELECT 'V_FACTURE_GLOBAL' AS V, COUNT(*) AS NB FROM V_FACTURE_GLOBAL;

PROMPT 3c. V_PAIEMENT_GLOBAL (expect 62)
SELECT 'V_PAIEMENT_GLOBAL' AS V, COUNT(*) AS NB FROM V_PAIEMENT_GLOBAL;

PROMPT ============================================================
PROMPT PROOF 4 — ALLOCATION MATRIX
PROMPT ============================================================

PROMPT 4a. PATIENT — must be on CENTRAL only (ORA-00942 = absent = disjunction)
PROMPT    Run each query below; error on SOINS/LABO is the proof.

PROMPT 4b. CONSULTATION — must be on SOINS only

PROMPT 4c. DEMANDE_ANALYSE — archive CENTRAL, recent LABO
SELECT 'CENTRAL (archive)' AS FRAGMENT, COUNT(*) AS NB FROM DEMANDE_ANALYSE
UNION ALL
SELECT 'LABO (recent)',    COUNT(*) FROM DEMANDE_ANALYSE@LINK_LABO;

PROMPT 4d. FACTURE — recent CENTRAL, archive SOINS
SELECT 'CENTRAL (recent)'  AS FRAGMENT, COUNT(*) AS NB FROM FACTURE
UNION ALL
SELECT 'SOINS (archive)',  COUNT(*) FROM FACTURE@LINK_SOINS;

PROMPT 4e. PAIEMENT — recent CENTRAL, archive SOINS
SELECT 'CENTRAL (recent)'  AS FRAGMENT, COUNT(*) AS NB FROM PAIEMENT
UNION ALL
SELECT 'SOINS (archive)',  COUNT(*) FROM PAIEMENT@LINK_SOINS;

PROMPT ============================================================
PROMPT PROOF 5 — DERIVED PREDICATE (parent, not child)
PROMPT ============================================================

PROMPT 5a. Every CENTRAL (archive) DEMANDE_ANALYSE references a consultation
PROMPT    BEFORE 2026-10-01. Expected: 36 = same as CENTRAL count.
SELECT 'CENTRAL archive' AS FRAGMENT, COUNT(*) AS NB
FROM DEMANDE_ANALYSE da
WHERE NOT EXISTS (
    SELECT 1 FROM CONSULTATION@LINK_SOINS c
    WHERE c.ID_CONSULTATION = da.ID_CONSULTATION
      AND c.DATE_CONSULTATION >= DATE '2026-10-01'
);

PROMPT 5b. Every LABO (recent) DEMANDE_ANALYSE references a consultation
PROMPT    AFTER 2026-10-01. Expected: 24 = same as LABO count.
SELECT 'LABO recent' AS FRAGMENT, COUNT(*) AS NB
FROM DEMANDE_ANALYSE@LINK_LABO da
WHERE NOT EXISTS (
    SELECT 1 FROM CONSULTATION@LINK_SOINS c
    WHERE c.ID_CONSULTATION = da.ID_CONSULTATION
      AND c.DATE_CONSULTATION < DATE '2026-10-01'
);

PROMPT ============================================================
PROMPT END OF PROOFS
PROMPT Results to record:
PROMPT   Proof 1 — LABO+CENTRAL = 60 / 80 / 62
PROMPT   Proof 2 — all INTERSECT return 0 rows
PROMPT   Proof 3 — views = 60 / 80 / 62
PROMPT   Proof 4 — fragment-site matrix matches expected
PROMPT   Proof 5 — archive 36, recent 24 (sum = 60)
PROMPT ============================================================