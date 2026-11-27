-- ============================================================================
-- 62_audit.sql  (SITE_CENTRAL, ELSAHA_ADMIN)
-- Lot 6 — Audit triggers on PATIENT, FACTURE, MEDICAMENT.STOCK
-- ============================================================================
-- Note on the MEDICAMENT trigger: on CENTRAL, the local MEDICAMENT table is
-- empty after fragmentation, so this trigger is dormant. To audit real stock
-- updates, run this script on LABO as ELSAHA_ADMIN as well. That site's
-- MEDICAMENT is the live one and writes to its local JOURNAL_OPERATION.
-- ============================================================================

SET SERVEROUTPUT ON

-- ============================================================================
-- 0. CLEANUP — drop triggers if they exist
-- ============================================================================
BEGIN
  FOR t IN (SELECT trigger_name FROM user_triggers
            WHERE trigger_name IN ('TRG_AUDIT_PATIENT',
                                    'TRG_AUDIT_FACTURE',
                                    'TRG_AUDIT_MEDICAMENT')) LOOP
    EXECUTE IMMEDIATE 'DROP TRIGGER ' || t.trigger_name;
  END LOOP;
END;
/

-- ============================================================================
-- 1. TRG_AUDIT_PATIENT — INSERT / UPDATE / DELETE on PATIENT
-- ============================================================================
CREATE OR REPLACE TRIGGER TRG_AUDIT_PATIENT
AFTER INSERT OR UPDATE OR DELETE ON ELSAHA_ADMIN.PATIENT
FOR EACH ROW
DECLARE
    v_type VARCHAR2(10);
    v_key  VARCHAR2(100);
    v_old  VARCHAR2(1000);
    v_new  VARCHAR2(1000);
BEGIN
    IF INSERTING THEN
        v_type := 'INSERT';
        v_key  := TO_CHAR(:NEW.ID_PATIENT);
        v_new  := 'NOM=' || :NEW.NOM ||
                  ', PRENOM=' || :NEW.PRENOM ||
                  ', VILLE='  || NVL(:NEW.VILLE, 'NULL');
    ELSIF UPDATING THEN
        v_type := 'UPDATE';
        v_key  := TO_CHAR(:NEW.ID_PATIENT);
        v_old  := 'TELEPHONE=' || NVL(:OLD.TELEPHONE, 'NULL');
        v_new  := 'TELEPHONE=' || NVL(:NEW.TELEPHONE, 'NULL');
    ELSE
        v_type := 'DELETE';
        v_key  := TO_CHAR(:OLD.ID_PATIENT);
        v_old  := 'NOM=' || :OLD.NOM;
    END IF;

    INSERT INTO ELSAHA_ADMIN.JOURNAL_OPERATION
        (ID_JOURNAL, UTILISATEUR, DATE_OPERATION, TYPE_OPERATION,
         NOM_TABLE, CLE_LIGNE, ANCIENNE_VALEUR, NOUVELLE_VALEUR)
    VALUES
        (SEQ_JOURNAL.NEXTVAL, USER, SYSDATE, v_type,
         'PATIENT', v_key, v_old, v_new);
END;
/

-- ============================================================================
-- 2. TRG_AUDIT_FACTURE — INSERT / UPDATE / DELETE on FACTURE
-- ============================================================================
CREATE OR REPLACE TRIGGER TRG_AUDIT_FACTURE
AFTER INSERT OR UPDATE OR DELETE ON ELSAHA_ADMIN.FACTURE
FOR EACH ROW
DECLARE
    v_type VARCHAR2(10);
    v_key  VARCHAR2(100);
    v_old  VARCHAR2(1000);
    v_new  VARCHAR2(1000);
