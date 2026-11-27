-- ============================================================================
-- 31_synonyms_remote.sql
-- Lot 4 — Remote account + grants + public synonyms
-- Run on SOINS as SYSTEM, then on LABO as SYSTEM
-- (The table list differs per site — see comments below)
-- ============================================================================
-- Security requirement: "Chaque lien utilise un compte distant dédié
-- avec seulement les droits nécessaires" — no DBA, no RESOURCE, no CONNECT.
-- ============================================================================

SET SERVEROUTPUT ON

-- ============================================================================
-- PART A — TO RUN ON SITE_SOINS AS SYSTEM
-- ============================================================================
PROMPT ============================================================
PROMPT PART A — RUN THIS ON SITE_SOINS AS SYSTEM
PROMPT (If you are on LABO, skip Part A and run Part B)
PROMPT ============================================================

-- A1. Create the dedicated link account
BEGIN
  EXECUTE IMMEDIATE 'CREATE USER LNK_CENTRAL IDENTIFIED BY "link1"';
EXCEPTION
  WHEN OTHERS THEN
    IF SQLCODE = -1920 THEN
      DBMS_OUTPUT.PUT_LINE('User LNK_CENTRAL already exists — skipping create.');
    ELSE
      RAISE;
    END IF;
END;
/

-- A2. Only CREATE SESSION — nothing else
GRANT CREATE SESSION TO LNK_CENTRAL;

-- A3. Object grants (site SOINS — 5 clinical tables)
GRANT SELECT, INSERT, UPDATE, DELETE ON ELSAHA_ADMIN.RENDEZ_VOUS     TO LNK_CENTRAL;
GRANT SELECT, INSERT, UPDATE, DELETE ON ELSAHA_ADMIN.CONSULTATION    TO LNK_CENTRAL;
GRANT SELECT, INSERT, UPDATE, DELETE ON ELSAHA_ADMIN.ORDONNANCE      TO LNK_CENTRAL;
GRANT SELECT, INSERT, UPDATE, DELETE ON ELSAHA_ADMIN.PRESCRIPTION    TO LNK_CENTRAL;
GRANT SELECT, INSERT, UPDATE, DELETE ON ELSAHA_ADMIN.HOSPITALISATION TO LNK_CENTRAL;
GRANT SELECT, INSERT, UPDATE, DELETE ON ELSAHA_ADMIN.FACTURE         TO LNK_CENTRAL;
GRANT SELECT, INSERT, UPDATE, DELETE ON ELSAHA_ADMIN.PAIEMENT        TO LNK_CENTRAL;

-- A4. Public synonyms so LNK_CENTRAL can resolve unqualified table names
CREATE OR REPLACE PUBLIC SYNONYM RENDEZ_VOUS     FOR ELSAHA_ADMIN.RENDEZ_VOUS;
CREATE OR REPLACE PUBLIC SYNONYM CONSULTATION    FOR ELSAHA_ADMIN.CONSULTATION;
CREATE OR REPLACE PUBLIC SYNONYM ORDONNANCE      FOR ELSAHA_ADMIN.ORDONNANCE;
CREATE OR REPLACE PUBLIC SYNONYM PRESCRIPTION    FOR ELSAHA_ADMIN.PRESCRIPTION;
CREATE OR REPLACE PUBLIC SYNONYM HOSPITALISATION FOR ELSAHA_ADMIN.HOSPITALISATION;
CREATE OR REPLACE PUBLIC SYNONYM FACTURE         FOR ELSAHA_ADMIN.FACTURE;
CREATE OR REPLACE PUBLIC SYNONYM PAIEMENT        FOR ELSAHA_ADMIN.PAIEMENT;

PROMPT --- Verification (expect 7 synonyms on SOINS) ---
SELECT synonym_name, table_owner, table_name
FROM all_synonyms
WHERE owner = 'PUBLIC'
  AND synonym_name IN ('RENDEZ_VOUS','CONSULTATION','ORDONNANCE',
                       'PRESCRIPTION','HOSPITALISATION','FACTURE','PAIEMENT')
