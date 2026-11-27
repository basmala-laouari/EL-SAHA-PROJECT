-- ============================================================================
-- 61_views_masked.sql  (SITE_CENTRAL, ELSAHA_ADMIN)
-- Lot 6 — Masking views for sensitive columns
-- ============================================================================
-- Note: cross-site views use the _DIST synonyms from Lot 4 (CONSULT_DIST,
-- RDV_DIST, ORDO_DIST, PRESC_DIST, MEDICAMENT_DIST) because the local
-- tables (CONSULTATION, RENDEZ_VOUS, ORDONNANCE, PRESCRIPTION, MEDICAMENT)
-- are empty on CENTRAL after fragmentation.
-- ============================================================================

SET SERVEROUTPUT ON

-- ============================================================================
-- 1. V_SECR_PATIENT — hides medical data from Secrétariat
-- ============================================================================
CREATE OR REPLACE VIEW V_SECR_PATIENT AS
SELECT
    ID_PATIENT, NOM, PRENOM, DATE_NAISSANCE, SEXE,
    ADRESSE, VILLE, TELEPHONE, EMAIL, NUM_SECURITE_SOC,
    PERSONNE_CONTACT, TEL_CONTACT, DATE_CREATION
FROM ELSAHA_ADMIN.PATIENT;

GRANT SELECT ON ELSAHA_ADMIN.V_SECR_PATIENT TO ROLE_SECRETARIAT;

-- ============================================================================
-- 2. V_SECR_RENDEZ_VOUS — appointments via RDV_DIST (SOINS)
-- ============================================================================
CREATE OR REPLACE VIEW V_SECR_RENDEZ_VOUS AS
SELECT r.ID_RDV, r.ID_PATIENT, r.ID_MEDECIN,
       r.DATE_RDV, r.HEURE_RDV, r.MOTIF, r.STATUT
FROM ELSAHA_ADMIN.RDV_DIST r;

GRANT SELECT ON ELSAHA_ADMIN.V_SECR_RENDEZ_VOUS TO ROLE_SECRETARIAT;

-- ============================================================================
-- 3. V_FACT_CONSULTATION — hides diagnostic from Facturation
-- ============================================================================
CREATE OR REPLACE VIEW V_FACT_CONSULTATION AS
SELECT
    ID_CONSULTATION, ID_PATIENT, ID_MEDECIN,
    DATE_CONSULTATION, HEURE_CONSULTATION, DUREE_MINUTES,
    TYPE_CONSULTATION, MONTANT_HONORAIRE
FROM ELSAHA_ADMIN.CONSULTATION;

GRANT SELECT ON ELSAHA_ADMIN.V_FACT_CONSULTATION TO ROLE_FACTURATION;

-- ============================================================================
-- 4. V_ANALYSTE_SERVICE_STATS — aggregated stats only (uses CONSULT_DIST)
-- ============================================================================
CREATE OR REPLACE VIEW V_ANALYSTE_SERVICE_STATS AS
SELECT
    s.NOM_SERVICE,
    COUNT(c.ID_CONSULTATION)             AS NB_CONSULTATIONS,
    ROUND(AVG(c.DUREE_MINUTES), 1)       AS DUREE_MOY,
    ROUND(AVG(c.MONTANT_HONORAIRE), 0)   AS HONORAIRE_MOY
FROM ELSAHA_ADMIN.CONSULT_DIST c
JOIN ELSAHA_ADMIN.MEDECIN m ON m.ID_MEDECIN = c.ID_MEDECIN
JOIN ELSAHA_ADMIN.SERVICE s ON s.ID_SERVICE = m.ID_SERVICE
GROUP BY s.NOM_SERVICE;

GRANT SELECT ON ELSAHA_ADMIN.V_ANALYSTE_SERVICE_STATS TO ROLE_ANALYSTE_RO;

-- ============================================================================
-- 5. V_MED_PATIENT — full patient for Médecin
-- ============================================================================
CREATE OR REPLACE VIEW V_MED_PATIENT AS
SELECT
    ID_PATIENT, NOM, PRENOM, DATE_NAISSANCE, SEXE,
    ADRESSE, VILLE, TELEPHONE, EMAIL, NUM_SECURITE_SOC,
    GROUPE_SANGUIN, ANTECEDENTS, ALLERGIES,
    PERSONNE_CONTACT, TEL_CONTACT
FROM ELSAHA_ADMIN.PATIENT;

GRANT SELECT ON ELSAHA_ADMIN.V_MED_PATIENT TO ROLE_MEDECIN;

-- ============================================================================
-- 6. V_MED_MEDECIN_PUBLIC — hides salary from Médecin
-- ============================================================================
CREATE OR REPLACE VIEW V_MED_MEDECIN_PUBLIC AS
SELECT
    ID_MEDECIN, NOM, PRENOM, SPECIALITE, GRADE, ID_SERVICE, ACTIF
FROM ELSAHA_ADMIN.MEDECIN;

GRANT SELECT ON ELSAHA_ADMIN.V_MED_MEDECIN_PUBLIC TO ROLE_MEDECIN;

-- ============================================================================
-- 7. V_PHARM_PRESCRIPTION — hides patient identity from Pharmacie
--    Uses ORDO_DIST, PRESC_DIST, MEDICAMENT_DIST (cross-site)
-- ============================================================================
CREATE OR REPLACE VIEW V_PHARM_PRESCRIPTION AS
SELECT
    o.ID_ORDONNANCE, o.ID_CONSULTATION,
    p.ID_MEDICAMENT, m.NOM_MEDICAMENT,
    p.POSOLOGIE, p.DUREE_JOURS, p.QUANTITE
FROM ELSAHA_ADMIN.ORDO_DIST  o
JOIN ELSAHA_ADMIN.PRESC_DIST p ON p.ID_ORDONNANCE = o.ID_ORDONNANCE
JOIN ELSAHA_ADMIN.MEDICAMENT_DIST m ON m.ID_MEDICAMENT = p.ID_MEDICAMENT;

GRANT SELECT ON ELSAHA_ADMIN.V_PHARM_PRESCRIPTION TO ROLE_PHARMACIE;

-- ============================================================================
-- 8. VERIFICATION
-- ============================================================================
PROMPT --- 7 masking views expected ---
SELECT view_name
FROM user_views
WHERE view_name IN (
    'V_SECR_PATIENT', 'V_SECR_RENDEZ_VOUS', 'V_FACT_CONSULTATION',
    'V_ANALYSTE_SERVICE_STATS', 'V_MED_PATIENT',
    'V_MED_MEDECIN_PUBLIC', 'V_PHARM_PRESCRIPTION'
)
ORDER BY view_name;

PROMPT --- View-to-role grants ---
SELECT grantee, table_name
FROM all_tab_privs
WHERE grantee LIKE 'ROLE_%' AND table_name LIKE 'V_%'
ORDER BY grantee, table_name;

PROMPT ============================================================
PROMPT 61_views_masked.sql — COMPLETE
PROMPT ============================================================