-- ============================================================================
-- 72_perf_cross_site.sql
-- Lot 7 — Cross-site baseline (data-locality benchmarks)
-- ============================================================================
-- PART A: run on SOINS as ELSAHA_ADMIN
-- PART B: run on LABO  as ELSAHA_ADMIN
-- ============================================================================

SET SERVEROUTPUT ON
SET TIMING ON
SET LINESIZE 200

-- ============================================================================
-- PART A — RUN ON SITE_SOINS AS ELSAHA_ADMIN
-- ============================================================================

PROMPT ============================================================
PROMPT PART A — SOINS local queries (data lives on this site)
PROMPT ============================================================

PROMPT --- Q2 on SOINS: COUNT consultations (fully local) ---
SELECT COUNT(*) AS NB_CONSULTATIONS FROM CONSULTATION;
SELECT COUNT(*) AS NB_CONSULTATIONS FROM CONSULTATION;
SELECT COUNT(*) AS NB_CONSULTATIONS FROM CONSULTATION;

PROMPT --- Q3 on SOINS: count prescriptions per consultation ---
SELECT ID_CONSULTATION, COUNT(*) AS NB_PRESCRIPTIONS
FROM CONSULTATION c
JOIN ORDONNANCE   o ON o.ID_CONSULTATION = c.ID_CONSULTATION
JOIN PRESCRIPTION p ON p.ID_ORDONNANCE  = o.ID_ORDONNANCE
GROUP BY ID_CONSULTATION
ORDER BY NB_PRESCRIPTIONS DESC;
SELECT ID_CONSULTATION, COUNT(*) AS NB_PRESCRIPTIONS
FROM CONSULTATION c
JOIN ORDONNANCE   o ON o.ID_CONSULTATION = c.ID_CONSULTATION
JOIN PRESCRIPTION p ON p.ID_ORDONNANCE  = o.ID_ORDONNANCE
GROUP BY ID_CONSULTATION
ORDER BY NB_PRESCRIPTIONS DESC;

PROMPT --- Q4 on SOINS: count hospitalizations per service ---
SELECT ID_CHAMBRE, COUNT(*) AS NB_HOSPIT
FROM HOSPITALISATION
GROUP BY ID_CHAMBRE
ORDER BY NB_HOSPIT DESC;
SELECT ID_CHAMBRE, COUNT(*) AS NB_HOSPIT
FROM HOSPITALISATION
GROUP BY ID_CHAMBRE
ORDER BY NB_HOSPIT DESC;

-- ============================================================================
-- PART B — RUN ON SITE_LABO AS ELSAHA_ADMIN
-- ============================================================================

PROMPT ============================================================
PROMPT PART B — LABO local queries (data lives on this site)
PROMPT ============================================================

PROMPT --- Q4 on LABO: medicament aggregation by stock ---
SELECT ID_MEDICAMENT, NOM_MEDICAMENT, STOCK
FROM MEDICAMENT
ORDER BY STOCK DESC;
SELECT ID_MEDICAMENT, NOM_MEDICAMENT, STOCK
FROM MEDICAMENT
ORDER BY STOCK DESC;

PROMPT --- Q5 on LABO: analysis count per category ---
SELECT CATEGORIE, COUNT(*) AS NB_ANALYSES
FROM ANALYSE
GROUP BY CATEGORIE
ORDER BY NB_ANALYSES DESC;
SELECT CATEGORIE, COUNT(*) AS NB_ANALYSES
FROM ANALYSE
GROUP BY CATEGORIE
ORDER BY NB_ANALYSES DESC;

PROMPT ============================================================
PROMPT 72_perf_cross_site.sql — COMPLETE
PROMPT ============================================================