-- ============================================================================
-- 10_types.sql  (SITE_CENTRAL, ELSAHA_ADMIN)
-- Lot 2 — Object-relational types
-- Idempotent: drops types before recreating (in dependency order)
-- ============================================================================

SET SERVEROUTPUT ON

-- ============================================================================
-- 0. CLEANUP — in reverse dependency order
-- ============================================================================
BEGIN EXECUTE IMMEDIATE 'DROP TABLE ORDONNANCE_OBJ PURGE'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP TABLE MEDECIN_OBJ PURGE'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP TABLE PATIENT_OBJ PURGE'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP TYPE ORDONNANCE_T FORCE'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP TYPE TAB_LIGNE_ORDONNANCE_T FORCE'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP TYPE LIGNE_ORDONNANCE_T FORCE'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP TYPE MEDECIN_T FORCE'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP TYPE PATIENT_T FORCE'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP TYPE PERSONNE_T FORCE'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP TYPE ADRESSE_T FORCE'; EXCEPTION WHEN OTHERS THEN NULL; END;
/

-- ============================================================================
-- 1. ADRESSE_T — complex value type for address
-- ============================================================================
CREATE OR REPLACE TYPE ADRESSE_T AS OBJECT (
    RUE         VARCHAR2(150),
    VILLE       VARCHAR2(40),
    CODE_POSTAL VARCHAR2(10),
    PAYS        VARCHAR2(40)
);
/

-- ============================================================================
-- 2. PERSONNE_T — base type (NOT INSTANTIABLE, NOT FINAL)
--    Method: describe() — inherited by subtypes
-- ============================================================================
CREATE OR REPLACE TYPE PERSONNE_T AS OBJECT (
    ID_PERSONNE    NUMBER(6),
    NOM            VARCHAR2(50),
    PRENOM         VARCHAR2(50),
    DATE_NAISSANCE DATE,
    SEXE           CHAR(1),
    ADRESSE        ADRESSE_T,
    TELEPHONE      VARCHAR2(20),
    EMAIL          VARCHAR2(100),

    MEMBER FUNCTION describe RETURN VARCHAR2
) NOT INSTANTIABLE NOT FINAL;
/

CREATE OR REPLACE TYPE BODY PERSONNE_T AS
    MEMBER FUNCTION describe RETURN VARCHAR2 IS
    BEGIN
        RETURN UPPER(NOM) || ' ' || PRENOM ||
               ' (ne(e) le ' || TO_CHAR(DATE_NAISSANCE, 'DD/MM/YYYY') || ')';
    END;
END;
/

-- ============================================================================
-- 3. PATIENT_T — subtype of PERSONNE_T
--    Methods: age(), display()
-- ============================================================================
CREATE OR REPLACE TYPE PATIENT_T UNDER PERSONNE_T (
    NUM_SECURITE_SOC VARCHAR2(30),
    GROUPE_SANGUIN   VARCHAR2(3),
    ANTECEDENTS      VARCHAR2(500),
    ALLERGIES        VARCHAR2(500),

    MEMBER FUNCTION age RETURN NUMBER,
    MEMBER FUNCTION display RETURN VARCHAR2
);
/

CREATE OR REPLACE TYPE BODY PATIENT_T AS
    MEMBER FUNCTION age RETURN NUMBER IS
    BEGIN
        RETURN TRUNC(MONTHS_BETWEEN(SYSDATE, DATE_NAISSANCE) / 12);
    END;

    MEMBER FUNCTION display RETURN VARCHAR2 IS
    BEGIN
        RETURN SELF.describe() || ' [Patient, ' || SELF.age() || ' ans]';
    END;
END;
/

-- ============================================================================
-- 4. MEDECIN_T — subtype of PERSONNE_T
-- ============================================================================
CREATE OR REPLACE TYPE MEDECIN_T UNDER PERSONNE_T (
    NUM_ORDRE        VARCHAR2(30),
    SPECIALITE       VARCHAR2(60),
    GRADE            VARCHAR2(25),
    DATE_RECRUTEMENT DATE,
    SALAIRE          NUMBER(10,2),
    ID_SERVICE       NUMBER(4)
);
/

-- ============================================================================
-- 5. LIGNE_ORDONNANCE_T + TAB_LIGNE_ORDONNANCE_T (nested table collection)
-- ============================================================================
CREATE OR REPLACE TYPE LIGNE_ORDONNANCE_T AS OBJECT (
    ID_MEDICAMENT  NUMBER(6),
    NOM_MEDICAMENT VARCHAR2(100),
    POSOLOGIE      VARCHAR2(150),
    DUREE_JOURS    NUMBER(4),
    QUANTITE       NUMBER(5),
    PRIX_UNITAIRE  NUMBER(10,2)
);
/

CREATE OR REPLACE TYPE TAB_LIGNE_ORDONNANCE_T AS TABLE OF LIGNE_ORDONNANCE_T;
/

-- ============================================================================
-- 6. ORDONNANCE_T — object type with a nested collection + method total_cost()
-- ============================================================================
CREATE OR REPLACE TYPE ORDONNANCE_T AS OBJECT (
    ID_ORDONNANCE   NUMBER(8),
    ID_CONSULTATION NUMBER(8),
    DATE_ORDONNANCE DATE,
    COMMENTAIRE     VARCHAR2(500),
    LIGNES          TAB_LIGNE_ORDONNANCE_T,

    MEMBER FUNCTION total_cost RETURN NUMBER
);
/

CREATE OR REPLACE TYPE BODY ORDONNANCE_T AS
    MEMBER FUNCTION total_cost RETURN NUMBER IS
        v_total NUMBER := 0;
    BEGIN
        IF LIGNES IS NOT NULL AND LIGNES.COUNT > 0 THEN
            FOR i IN LIGNES.FIRST .. LIGNES.LAST LOOP
                v_total := v_total
                         + NVL(LIGNES(i).QUANTITE, 0) * NVL(LIGNES(i).PRIX_UNITAIRE, 0);
            END LOOP;
        END IF;
        RETURN v_total;
    END;
END;
/

PROMPT ============================================================
PROMPT Types created successfully.
PROMPT Verify:
PROMPT   SELECT type_name FROM user_types WHERE type_name LIKE '%_T' ORDER BY 1;
PROMPT Expected: 7 types (ADRESSE_T, LIGNE_ORDONNANCE_T, MEDECIN_T,
PROMPT   ORDONNANCE_T, PATIENT_T, PERSONNE_T, TAB_LIGNE_ORDONNANCE_T)
PROMPT ============================================================