-- ============================================================================
-- 12_methods.sql  (SITE_CENTRAL, ELSAHA_ADMIN)
-- Lot 2 — Test the 4 methods defined in 10_types.sql
-- Prerequisites: 10_types.sql, 11_objtables.sql, 14_migration.sql
-- ============================================================================

SET SERVEROUTPUT ON

PROMPT ============================================================
PROMPT Test 1 — PERSONNE_T.describe() inherited by PATIENT_T
PROMPT Expected: BENSALEM Amine (ne(e) le 02/02/1957)
PROMPT ============================================================
SELECT TREAT(VALUE(p) AS PATIENT_T).describe() AS DESCRIPTION
FROM PATIENT_OBJ p
WHERE p.ID_PERSONNE = 1;

PROMPT ============================================================
PROMPT Test 2 — PATIENT_T.age() member function
PROMPT Expected: 69 (born 02/02/1957)
PROMPT ============================================================
SELECT p.NOM, p.PRENOM, TREAT(VALUE(p) AS PATIENT_T).age() AS AGE
FROM PATIENT_OBJ p
WHERE p.ID_PERSONNE = 1;

PROMPT ============================================================
PROMPT Test 3 — PATIENT_T.display() calls describe() + age()
PROMPT Expected: BENSALEM Amine (ne(e) le 02/02/1957) [Patient, 69 ans]
PROMPT ============================================================
SELECT TREAT(VALUE(p) AS PATIENT_T).display() AS AFFICHAGE
FROM PATIENT_OBJ p
WHERE p.ID_PERSONNE = 1;

PROMPT ============================================================
PROMPT Test 4 — ORDONNANCE_T.total_cost() traverses LIGNES collection
PROMPT Expected: a numeric sum + CARDINALITY count
PROMPT ============================================================
SELECT o.ID_ORDONNANCE,
       o.total_cost() AS COUT_TOTAL,
       CARDINALITY(o.LIGNES) AS NB_LIGNES
FROM ORDONNANCE_OBJ o
WHERE o.ID_ORDONNANCE = 1;

PROMPT ============================================================
PROMPT Test 5 — Method inherited from base type called on subtype (MEDECIN)
PROMPT Expected: BELAID Samira (ne(e) le ...)
PROMPT ============================================================
SELECT TREAT(VALUE(m) AS MEDECIN_T).describe() AS DESCRIPTION
FROM MEDECIN_OBJ m
WHERE m.ID_PERSONNE = 1;

PROMPT ============================================================
PROMPT Test 6 — All four methods in a single query (for the report screenshot)
PROMPT ============================================================
SELECT p.NOM, p.PRENOM,
       TREAT(VALUE(p) AS PATIENT_T).age()      AS AGE,
       TREAT(VALUE(p) AS PATIENT_T).display()  AS AFFICHAGE
FROM PATIENT_OBJ p
WHERE p.ID_PERSONNE <= 3;

PROMPT ============================================================
PROMPT 12_methods.sql — COMPLETE
PROMPT ============================================================