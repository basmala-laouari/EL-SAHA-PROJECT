SELECT CATEGORIE, COUNT(*) AS NB_COLONNES
FROM (
  SELECT table_name, column_name,
         CASE
             WHEN table_name IN ('PATIENT','MEDECIN') AND column_name IN
                  ('NOM','PRENOM','DATE_NAISSANCE','SEXE','ADRESSE','VILLE',
                   'TELEPHONE','EMAIL','NUM_SECURITE_SOC','NUM_ORDRE','PERSONNE_CONTACT','TEL_CONTACT')
                  THEN 'Personnelle'
             WHEN (table_name = 'PATIENT' AND column_name IN ('ANTECEDENTS','ALLERGIES','GROUPE_SANGUIN'))
               OR (table_name = 'CONSULTATION' AND column_name IN ('DIAGNOSTIC','OBSERVATIONS','MOTIF','TYPE_CONSULTATION'))
               OR (table_name = 'HOSPITALISATION' AND column_name IN ('MOTIF_ENTREE','DIAGNOSTIC_SORTIE'))
               OR (table_name = 'DEMANDE_ANALYSE' AND column_name IN ('RESULTAT','STATUT','DATE_RESULTAT'))
               OR table_name IN ('PRESCRIPTION','ORDONNANCE','ACTE_CONSULTATION','ACTE','ANALYSE','MEDICAMENT')
                  THEN 'Medicale'
             WHEN table_name IN ('FACTURE','PAIEMENT')
               OR (table_name = 'MEDECIN' AND column_name = 'SALAIRE')
               OR (table_name = 'CONSULTATION' AND column_name = 'MONTANT_HONORAIRE')
               OR (table_name = 'MEDICAMENT' AND column_name IN ('PRIX_UNITAIRE','STOCK','SEUIL_ALERTE'))
               OR (table_name = 'HOSPITALISATION' AND column_name = 'COUT_JOURNALIER')
               OR (table_name = 'ANALYSE' AND column_name = 'PRIX_ANALYSE')
               OR (table_name = 'ACTE' AND column_name = 'COUT_ACTE')
                  THEN 'Financiere'
             WHEN table_name = 'JOURNAL_OPERATION' THEN 'Technique'
             ELSE 'Referentielle'
         END AS CATEGORIE
  FROM user_tab_columns
)
GROUP BY CATEGORIE
ORDER BY CATEGORIE;
s