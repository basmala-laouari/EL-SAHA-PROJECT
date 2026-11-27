-- ============================================================================
-- 34_insteadof_trigger.sql  (SITE_CENTRAL, ELSAHA_ADMIN)
-- Lot 4 — INSTEAD OF trigger for controlled distributed DML
-- ============================================================================
-- Purpose: allow INSERT/UPDATE/DELETE through a view that spans CENTRAL
-- (PATIENT) and SOINS (CONSULTATION via LINK_SOINS). The trigger routes
-- each column-level operation to the correct site.
-- ============================================================================

SET SERVEROUTPUT ON

-- ============================================================================
-- 0. CLEANUP
-- ============================================================================
BEGIN EXECUTE IMMEDIATE 'DROP TRIGGER TRG_PATIENT_CONSULT_IOU';  EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP VIEW V_PATIENT_CONSULT_EDITABLE';   EXCEPTION WHEN OTHERS THEN NULL; END;
/

-- ============================================================================
-- 1. THE VIEW — spans PATIENT (CENTRAL) and CONSULTATION (SOINS)
-- ============================================================================
CREATE OR REPLACE VIEW V_PATIENT_CONSULT_EDITABLE AS
SELECT p.ID_PATIENT,
       p.NOM,
       p.PRENOM,
       p.TELEPHONE,
       c.ID_CONSULTATION,
       c.DATE_CONSULTATION,
       c.DIAGNOSTIC,
       c.MONTANT_HONORAIRE
FROM PATIENT p
LEFT JOIN CONSULT_DIST c ON c.ID_PATIENT = p.ID_PATIENT;

-- ============================================================================
-- 2. INSTEAD OF trigger — routes each DML to the correct site
-- ============================================================================
CREATE OR REPLACE TRIGGER TRG_PATIENT_CONSULT_IOU
INSTEAD OF INSERT OR UPDATE OR DELETE ON V_PATIENT_CONSULT_EDITABLE
FOR EACH ROW
DECLARE
    v_nb NUMBER;
BEGIN
    -----------------------------------------------------------------
    -- INSERT — creates a patient on CENTRAL and a consultation on SOINS
    -----------------------------------------------------------------
    IF INSERTING THEN
        -- 2a. Insert the patient locally (only if not already present)
        SELECT COUNT(*) INTO v_nb
        FROM PATIENT
        WHERE ID_PATIENT = :NEW.ID_PATIENT;

        IF v_nb = 0 THEN
            INSERT INTO PATIENT (
                ID_PATIENT, NOM, PRENOM, TELEPHONE,
                DATE_NAISSANCE, SEXE, DATE_CREATION
            ) VALUES (
                :NEW.ID_PATIENT, :NEW.NOM, :NEW.PRENOM, :NEW.TELEPHONE,
                SYSDATE - 365*30, 'M', SYSDATE
            );
        END IF;

        -- 2b. Insert the consultation remotely (only if an ID is provided)
        IF :NEW.ID_CONSULTATION IS NOT NULL THEN
            INSERT INTO CONSULTATION@LINK_SOINS (
                ID_CONSULTATION, ID_RDV, ID_PATIENT, ID_MEDECIN,
                DATE_CONSULTATION, HEURE_CONSULTATION, MOTIF, DIAGNOSTIC,
                DUREE_MINUTES, TYPE_CONSULTATION, MONTANT_HONORAIRE
            ) VALUES (
                :NEW.ID_CONSULTATION, NULL, :NEW.ID_PATIENT, 1,
                NVL(:NEW.DATE_CONSULTATION, SYSDATE),
                '09:00',
                'Via INSTEAD OF trigger',
                :NEW.DIAGNOSTIC,
                30, 'NORMALE',
                NVL(:NEW.MONTANT_HONORAIRE, 0)
            );
        END IF;
    END IF;

    -----------------------------------------------------------------
    -- UPDATE — routes phone (local) and diagnostic (remote) separately
    -----------------------------------------------------------------
    IF UPDATING THEN
        -- 3a. Phone change → update PATIENT locally
        IF NVL(:OLD.TELEPHONE, 'X') <> NVL(:NEW.TELEPHONE, 'X') THEN
            UPDATE PATIENT
            SET TELEPHONE = :NEW.TELEPHONE
            WHERE ID_PATIENT = :NEW.ID_PATIENT;
        END IF;

        -- 3b. Diagnostic change → update CONSULTATION@LINK_SOINS remotely
        IF NVL(:OLD.DIAGNOSTIC, 'X') <> NVL(:NEW.DIAGNOSTIC, 'X')
           AND :NEW.ID_CONSULTATION IS NOT NULL THEN
            UPDATE CONSULTATION@LINK_SOINS
            SET DIAGNOSTIC = :NEW.DIAGNOSTIC
            WHERE ID_CONSULTATION = :NEW.ID_CONSULTATION;
        END IF;
    END IF;

    -----------------------------------------------------------------
    -- DELETE — removes the consultation remotely; patient is kept
    -----------------------------------------------------------------
    IF DELETING THEN
        IF :OLD.ID_CONSULTATION IS NOT NULL THEN
            DELETE FROM CONSULTATION@LINK_SOINS
            WHERE ID_CONSULTATION = :OLD.ID_CONSULTATION;
        END IF;
        -- The patient row is intentionally kept — it is referenced
        -- by other tables (FACTURE, RENDEZ_VOUS, etc.).
    END IF;
