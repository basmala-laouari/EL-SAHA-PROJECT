-- ============================================================================
-- 14_migration.sql  (SITE_CENTRAL, ELSAHA_ADMIN)
-- Lot 2 — Migration from relational to object-relational
-- Prerequisites:
--   10_types.sql       (all object types created)
--   11_objtables.sql   (PATIENT_OBJ, MEDECIN_OBJ, ORDONNANCE_OBJ created)
--   32_global_views.sql (DB links LINK_SOINS, LINK_LABO created)
--   31_synonyms_remote.sql (LNK_CENTRAL user + grants on remote tables)
-- Idempotent: DELETEs existing rows before re-inserting
-- ============================================================================

SET SERVEROUTPUT ON

-- ============================================================================
-- 0. CLEANUP — truncate object tables (they are migration artifacts)
-- ============================================================================
DELETE FROM ORDONNANCE_OBJ;
DELETE FROM MEDECIN_OBJ;
DELETE FROM PATIENT_OBJ;
COMMIT;

-- ============================================================================
-- 1. MIGRATE PATIENT → PATIENT_OBJ (local table on CENTRAL)
--    VARCHAR2 address is repackaged as ADRESSE_T
-- ============================================================================
INSERT INTO PATIENT_OBJ
SELECT PATIENT_T(
    p.ID_PATIENT,
    p.NOM,
    p.PRENOM,
    p.DATE_NAISSANCE,
    p.SEXE,
    ADRESSE_T(p.ADRESSE, p.VILLE, NULL, 'Algerie'),
    p.TELEPHONE,
    p.EMAIL,
    p.NUM_SECURITE_SOC,
    p.GROUPE_SANGUIN,
    p.ANTECEDENTS,
    p.ALLERGIES
)
FROM PATIENT p;

COMMIT;

PROMPT --- PATIENT_OBJ count (expected 50) ---
SELECT COUNT(*) AS NB_PATIENT_OBJ FROM PATIENT_OBJ;

-- ============================================================================
-- 2. MIGRATE MEDECIN → MEDECIN_OBJ (local table on CENTRAL)
-- ============================================================================
INSERT INTO MEDECIN_OBJ
SELECT MEDECIN_T(
    m.ID_MEDECIN,
    m.NOM,
    m.PRENOM,
    m.DATE_NAISSANCE,
    m.SEXE,
    ADRESSE_T(m.ADRESSE, m.VILLE, NULL, 'Algerie'),
    m.TELEPHONE,
    m.EMAIL,
    m.NUM_ORDRE,
    m.SPECIALITE,
    m.GRADE,
    m.DATE_RECRUTEMENT,
    m.SALAIRE,
    m.ID_SERVICE
)
FROM MEDECIN m;

COMMIT;

PROMPT --- MEDECIN_OBJ count (expected 15) ---
SELECT COUNT(*) AS NB_MEDECIN_OBJ FROM MEDECIN_OBJ;

-- ============================================================================
-- 3. MIGRATE ORDONNANCE + PRESCRIPTION → ORDONNANCE_OBJ
--    ORDONNANCE lives on SOINS; PRESCRIPTION lives on SOINS;
--    MEDICAMENT lives on LABO. All accessed via DB links.
--    Build the nested LIGNES collection per ordonnance with a PL/SQL cursor.
-- ============================================================================
DECLARE
    v_lignes TAB_LIGNE_ORDONNANCE_T;
BEGIN
    FOR ord IN (
        SELECT o.ID_ORDONNANCE, o.ID_CONSULTATION,
               o.DATE_ORDONNANCE, o.COMMENTAIRE
        FROM ORDONNANCE@LINK_SOINS o
        ORDER BY o.ID_ORDONNANCE
    ) LOOP
        v_lignes := TAB_LIGNE_ORDONNANCE_T();

        FOR lig IN (
            SELECT pr.ID_MEDICAMENT, m.NOM_MEDICAMENT, pr.POSOLOGIE,
                   pr.DUREE_JOURS, pr.QUANTITE, m.PRIX_UNITAIRE
            FROM PRESCRIPTION@LINK_SOINS pr
            JOIN MEDICAMENT@LINK_LABO m ON m.ID_MEDICAMENT = pr.ID_MEDICAMENT
            WHERE pr.ID_ORDONNANCE = ord.ID_ORDONNANCE
        ) LOOP
            v_lignes.EXTEND;
            v_lignes(v_lignes.COUNT) := LIGNE_ORDONNANCE_T(
                lig.ID_MEDICAMENT,
                lig.NOM_MEDICAMENT,
                lig.POSOLOGIE,
                lig.DUREE_JOURS,
                lig.QUANTITE,
                lig.PRIX_UNITAIRE
            );
        END LOOP;

        INSERT INTO ORDONNANCE_OBJ VALUES (
            ORDONNANCE_T(
                ord.ID_ORDONNANCE,
                ord.ID_CONSULTATION,
                ord.DATE_ORDONNANCE,
                ord.COMMENTAIRE,
                v_lignes
            )
        );
    END LOOP;
    COMMIT;
END;
/

PROMPT --- ORDONNANCE_OBJ count (expected 50) ---
SELECT COUNT(*) AS NB_ORDONNANCE_OBJ FROM ORDONNANCE_OBJ;

PROMPT --- Total prescription lines migrated (expected 109) ---
SELECT SUM(CARDINALITY(LIGNES)) AS TOTAL_LIGNES FROM ORDONNANCE_OBJ;

-- ============================================================================
-- 4. FULL VERIFICATION (source vs object, must match)
-- ============================================================================

PROMPT ============================================================
PROMPT MIGRATION VERIFICATION — all pairs must match
PROMPT ============================================================

SELECT 'PATIENT' AS TABLE_NAME,
       (SELECT COUNT(*) FROM PATIENT)      AS RELATIONAL,
       (SELECT COUNT(*) FROM PATIENT_OBJ)  AS OBJECT
FROM DUAL
UNION ALL
SELECT 'MEDECIN',
       (SELECT COUNT(*) FROM MEDECIN),
       (SELECT COUNT(*) FROM MEDECIN_OBJ)
FROM DUAL
UNION ALL
SELECT 'ORDONNANCE',
       (SELECT COUNT(*) FROM ORDONNANCE@LINK_SOINS),
       (SELECT COUNT(*) FROM ORDONNANCE_OBJ)
FROM DUAL
UNION ALL
SELECT 'PRESCRIPTION_LINES',
       (SELECT COUNT(*) FROM PRESCRIPTION@LINK_SOINS),
       (SELECT SUM(CARDINALITY(LIGNES)) FROM ORDONNANCE_OBJ)
FROM DUAL;

PROMPT ============================================================
PROMPT Expected:
PROMPT   PATIENT              : 50 = 50
PROMPT   MEDECIN              : 15 = 15
PROMPT   ORDONNANCE           : 50 = 50
PROMPT   PRESCRIPTION_LINES   : 109 = 109
PROMPT ============================================================