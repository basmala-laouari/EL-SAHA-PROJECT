-- ============================================================================
-- 20_fragment_central.sql  (SITE_CENTRAL, ELSAHA_ADMIN)
-- Lot 3 — Fragment CENTRAL: keep only CENTRAL's tables, empty the rest
-- ============================================================================
-- CENTRAL keeps:
--   CLINIQUE, SERVICE, MEDECIN, CHAMBRE, PATIENT, FACTURE, PAIEMENT
-- CENTRAL loses (all rows deleted, tables kept for compatibility):
--   RENDEZ_VOUS, CONSULTATION, ORDONNANCE, PRESCRIPTION,
--   HOSPITALISATION, ACTE_CONSULTATION, DEMANDE_ANALYSE,
--   ANALYSE, ACTE, MEDICAMENT
-- ============================================================================

SET SERVEROUTPUT ON

PROMPT ============================================================
PROMPT 1. Disable FKs (cross-site references would block deletion)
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

DELETE FROM HOSPITALISATION;
DELETE FROM PRESCRIPTION;
DELETE FROM ORDONNANCE;
DELETE FROM CONSULTATION;
DELETE FROM RENDEZ_VOUS;
DELETE FROM ACTE_CONSULTATION;
DELETE FROM DEMANDE_ANALYSE;
DELETE FROM ANALYSE;
DELETE FROM ACTE;
DELETE FROM MEDICAMENT;
COMMIT;

PROMPT ============================================================
PROMPT 3. Re-enable FKs with NOVALIDATE (cross-site integrity
PROMPT    can no longer be checked locally)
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
PROMPT 4. Verification — counts must match expectations
PROMPT ============================================================

PROMPT --- CENTRAL keeps (non-zero) ---
SELECT 'PATIENT'    AS T, COUNT(*) AS NB FROM PATIENT
UNION ALL SELECT 'MEDECIN', COUNT(*) FROM MEDECIN
UNION ALL SELECT 'CLINIQUE', COUNT(*) FROM CLINIQUE
UNION ALL SELECT 'SERVICE', COUNT(*) FROM SERVICE
UNION ALL SELECT 'CHAMBRE', COUNT(*) FROM CHAMBRE
UNION ALL SELECT 'FACTURE', COUNT(*) FROM FACTURE
UNION ALL SELECT 'PAIEMENT', COUNT(*) FROM PAIEMENT;

PROMPT --- CENTRAL loses (must be 0) ---
SELECT 'RENDEZ_VOUS'    AS T, COUNT(*) AS NB FROM RENDEZ_VOUS
UNION ALL SELECT 'CONSULTATION', COUNT(*) FROM CONSULTATION
UNION ALL SELECT 'ORDONNANCE', COUNT(*) FROM ORDONNANCE
UNION ALL SELECT 'PRESCRIPTION', COUNT(*) FROM PRESCRIPTION
UNION ALL SELECT 'HOSPITALISATION', COUNT(*) FROM HOSPITALISATION
UNION ALL SELECT 'MEDICAMENT', COUNT(*) FROM MEDICAMENT;

PROMPT ============================================================
PROMPT Expected after migration + re-split of FACTURE/PAIEMENT
PROMPT (run 24_fragment_facture.sql to reach the final state):
PROMPT   PATIENT=50, MEDECIN=15, CLINIQUE=4, SERVICE=12, CHAMBRE=24
PROMPT   FACTURE=80 (or 40 after split), PAIEMENT=62 (or 30 after split)
PROMPT   RENDEZ_VOUS=0, CONSULTATION=0, ORDONNANCE=0, etc.
PROMPT ============================================================