BEGIN
    IF INSERTING THEN
        v_type := 'INSERT';
        v_key  := TO_CHAR(:NEW.ID_FACTURE);
        v_new  := 'MONTANT=' || :NEW.MONTANT_TOTAL ||
                  ', STATUT=' || :NEW.STATUT;
    ELSIF UPDATING THEN
        v_type := 'UPDATE';
        v_key  := TO_CHAR(:NEW.ID_FACTURE);
        v_old  := 'STATUT=' || NVL(:OLD.STATUT, 'NULL');
        v_new  := 'STATUT=' || NVL(:NEW.STATUT, 'NULL');
    ELSE
        v_type := 'DELETE';
        v_key  := TO_CHAR(:OLD.ID_FACTURE);
        v_old  := 'MONTANT=' || :OLD.MONTANT_TOTAL;
    END IF;

    INSERT INTO ELSAHA_ADMIN.JOURNAL_OPERATION
        (ID_JOURNAL, UTILISATEUR, DATE_OPERATION, TYPE_OPERATION,
         NOM_TABLE, CLE_LIGNE, ANCIENNE_VALEUR, NOUVELLE_VALEUR)
    VALUES
        (SEQ_JOURNAL.NEXTVAL, USER, SYSDATE, v_type,
         'FACTURE', v_key, v_old, v_new);
END;
/

-- ============================================================================
-- 3. TRG_AUDIT_MEDICAMENT — UPDATE OF STOCK only
-- ============================================================================
CREATE OR REPLACE TRIGGER TRG_AUDIT_MEDICAMENT
AFTER UPDATE OF STOCK ON ELSAHA_ADMIN.MEDICAMENT
FOR EACH ROW
BEGIN
    INSERT INTO ELSAHA_ADMIN.JOURNAL_OPERATION
        (ID_JOURNAL, UTILISATEUR, DATE_OPERATION, TYPE_OPERATION,
         NOM_TABLE, CLE_LIGNE, ANCIENNE_VALEUR, NOUVELLE_VALEUR)
    VALUES
        (SEQ_JOURNAL.NEXTVAL, USER, SYSDATE, 'UPDATE',
         'MEDICAMENT', TO_CHAR(:OLD.ID_MEDICAMENT),
         'STOCK=' || :OLD.STOCK,
         'STOCK=' || :NEW.STOCK);
END;
/

-- ============================================================================
-- 4. VERIFICATION — 3 triggers ENABLED
-- ============================================================================
PROMPT --- 3 audit triggers expected, all ENABLED ---
SELECT trigger_name, table_name, status
FROM user_triggers
WHERE trigger_name IN ('TRG_AUDIT_PATIENT',
                       'TRG_AUDIT_FACTURE',
                       'TRG_AUDIT_MEDICAMENT')
ORDER BY trigger_name;

-- ============================================================================
-- 5. SMOKE TEST — update a phone and verify the audit entry
-- ============================================================================
PROMPT --- Smoke test: update patient 1 phone and check the journal ---
UPDATE ELSAHA_ADMIN.PATIENT
SET TELEPHONE = '0600099999'
WHERE ID_PATIENT = 1;
COMMIT;
--if this didnt work
SELECT UTILISATEUR, DATE_OPERATION, TYPE_OPERATION, NOM_TABLE,
       CLE_LIGNE, ANCIENNE_VALEUR, NOUVELLE_VALEUR
FROM ELSAHA_ADMIN.JOURNAL_OPERATION
WHERE NOM_TABLE = 'PATIENT'
ORDER BY ID_JOURNAL DESC
FETCH FIRST 3 ROWS ONLY;

--replace with this
SELECT * FROM (
  SELECT UTILISATEUR, DATE_OPERATION, TYPE_OPERATION, NOM_TABLE,
         CLE_LIGNE, ANCIENNE_VALEUR, NOUVELLE_VALEUR
  FROM ELSAHA_ADMIN.JOURNAL_OPERATION
  WHERE NOM_TABLE = 'PATIENT'
  ORDER BY ID_JOURNAL DESC
) WHERE ROWNUM <= 3;

PROMPT (If FETCH FIRST fails on 10g, use a ROWNUM wrapper instead.)

PROMPT --- Restore original phone ---
UPDATE ELSAHA_ADMIN.PATIENT
SET TELEPHONE = '0551100001'
WHERE ID_PATIENT = 1;
COMMIT;

PROMPT ============================================================
PROMPT 62_audit.sql — COMPLETE
PROMPT ============================================================