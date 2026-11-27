-- ============================================================================
-- 22_fragment_soins.sql  (SITE_SOINS, ELSAHA_ADMIN)
-- Lot 3 — Fragment SOINS: keep only SOINS's tables, empty the rest
-- ============================================================================
-- SOINS keeps:
--   RENDEZ_VOUS, CONSULTATION, ORDONNANCE, PRESCRIPTION, HOSPITALISATION
-- SOINS loses (all rows deleted, tables kept for compatibility):
--   CLINIQUE, SERVICE, MEDECIN, CHAMBRE, PATIENT,
--   ACTE_CONSULTATION, DEMANDE_ANALYSE, ANALYSE, ACTE, MEDICAMENT,
--   FACTURE, PAIEMENT (except the archive fragment written by 24_)
-- ============================================================================

SET SERVEROUTPUT ON

PROMPT ============================================================
PROMPT 1. Disable FKs
PROMPT ============================================================

BEGIN
  FOR c IN (SELECT table_name, constraint_name FROM user_constraints
            WHERE constraint_type = 'R' AND status = 'ENABLED') LOOP
    EXECUTE IMMEDIATE 'ALTER TABLE ' || c.table_name
                   || ' DISABLE CONSTRAINT ' || c.constraint_name;
  END LOOP;
END;
/

PROMPT ============================================================
PROMPT 2. Delete data that belongs to other sites
PROMPT ============================================================

DELETE FROM PAIEMENT;
DELETE FROM FACTURE;
DELETE FROM CHAMBRE;
DELETE FROM MEDECIN;
DELETE FROM SERVICE;
DELETE FROM PATIENT;
DELETE FROM CLINIQUE;
DELETE FROM ACTE_CONSULTATION;
DELETE FROM DEMANDE_ANALYSE;
DELETE FROM ANALYSE;
DELETE FROM ACTE;
DELETE FROM MEDICAMENT;
COMMIT;

PROMPT ============================================================
PROMPT 3. Re-enable FKs with NOVALIDATE
PROMPT ============================================================

BEGIN
  FOR c IN (SELECT table_name, constraint_name FROM user_constraints
            WHERE constraint_type = 'R' AND status = 'DISABLED') LOOP
    EXECUTE IMMEDIATE 'ALTER TABLE ' || c.table_name
                   || ' ENABLE NOVALIDATE CONSTRAINT ' || c.constraint_name;
  END LOOP;
END;
/

PROMPT ============================================================
PROMPT 4. Verification
PROMPT ============================================================

PROMPT --- SOINS keeps (non-zero) ---
SELECT 'RENDEZ_VOUS'    AS T, COUNT(*) AS NB FROM RENDEZ_VOUS
UNION ALL SELECT 'CONSULTATION', COUNT(*) FROM CONSULTATION
UNION ALL SELECT 'ORDONNANCE', COUNT(*) FROM ORDONNANCE
UNION ALL SELECT 'PRESCRIPTION', COUNT(*) FROM PRESCRIPTION
UNION ALL SELECT 'HOSPITALISATION', COUNT(*) FROM HOSPITALISATION;

PROMPT --- SOINS loses (must be 0) ---
SELECT 'PATIENT'    AS T, COUNT(*) AS NB FROM PATIENT
UNION ALL SELECT 'MEDECIN', COUNT(*) FROM MEDECIN
UNION ALL SELECT 'CLINIQUE', COUNT(*) FROM CLINIQUE
UNION ALL SELECT 'SERVICE', COUNT(*) FROM SERVICE
UNION ALL SELECT 'CHAMBRE', COUNT(*) FROM CHAMBRE
UNION ALL SELECT 'MEDICAMENT', COUNT(*) FROM MEDICAMENT;

PROMPT ============================================================
PROMPT Expected final state:
PROMPT   RENDEZ_VOUS=100, CONSULTATION=70, ORDONNANCE=50,
PROMPT   PRESCRIPTION=109, HOSPITALISATION=20
PROMPT   PATIENT=0, MEDECIN=0, CLINIQUE=0, SERVICE=0, CHAMBRE=0,
PROMPT   MEDICAMENT=0
PROMPT ============================================================