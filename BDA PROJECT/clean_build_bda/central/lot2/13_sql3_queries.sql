-- ============================================================================
-- 13_sql3_queries.sql  (SITE_CENTRAL, ELSAHA_ADMIN)
-- Lot 2 — 10 SQL3 queries demonstrating object-relational features
-- Prerequisites: 10_types.sql, 11_objtables.sql, 14_migration.sql
-- ============================================================================

SET SERVEROUTPUT ON

PROMPT ============================================================
PROMPT Q1 — Object attribute + method in WHERE / ORDER BY
PROMPT "Patients over 60 with their blood group"
PROMPT ============================================================
SELECT p.NOM, p.PRENOM,
       TREAT(VALUE(p) AS PATIENT_T).age() AS AGE,
       p.GROUPE_SANGUIN
FROM PATIENT_OBJ p
WHERE TREAT(VALUE(p) AS PATIENT_T).age() > 60
ORDER BY AGE DESC;

PROMPT ============================================================
PROMPT Q2 — Method call in SELECT list
PROMPT "describe() output for patients 1 to 5"
PROMPT ============================================================
SELECT TREAT(VALUE(p) AS PATIENT_T).describe() AS IDENTITE
FROM PATIENT_OBJ p
WHERE p.ID_PERSONNE <= 5;

PROMPT ============================================================
PROMPT Q3 — Nested attribute access (p.ADRESSE.VILLE)
PROMPT "Patients from Oran"
PROMPT ============================================================
SELECT p.NOM, p.PRENOM, p.ADRESSE.VILLE AS VILLE
FROM PATIENT_OBJ p
WHERE p.ADRESSE.VILLE = 'Oran';

PROMPT ============================================================
PROMPT Q4 — Collection method in WHERE clause
PROMPT "Ordonnances whose total_cost() exceeds 5000 DA"
PROMPT ============================================================
SELECT o.ID_ORDONNANCE, o.total_cost() AS TOTAL
FROM ORDONNANCE_OBJ o
WHERE o.total_cost() > 5000
ORDER BY TOTAL DESC;

PROMPT ============================================================
PROMPT Q5 — TABLE() operator to unnest a nested collection
PROMPT "All prescription lines of ordonnance 1"
PROMPT ============================================================
SELECT l.NOM_MEDICAMENT, l.POSOLOGIE, l.QUANTITE, l.PRIX_UNITAIRE
FROM ORDONNANCE_OBJ o, TABLE(o.LIGNES) l
WHERE o.ID_ORDONNANCE = 1;

PROMPT ============================================================
PROMPT Q6 — Aggregation over a nested collection
PROMPT "Total quantity per medicament across all ordonnances"
PROMPT ============================================================
SELECT l.NOM_MEDICAMENT, SUM(l.QUANTITE) AS QTE_TOTALE
FROM ORDONNANCE_OBJ o, TABLE(o.LIGNES) l
GROUP BY l.NOM_MEDICAMENT
ORDER BY QTE_TOTALE DESC;

PROMPT ============================================================
PROMPT Q7 — TREAT() to access a subtype-specific attribute
PROMPT "All doctors with their specialty"
PROMPT ============================================================
SELECT p.NOM, p.PRENOM,
       TREAT(VALUE(p) AS MEDECIN_T).SPECIALITE AS SPECIALITE
FROM MEDECIN_OBJ p
WHERE TREAT(VALUE(p) AS MEDECIN_T).SPECIALITE IS NOT NULL;

PROMPT ============================================================
PROMPT Q8 — Counting by subtype via separate object tables
PROMPT ============================================================
SELECT 'PATIENT' AS TYPE, COUNT(*) AS NB FROM PATIENT_OBJ
UNION ALL
SELECT 'MEDECIN', COUNT(*) FROM MEDECIN_OBJ;

PROMPT ============================================================
PROMPT Q9 — Cast to subtype + date arithmetic
PROMPT "Doctors with 20+ years of service"
PROMPT ============================================================
SELECT p.NOM, p.PRENOM,
       TRUNC(MONTHS_BETWEEN(SYSDATE, TREAT(VALUE(p) AS MEDECIN_T).DATE_RECRUTEMENT)/12)
         AS ANNEES_SERVICE
FROM MEDECIN_OBJ p
WHERE TRUNC(MONTHS_BETWEEN(SYSDATE, TREAT(VALUE(p) AS MEDECIN_T).DATE_RECRUTEMENT)/12) >= 20
ORDER BY ANNEES_SERVICE DESC;

PROMPT ============================================================
PROMPT Q10 — Method in ORDER BY + ROWNUM (Oracle 10g syntax)
PROMPT "Top 5 most expensive ordonnances"
PROMPT ============================================================
SELECT * FROM (
    SELECT o.ID_ORDONNANCE,
           o.ID_CONSULTATION,
           CARDINALITY(o.LIGNES) AS NB_LIGNES,
           o.total_cost()         AS TOTAL
    FROM ORDONNANCE_OBJ o
    ORDER BY o.total_cost() DESC
) WHERE ROWNUM <= 5;

PROMPT ============================================================
PROMPT 13_sql3_queries.sql — COMPLETE
PROMPT All 10 SQL3 queries executed.
PROMPT ============================================================