END;
/

-- ============================================================================
-- 3. VERIFICATION — trigger exists and is ENABLED
-- ============================================================================
PROMPT --- Trigger status (expect 1 row, ENABLED) ---
SELECT trigger_name, table_name, status
FROM user_triggers
WHERE trigger_name = 'TRG_PATIENT_CONSULT_IOU';

-- ============================================================================
-- 4. TEST SEQUENCE (run each step separately to capture output)
-- ============================================================================
PROMPT ============================================================
PROMPT MANUAL TESTS — run each below individually
PROMPT ============================================================

PROMPT Test 1 — UPDATE phone of patient 1 (should hit PATIENT on CENTRAL)
PROMPT UPDATE V_PATIENT_CONSULT_EDITABLE
PROMPT SET TELEPHONE = '0600000099'
PROMPT WHERE ID_PATIENT = 1 AND ID_CONSULTATION IS NULL;
PROMPT Then verify: SELECT TELEPHONE FROM PATIENT WHERE ID_PATIENT = 1;

PROMPT Test 2 — UPDATE diagnostic of consultation 1 (should hit SOINS)
PROMPT UPDATE V_PATIENT_CONSULT_EDITABLE
PROMPT SET DIAGNOSTIC = 'UPDATED_VIA_TRIGGER'
PROMPT WHERE ID_CONSULTATION = 1;
PROMPT Then verify: SELECT DIAGNOSTIC FROM CONSULTATION@LINK_SOINS WHERE ID_CONSULTATION = 1;

PROMPT Test 3 — INSERT via the view (atomic across both sites)
PROMPT INSERT INTO V_PATIENT_CONSULT_EDITABLE
PROMPT   (ID_PATIENT, NOM, PRENOM, TELEPHONE,
PROMPT    ID_CONSULTATION, DATE_CONSULTATION, DIAGNOSTIC, MONTANT_HONORAIRE)
PROMPT VALUES
PROMPT   (999, 'Test', 'Distribue', '0770000000',
PROMPT    9999, SYSDATE, 'Test insert', 3000);
PROMPT COMMIT;
PROMPT Then verify:
PROMPT   SELECT COUNT(*) FROM PATIENT WHERE ID_PATIENT = 999;
PROMPT   SELECT COUNT(*) FROM CONSULTATION@LINK_SOINS WHERE ID_CONSULTATION = 9999;

PROMPT ============================================================
PROMPT 34_insteadof_trigger.sql — COMPLETE
PROMPT ============================================================