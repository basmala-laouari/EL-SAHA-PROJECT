-- ============================================================================
-- 33_distributed_queries.sql  (SITE_CENTRAL, ELSAHA_ADMIN)
-- Lot 4 — 5 distributed queries with optimization hints
-- Each query addresses a different access pattern and includes a
-- justification comment for the report (Lot 7 ammunition).
-- ============================================================================

SET SERVEROUTPUT ON
SET TIMING ON
SET LINESIZE 200
SET PAGESIZE 100

PROMPT ============================================================
PROMPT Q1 — Distributed join with DRIVING_SITE hint
PROMPT "Oran patients with their consultations"
PROMPT Justification: the DRIVING_SITE hint pushes the join to SOINS,
PROMPT so only Oran patients' consultation rows cross the link.
PROMPT ============================================================
SELECT /*+ DRIVING_SITE(c) */
       p.NOM, p.PRENOM, c.DATE_CONSULTATION, c.DIAGNOSTIC
FROM PATIENT p
JOIN CONSULT_DIST c ON c.ID_PATIENT = p.ID_PATIENT
WHERE p.VILLE = 'Oran';

PROMPT ============================================================
PROMPT Q2 — Aggregation pushdown (SUM executed on SOINS)
PROMPT "Total spending per patient"
PROMPT Justification: SUM + GROUP BY are computed in the remote subquery,
PROMPT so only ~50 aggregated rows cross the link, not 70 raw rows.
PROMPT ============================================================
SELECT p.NOM, p.PRENOM, c.TOTAL_SPENT
FROM PATIENT p
JOIN (
    SELECT ID_PATIENT, SUM(MONTANT_HONORAIRE) AS TOTAL_SPENT
    FROM CONSULT_DIST
    GROUP BY ID_PATIENT
) c ON c.ID_PATIENT = p.ID_PATIENT
ORDER BY c.TOTAL_SPENT DESC;

PROMPT ============================================================
PROMPT Q3 — Top-5 aggregation across two remote sites
PROMPT "Top 5 most prescribed medicaments"
PROMPT Justification: both tables live on SOINS/LABO — Oracle 10g
PROMPT requires ROWNUM wrapper for FETCH FIRST N; both fully qualified
PROMPT with @LINK_LABO / @LINK_SOINS to avoid synonym overhead.
PROMPT ============================================================
SELECT * FROM (
    SELECT m.NOM_MEDICAMENT, COUNT(*) AS NB_PRESCRIPTIONS
    FROM MEDICAMENT@LINK_LABO m
    JOIN PRESCRIPTION@LINK_SOINS p ON p.ID_MEDICAMENT = m.ID_MEDICAMENT
    GROUP BY m.NOM_MEDICAMENT
    ORDER BY NB_PRESCRIPTIONS DESC
) WHERE ROWNUM <= 5;

PROMPT ============================================================
PROMPT Q4 — 3-site aggregation
PROMPT "Analyses per patient"
PROMPT Justification: the join crosses SOINS (CONSULTATION) and LABO
PROMPT (DEMANDE_ANALYSE), aggregated in the subquery. Only 50
PROMPT aggregated patient rows return to CENTRAL.
PROMPT ============================================================
SELECT p.NOM, p.PRENOM, NVL(a.NB_ANALYSES, 0) AS NB_ANALYSES
FROM PATIENT p
LEFT JOIN (
    SELECT c.ID_PATIENT, COUNT(da.ID_DEMANDE) AS NB_ANALYSES
    FROM DEMANDE_ANALYSE@LINK_LABO da
    JOIN CONSULTATION@LINK_SOINS c ON c.ID_CONSULTATION = da.ID_CONSULTATION
    GROUP BY c.ID_PATIENT
) a ON a.ID_PATIENT = p.ID_PATIENT;

PROMPT ============================================================
PROMPT Q5 — Remote aggregation + local dimension join
PROMPT "Average consultation cost per service"
PROMPT Justification: AVG is computed on SOINS, so only 15 rows
PROMPT (one per doctor) return to CENTRAL instead of 70 raw consultations.
PROMPT ============================================================
SELECT s.NOM_SERVICE, c.AVG_COST
FROM SERVICE s
JOIN MEDECIN m ON m.ID_SERVICE = s.ID_SERVICE
JOIN (
    SELECT ID_MEDECIN, AVG(MONTANT_HONORAIRE) AS AVG_COST
    FROM CONSULT_DIST
    GROUP BY ID_MEDECIN
) c ON c.ID_MEDECIN = m.ID_MEDECIN
ORDER BY c.AVG_COST DESC;

PROMPT ============================================================
PROMPT BONUS Q6 — Global view + filter (proof that global queries work)
PROMPT "Top 10 patients by total consultation count (uses V_GLOBAL_FULL_CONSULTATION)"
PROMPT ============================================================
SELECT * FROM (
    SELECT PATIENT_NOM, PATIENT_PRENOM, COUNT(*) AS NB_CONSULTATIONS
    FROM V_GLOBAL_FULL_CONSULTATION
    GROUP BY PATIENT_NOM, PATIENT_PRENOM
    ORDER BY NB_CONSULTATIONS DESC
) WHERE ROWNUM <= 10;

PROMPT ============================================================
PROMPT 33_distributed_queries.sql — COMPLETE
PROMPT ============================================================