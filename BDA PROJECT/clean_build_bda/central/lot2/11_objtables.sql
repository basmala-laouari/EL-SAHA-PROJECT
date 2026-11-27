-- ============================================================================
-- 11_objtables.sql  (SITE_CENTRAL, ELSAHA_ADMIN)
-- Lot 2 — Object tables
-- Idempotent: drops tables before recreating
-- ============================================================================

SET SERVEROUTPUT ON

-- ============================================================================
-- 0. CLEANUP — reverse dependency order
-- ============================================================================
BEGIN EXECUTE IMMEDIATE 'DROP TABLE ORDONNANCE_OBJ PURGE'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP TABLE MEDECIN_OBJ PURGE'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP TABLE PATIENT_OBJ PURGE'; EXCEPTION WHEN OTHERS THEN NULL; END;
/

-- ============================================================================
-- 1. PATIENT_OBJ — object table of PATIENT_T
-- ============================================================================
CREATE TABLE PATIENT_OBJ OF PATIENT_T (
    CONSTRAINT PK_PATIENT_OBJ PRIMARY KEY (ID_PERSONNE)
);

-- ============================================================================
-- 2. MEDECIN_OBJ — object table of MEDECIN_T
-- ============================================================================
CREATE TABLE MEDECIN_OBJ OF MEDECIN_T (
    CONSTRAINT PK_MEDECIN_OBJ PRIMARY KEY (ID_PERSONNE)
);

-- ============================================================================
-- 3. ORDONNANCE_OBJ — object table with a NESTED TABLE for LIGNES
-- ============================================================================
CREATE TABLE ORDONNANCE_OBJ OF ORDONNANCE_T (
    CONSTRAINT PK_ORDONNANCE_OBJ PRIMARY KEY (ID_ORDONNANCE)
)
NESTED TABLE LIGNES STORE AS NT_LIGNES_ORDONNANCE;

PROMPT ============================================================
PROMPT Object tables created.
PROMPT Verify:
PROMPT   SELECT table_name FROM user_tables WHERE table_name LIKE '%_OBJ';
PROMPT Expected: 3 rows (PATIENT_OBJ, MEDECIN_OBJ, ORDONNANCE_OBJ)
PROMPT ============================================================s