ORDER BY synonym_name;

PROMPT --- Verification (expect 28 object privileges for LNK_CENTRAL on SOINS) ---
SELECT grantee, table_name, privilege
FROM user_tab_privs_made
WHERE grantee = 'LNK_CENTRAL'
ORDER BY table_name, privilege;

-- ============================================================================
-- PART B — TO RUN ON SITE_LABO AS SYSTEM
-- (If you are on SOINS, skip Part B)
-- ============================================================================
PROMPT ============================================================
PROMPT PART B — RUN THIS ON SITE_LABO AS SYSTEM
PROMPT ============================================================

-- B1. Create the same link account on LABO
BEGIN
  EXECUTE IMMEDIATE 'CREATE USER LNK_CENTRAL IDENTIFIED BY "link1"';
EXCEPTION
  WHEN OTHERS THEN
    IF SQLCODE = -1920 THEN
      DBMS_OUTPUT.PUT_LINE('User LNK_CENTRAL already exists — skipping create.');
    ELSE
      RAISE;
    END IF;
END;
/

-- B2. Only CREATE SESSION
GRANT CREATE SESSION TO LNK_CENTRAL;

-- B3. Object grants (site LABO — 5 lab/pharmacy tables)
GRANT SELECT, INSERT, UPDATE, DELETE ON ELSAHA_ADMIN.MEDICAMENT        TO LNK_CENTRAL;
GRANT SELECT, INSERT, UPDATE, DELETE ON ELSAHA_ADMIN.ACTE              TO LNK_CENTRAL;
GRANT SELECT, INSERT, UPDATE, DELETE ON ELSAHA_ADMIN.ANALYSE           TO LNK_CENTRAL;
GRANT SELECT, INSERT, UPDATE, DELETE ON ELSAHA_ADMIN.DEMANDE_ANALYSE   TO LNK_CENTRAL;
GRANT SELECT, INSERT, UPDATE, DELETE ON ELSAHA_ADMIN.ACTE_CONSULTATION TO LNK_CENTRAL;

-- B4. Public synonyms
CREATE OR REPLACE PUBLIC SYNONYM MEDICAMENT        FOR ELSAHA_ADMIN.MEDICAMENT;
CREATE OR REPLACE PUBLIC SYNONYM ACTE              FOR ELSAHA_ADMIN.ACTE;
CREATE OR REPLACE PUBLIC SYNONYM ANALYSE           FOR ELSAHA_ADMIN.ANALYSE;
CREATE OR REPLACE PUBLIC SYNONYM DEMANDE_ANALYSE   FOR ELSAHA_ADMIN.DEMANDE_ANALYSE;
CREATE OR REPLACE PUBLIC SYNONYM ACTE_CONSULTATION FOR ELSAHA_ADMIN.ACTE_CONSULTATION;

PROMPT --- Verification (expect 5 synonyms on LABO) ---
SELECT synonym_name, table_owner, table_name
FROM all_synonyms
WHERE owner = 'PUBLIC'
  AND synonym_name IN ('MEDICAMENT','ACTE','ANALYSE',
                       'DEMANDE_ANALYSE','ACTE_CONSULTATION')
ORDER BY synonym_name;

PROMPT --- Verification (expect 20 object privileges for LNK_CENTRAL on LABO) ---
SELECT grantee, table_name, privilege
FROM user_tab_privs_made
WHERE grantee = 'LNK_CENTRAL'
ORDER BY table_name, privilege;

PROMPT ============================================================
PROMPT 31_synonyms_remote.sql — COMPLETE
PROMPT Remember: run Part A on SOINS, Part B on LABO.
PROMPT Each site gets its own local LNK_CENTRAL user + grants + synonyms.
PROMPT ============================================================