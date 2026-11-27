-- ============================================================================
-- 25_fragment_views.sql  (SITE_CENTRAL, ELSAHA_ADMIN)
-- Lot 3 — Reconstruction views for the 3 derived horizontal fragmentations
-- Run BEFORE 23_ and 24_ (the split scripts reference these views)
-- Idempotent: drops views before creating
-- ============================================================================

SET SERVEROUTPUT ON

-- ============================================================================
-- 0. CLEANUP
-- ============================================================================
BEGIN EXECUTE IMMEDIATE 'DROP VIEW V_FACTURE_GLOBAL';          EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP VIEW V_PAIEMENT_GLOBAL';         EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP VIEW V_DEMANDE_ANALYSE_GLOBAL';  EXCEPTION WHEN OTHERS THEN NULL; END;
/

-- ============================================================================
-- 1. DEMANDE_ANALYSE: CENTRAL (archive) UNION ALL LABO (recent)
-- ============================================================================
CREATE OR REPLACE VIEW V_DEMANDE_ANALYSE_GLOBAL AS
SELECT * FROM DEMANDE_ANALYSE
UNION ALL
SELECT * FROM DEMANDE_ANALYSE@LINK_LABO;

-- ============================================================================
-- 2. FACTURE: CENTRAL (recent) UNION ALL SOINS (archive)
-- ============================================================================
CREATE OR REPLACE VIEW V_FACTURE_GLOBAL AS
SELECT * FROM FACTURE
UNION ALL
SELECT * FROM FACTURE@LINK_SOINS;

-- ============================================================================
-- 3. PAIEMENT: CENTRAL (recent) UNION ALL SOINS (archive)
-- ============================================================================
CREATE OR REPLACE VIEW V_PAIEMENT_GLOBAL AS
SELECT * FROM PAIEMENT
UNION ALL
SELECT * FROM PAIEMENT@LINK_SOINS;

PROMPT ============================================================
PROMPT Reconstruction views created:
PROMPT   V_DEMANDE_ANALYSE_GLOBAL
PROMPT   V_FACTURE_GLOBAL
PROMPT   V_PAIEMENT_GLOBAL
PROMPT ============================================================

PROMPT --- Current totals (after 23_ and 24_ run: 60, 80, 62) ---
SELECT 'V_DEMANDE_ANALYSE_GLOBAL' AS V, COUNT(*) AS NB FROM V_DEMANDE_ANALYSE_GLOBAL
UNION ALL
SELECT 'V_FACTURE_GLOBAL',          COUNT(*) FROM V_FACTURE_GLOBAL
UNION ALL
SELECT 'V_PAIEMENT_GLOBAL',         COUNT(*) FROM V_PAIEMENT_GLOBAL;