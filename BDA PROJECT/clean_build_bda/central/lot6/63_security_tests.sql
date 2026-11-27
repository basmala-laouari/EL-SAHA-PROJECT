-- ============================================================================
-- 63_security_tests.sql  (SITE_CENTRAL, SYSTEM)
-- Lot 6 — Create 7 test users + assign roles + set default roles
-- ============================================================================
-- This script ONLY creates the users and assigns roles. The positive and
-- negative tests are run manually from each user's own connection because
-- SQL Developer can only run as one user at a time.
-- ============================================================================

SET SERVEROUTPUT ON

-- ============================================================================
-- 0. CLEANUP — drop test users if they exist
-- ============================================================================
BEGIN
  FOR u IN (SELECT username FROM dba_users
            WHERE username IN ('USR_SECRETARIAT','USR_MEDECIN','USR_LABO',
                               'USR_PHARMACIE','USR_FACTURATION',
                               'USR_ANALYSTE_RO','USR_ADMIN_TECH')) LOOP
    EXECUTE IMMEDIATE 'DROP USER ' || u.username || ' CASCADE';
  END LOOP;
END;
/

-- ============================================================================
-- 1. CREATE 7 TEST USERS
-- ============================================================================
CREATE USER USR_SECRETARIAT IDENTIFIED BY "Secr2026!";
CREATE USER USR_MEDECIN     IDENTIFIED BY "Medecin2026!";
CREATE USER USR_LABO        IDENTIFIED BY "Labo2026!";
CREATE USER USR_PHARMACIE   IDENTIFIED BY "Pharm2026!";
CREATE USER USR_FACTURATION IDENTIFIED BY "Fact2026!";
CREATE USER USR_ANALYSTE_RO IDENTIFIED BY "Analyste2026!";
CREATE USER USR_ADMIN_TECH  IDENTIFIED BY "AdminTech2026!";

-- ============================================================================
-- 2. ASSIGN ROLES
-- ============================================================================
GRANT ROLE_SECRETARIAT TO USR_SECRETARIAT;
GRANT ROLE_MEDECIN     TO USR_MEDECIN;
GRANT ROLE_LABO        TO USR_LABO;
GRANT ROLE_PHARMACIE   TO USR_PHARMACIE;
GRANT ROLE_FACTURATION TO USR_FACTURATION;
GRANT ROLE_ANALYSTE_RO TO USR_ANALYSTE_RO;
GRANT ROLE_ADMIN_TECH  TO USR_ADMIN_TECH;

-- ============================================================================
-- 3. SET DEFAULT ROLES (so users don't need SET ROLE)
-- ============================================================================
ALTER USER USR_SECRETARIAT DEFAULT ROLE ROLE_SECRETARIAT;
ALTER USER USR_MEDECIN     DEFAULT ROLE ROLE_MEDECIN;
ALTER USER USR_LABO        DEFAULT ROLE ROLE_LABO;
ALTER USER USR_PHARMACIE   DEFAULT ROLE ROLE_PHARMACIE;
ALTER USER USR_FACTURATION DEFAULT ROLE ROLE_FACTURATION;
ALTER USER USR_ANALYSTE_RO DEFAULT ROLE ROLE_ANALYSTE_RO;
ALTER USER USR_ADMIN_TECH  DEFAULT ROLE ROLE_ADMIN_TECH;

-- ============================================================================
-- 4. VERIFICATION
-- ============================================================================
PROMPT --- 7 users expected, all OPEN ---
SELECT username, account_status
FROM dba_users
WHERE username LIKE 'USR_%'
ORDER BY username;

PROMPT --- 7 role assignments expected ---
SELECT grantee, granted_role
FROM dba_role_privs
WHERE grantee LIKE 'USR_%'
ORDER BY grantee;

PROMPT ============================================================
PROMPT 63_security_tests.sql — SETUP COMPLETE
PROMPT Next: run the positive/negative tests from each user's own
PROMPT connection (see the test table below).
PROMPT ============================================================

-- ============================================================================
-- MANUAL TEST TABLE — run each in the corresponding user's SQL Developer
-- connection, not in this SYSTEM session.
-- ============================================================================
PROMPT
PROMPT POSITIVE TESTS (each should return rows):
PROMPT   USR_SECRETARIAT : SELECT ID_PATIENT, NOM FROM ELSAHA_ADMIN.V_SECR_PATIENT WHERE ROWNUM<=3;
PROMPT   USR_SECRETARIAT : SELECT ID_RDV, DATE_RDV FROM ELSAHA_ADMIN.V_SECR_RENDEZ_VOUS WHERE ROWNUM<=3;
PROMPT   USR_MEDECIN     : SELECT NOM, ANTECEDENTS FROM ELSAHA_ADMIN.V_MED_PATIENT WHERE ROWNUM<=3;
PROMPT   USR_FACTURATION : SELECT ID_FACTURE, MONTANT_TOTAL FROM ELSAHA_ADMIN.FACTURE WHERE ROWNUM<=3;
PROMPT   USR_ANALYSTE_RO : SELECT * FROM ELSAHA_ADMIN.V_ANALYSTE_SERVICE_STATS;
PROMPT
PROMPT NEGATIVE TESTS (each should return ORA-00942 or ORA-01031):
PROMPT   USR_SECRETARIAT : SELECT ANTECEDENTS FROM ELSAHA_ADMIN.PATIENT;
PROMPT   USR_SECRETARIAT : DELETE FROM ELSAHA_ADMIN.PATIENT WHERE ID_PATIENT=1;
PROMPT   USR_FACTURATION : SELECT DIAGNOSTIC FROM ELSAHA_ADMIN.CONSULTATION;
PROMPT   USR_ANALYSTE_RO : SELECT * FROM ELSAHA_ADMIN.PATIENT;
PROMPT   USR_ANALYSTE_RO : CREATE TABLE HACK (X NUMBER);
PROMPT   USR_PHARMACIE   : UPDATE ELSAHA_ADMIN.FACTURE SET STATUT='PAYEE' WHERE ID_FACTURE=1;
PROMPT