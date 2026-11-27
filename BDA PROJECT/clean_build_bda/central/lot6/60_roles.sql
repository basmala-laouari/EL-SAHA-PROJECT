-- ============================================================================
-- 60_roles.sql  (SITE_CENTRAL, SYSTEM)
-- Lot 6 — 7 roles + minimal system privileges + object grants
-- Must be run as SYSTEM because CREATE ROLE requires DBA-level privilege.
-- Idempotent: drops the ROLE_* roles before recreating.
-- ============================================================================

SET SERVEROUTPUT ON

-- ============================================================================
-- 0. CLEANUP — drop roles if they exist
-- ============================================================================
BEGIN
  FOR r IN (SELECT role FROM dba_roles WHERE role LIKE 'ROLE_%' AND role IN (
    'ROLE_ADMIN_TECH', 'ROLE_SECRETARIAT', 'ROLE_MEDECIN',
    'ROLE_LABO', 'ROLE_PHARMACIE', 'ROLE_FACTURATION', 'ROLE_ANALYSTE_RO'
  )) LOOP
    EXECUTE IMMEDIATE 'DROP ROLE ' || r.role;
  END LOOP;
END;
/

-- ============================================================================
-- 1. CREATE THE 7 ROLES
-- ============================================================================
CREATE ROLE ROLE_ADMIN_TECH;
CREATE ROLE ROLE_SECRETARIAT;
CREATE ROLE ROLE_MEDECIN;
CREATE ROLE ROLE_LABO;
CREATE ROLE ROLE_PHARMACIE;
CREATE ROLE ROLE_FACTURATION;
CREATE ROLE ROLE_ANALYSTE_RO;

-- ============================================================================
-- 2. SYSTEM PRIVILEGES — ONLY CREATE SESSION
-- No DBA, no RESOURCE, no CONNECT, no global privileges.
-- ============================================================================
GRANT CREATE SESSION TO ROLE_ADMIN_TECH;
GRANT CREATE SESSION TO ROLE_SECRETARIAT;
GRANT CREATE SESSION TO ROLE_MEDECIN;
GRANT CREATE SESSION TO ROLE_LABO;
GRANT CREATE SESSION TO ROLE_PHARMACIE;
GRANT CREATE SESSION TO ROLE_FACTURATION;
GRANT CREATE SESSION TO ROLE_ANALYSTE_RO;

-- ============================================================================
-- 3. OBJECT PRIVILEGES PER ROLE
-- ============================================================================

-- ROLE_SECRETARIAT — reads demographics via view, manages appointments
GRANT SELECT, INSERT, UPDATE ON ELSAHA_ADMIN.PATIENT         TO ROLE_SECRETARIAT;
GRANT SELECT, INSERT, UPDATE, DELETE ON ELSAHA_ADMIN.RENDEZ_VOUS TO ROLE_SECRETARIAT;
GRANT SELECT, INSERT, UPDATE ON ELSAHA_ADMIN.CONSULTATION    TO ROLE_SECRETARIAT;
GRANT SELECT ON ELSAHA_ADMIN.CLINIQUE     TO ROLE_SECRETARIAT;
GRANT SELECT ON ELSAHA_ADMIN.SERVICE      TO ROLE_SECRETARIAT;
GRANT SELECT ON ELSAHA_ADMIN.MEDECIN      TO ROLE_SECRETARIAT;

-- ROLE_MEDECIN — full patient access + write on consultations
GRANT SELECT ON ELSAHA_ADMIN.PATIENT                          TO ROLE_MEDECIN;
GRANT SELECT, INSERT, UPDATE ON ELSAHA_ADMIN.CONSULTATION     TO ROLE_MEDECIN;
GRANT SELECT, INSERT, UPDATE ON ELSAHA_ADMIN.RENDEZ_VOUS      TO ROLE_MEDECIN;
GRANT SELECT ON ELSAHA_ADMIN.MEDECIN                          TO ROLE_MEDECIN;
GRANT SELECT ON ELSAHA_ADMIN.ORDONNANCE                       TO ROLE_MEDECIN;
GRANT SELECT, INSERT ON ELSAHA_ADMIN.PRESCRIPTION             TO ROLE_MEDECIN;
GRANT SELECT ON ELSAHA_ADMIN.MEDICAMENT                       TO ROLE_MEDECIN;
GRANT SELECT ON ELSAHA_ADMIN.ANALYSE                          TO ROLE_MEDECIN;
GRANT SELECT, INSERT ON ELSAHA_ADMIN.DEMANDE_ANALYSE          TO ROLE_MEDECIN;

-- ROLE_LABO — lab results only
GRANT SELECT ON ELSAHA_ADMIN.ANALYSE                          TO ROLE_LABO;
GRANT SELECT, UPDATE ON ELSAHA_ADMIN.DEMANDE_ANALYSE          TO ROLE_LABO;
GRANT SELECT ON ELSAHA_ADMIN.PATIENT                          TO ROLE_LABO;

-- ROLE_PHARMACIE — medicament catalog + stock update
GRANT SELECT ON ELSAHA_ADMIN.MEDICAMENT                       TO ROLE_PHARMACIE;
GRANT UPDATE ON ELSAHA_ADMIN.MEDICAMENT                       TO ROLE_PHARMACIE;
GRANT SELECT ON ELSAHA_ADMIN.PRESCRIPTION                     TO ROLE_PHARMACIE;
GRANT SELECT ON ELSAHA_ADMIN.ORDONNANCE                       TO ROLE_PHARMACIE;

-- ROLE_FACTURATION — billing only, no medical
GRANT SELECT, INSERT, UPDATE ON ELSAHA_ADMIN.FACTURE          TO ROLE_FACTURATION;
GRANT SELECT, INSERT, UPDATE ON ELSAHA_ADMIN.PAIEMENT         TO ROLE_FACTURATION;
GRANT SELECT ON ELSAHA_ADMIN.CONSULTATION                     TO ROLE_FACTURATION;

-- ROLE_ANALYSTE_RO — only aggregated views
GRANT SELECT ON ELSAHA_ADMIN.V_GLOBAL_FULL_CONSULTATION       TO ROLE_ANALYSTE_RO;
GRANT SELECT ON ELSAHA_ADMIN.V_FACTURE_GLOBAL                 TO ROLE_ANALYSTE_RO;
GRANT SELECT ON ELSAHA_ADMIN.V_PAIEMENT_GLOBAL                TO ROLE_ANALYSTE_RO;

-- ROLE_ADMIN_TECH — audit log only
GRANT SELECT ON ELSAHA_ADMIN.JOURNAL_OPERATION                TO ROLE_ADMIN_TECH;

-- ============================================================================
-- 4. VERIFICATION
-- ============================================================================
PROMPT --- 7 roles expected ---
SELECT role FROM dba_roles WHERE role LIKE 'ROLE_%' ORDER BY role;

PROMPT --- 7 CREATE SESSION privileges expected, nothing else ---
SELECT grantee, privilege
FROM dba_sys_privs
WHERE grantee LIKE 'ROLE_%'
ORDER BY grantee, privilege;

PROMPT --- ~26 object grants expected ---
SELECT grantee, table_name, privilege
FROM dba_tab_privs
WHERE grantee LIKE 'ROLE_%'
ORDER BY grantee, table_name, privilege;

PROMPT ============================================================
PROMPT 60_roles.sql — COMPLETE
PROMPT ============================================================