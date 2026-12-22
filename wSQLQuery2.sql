--Vérifier les tables créées
USE PharmaDW;
GO

SELECT TABLE_SCHEMA, TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA = 'stg';
--Compter les lignes de chaque table
SELECT 'DISPENSATION' AS nom_table,
       COUNT(*) AS nombre_lignes
FROM stg.DISPENSATION

UNION ALL

SELECT 'MEDICAMENT', COUNT(*)
FROM stg.MEDICAMENT

UNION ALL

SELECT 'SERVICE', COUNT(*)
FROM stg.SERVICE

UNION ALL

SELECT 'FOURNISSEUR', COUNT(*)
FROM stg.FOURNISSEUR

UNION ALL

SELECT 'CHANGEMENT_MEDICAMENT',
       COUNT(*)
FROM stg.CHANGEMENT_MEDICAMENT;
--Examiner les données de chaque table
  --A. Les dispensations
  SELECT TOP (20) *
FROM stg.DISPENSATION;
  --B. Les médicaments
  SELECT *
FROM stg.MEDICAMENT;
  --C. Les services
  SELECT *
FROM stg.SERVICE;
  --D. Les fournisseurs
  SELECT *
FROM stg.FOURNISSEUR;
  --E. Les changements de médicaments
  SELECT *
FROM stg.CHANGEMENT_MEDICAMENT;
--Vérifier les identifiants en double
SELECT
    COUNT(*) AS nb_lignes,
    COUNT(DISTINCT num_ligne) AS nb_identifiants
FROM stg.DISPENSATION;
  --Pour connaitre les identifiants répété
    SELECT
    num_ligne,
    COUNT(*) AS nombre
FROM stg.DISPENSATION
GROUP BY num_ligne
HAVING COUNT(*) > 1;
--Vérifier les médicaments inconnus
SELECT
    d.code_medicament,
    COUNT(*) AS nombre_lignes
FROM stg.DISPENSATION d
LEFT JOIN stg.MEDICAMENT m
    ON d.code_medicament = m.code_medicament
WHERE m.code_medicament IS NULL
GROUP BY d.code_medicament;
--Vérifier les services inconnus
SELECT
    d.code_service,
    COUNT(*) AS nombre_lignes
FROM stg.DISPENSATION d
LEFT JOIN stg.SERVICE s
    ON d.code_service = s.code_service
WHERE s.code_service IS NULL
GROUP BY d.code_service;
--Vérifier les fournisseurs inconnus
SELECT
    d.code_fournisseur,
    COUNT(*) AS nombre_lignes
FROM stg.DISPENSATION d
LEFT JOIN stg.FOURNISSEUR f
    ON d.code_fournisseur = f.code_fournisseur
WHERE f.code_fournisseur IS NULL
GROUP BY d.code_fournisseur;
--Vérification des quantités
SELECT
    MIN(quantite) AS quantite_min,
    MAX(quantite) AS quantite_max,
    AVG(quantite) AS quantite_moyenne
FROM stg.DISPENSATION;
--Vérification des prix
SELECT
    MIN(prix_unitaire) AS prix_min,
    MAX(prix_unitaire) AS prix_max,
    AVG(prix_unitaire) AS prix_moyen
FROM stg.DISPENSATION;
--Recherche des valeurs anormales
SELECT *
FROM stg.DISPENSATION
WHERE quantite <= 0
   OR prix_unitaire < 0;
--Vérifier le nombre total de doublons
SELECT
    COUNT(*) AS nombre_identifiants_en_double
FROM (
    SELECT num_ligne
    FROM stg.DISPENSATION
    GROUP BY num_ligne
    HAVING COUNT(*) > 1
) AS doublons;
--la liste complète des identifiants répétés.
SELECT
    num_ligne,
    COUNT(*) AS nombre
FROM stg.DISPENSATION
GROUP BY num_ligne
HAVING COUNT(*) > 1
ORDER BY num_ligne;
--Examiner les lignes en double
SELECT *
FROM stg.DISPENSATION
WHERE num_ligne = 'D24-000069';
--Vérifier si les 20 doublons sont tous identiques
SELECT
    num_ligne,
    date_dispensation,
    code_medicament,
    code_service,
    code_fournisseur,
    quantite,
    prix_unitaire,
    COUNT(*) AS nombre
FROM stg.DISPENSATION
GROUP BY
    num_ligne,
    date_dispensation,
    code_medicament,
    code_service,
    code_fournisseur,
    quantite,
    prix_unitaire
HAVING COUNT(*) > 1;