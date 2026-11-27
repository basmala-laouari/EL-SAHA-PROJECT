-- ============================================================================
-- 01_lot1_classification.sql  (SITE_CENTRAL, ELSAHA_ADMIN)
-- Lot 1 — Data classification matrix
-- Classifies every column into: Personnelle, Medicale, Financiere,
-- Referentielle, Technique
-- ============================================================================

SET LINESIZE 200
SET PAGESIZE 200

PROMPT ============================================================
PROMPT CLASSIFICATION DES DONNEES
PROMPT ============================================================

SELECT table_name, column_name,
       CASE
           -- Identite (personal identity)
           WHEN table_name IN ('PATIENT','MEDECIN') AND column_name IN
                ('NOM','PRENOM','DATE_NAISSANCE','SEXE','ADRESSE','VILLE',
                 'TELEPHONE','EMAIL','NUM_SECURITE_SOC','NUM_ORDRE','PERSONNE_CONTACT','TEL_CONTACT')
                THEN 'Personnelle'

           -- Medicale
           WHEN (table_name = 'PATIENT' AND column_name IN ('ANTECEDENTS','ALLERGIES','GROUPE_SANGUIN'))
             OR (table_name = 'CONSULTATION' AND column_name IN ('DIAGNOSTIC','OBSERVATIONS','MOTIF','TYPE_CONSULTATION'))
             OR (table_name = 'HOSPITALISATION' AND column_name IN ('MOTIF_ENTREE','DIAGNOSTIC_SORTIE'))
             OR (table_name = 'DEMANDE_ANALYSE' AND column_name IN ('RESULTAT','STATUT','DATE_RESULTAT'))
             OR table_name IN ('PRESCRIPTION','ORDONNANCE','ACTE_CONSULTATION','ACTE','ANALYSE','MEDICAMENT')
                THEN 'Medicale'

           -- Financiere
           WHEN table_name IN ('FACTURE','PAIEMENT')
             OR (table_name = 'MEDECIN' AND column_name = 'SALAIRE')
             OR (table_name = 'CONSULTATION' AND column_name = 'MONTANT_HONORAIRE')
             OR (table_name = 'MEDICAMENT' AND column_name IN ('PRIX_UNITAIRE','STOCK','SEUIL_ALERTE'))
             OR (table_name = 'HOSPITALISATION' AND column_name = 'COUT_JOURNALIER')
             OR (table_name = 'ANALYSE' AND column_name = 'PRIX_ANALYSE')
             OR (table_name = 'ACTE' AND column_name = 'COUT_ACTE')
                THEN 'Financiere'

           -- Technique
           WHEN table_name = 'JOURNAL_OPERATION'
                THEN 'Technique'

           -- Referentielle
           ELSE 'Referentielle'
       END AS CATEGORIE
FROM   user_tab_columns
WHERE  table_name NOT IN ('JOURNAL_OPERATION')
ORDER BY
    CASE
        WHEN table_name IN ('CLINIQUE','SERVICE','CHAMBRE','MEDICAMENT','ACTE','ANALYSE') THEN 'Referentielle'
        WHEN table_name = 'JOURNAL_OPERATION' THEN 'Technique'
        ELSE CASE WHEN table_name IN ('PATIENT','MEDECIN') THEN 'Personnelle'
                  WHEN table_name IN ('CONSULTATION','HOSPITALISATION','DEMANDE_ANALYSE','PRESCRIPTION','ORDONNANCE','ACTE_CONSULTATION') THEN 'Medicale'
                  ELSE 'Financiere' END
    END,
    table_name,
    column_name;