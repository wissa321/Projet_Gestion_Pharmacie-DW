/* =====================================================================
   M357 · Projet · Sujet S3 — Pharmacie hospitalière de la Clinique Ennour
   Script 02 : alimentation de l'entrepôt en étoile (staging stg -> dbo)
   Prérequis : script 01_PharmaDW_donnees.sql exécuté.
   Le script se relance d'un seul tenant (F5) et reste juste si la
   staging area change (doublons, codes inconnus, référentiel modifié).

   GRAIN : une ligne de la table de faits FAIT_DISPENSATION = une ligne
   de dispensation (un médicament délivré à un service, un jour donné),
   identifiée par stg.DISPENSATIONs.num_ligne.
   ===================================================================== */
USE PharmaDW;
GO

/* ---------- Bloc 0 · Profilage : regarder les données avant de modéliser ---------- */
-- 0a. Chaque identifiant est-il unique ?
SELECT COUNT(*)                        AS nb_lignes,
       COUNT(DISTINCT num_ligne)       AS nb_identifiants,
       COUNT(*) - COUNT(DISTINCT num_ligne) AS lignes_en_trop
FROM   stg.DISPENSATION;

-- 0b. Chaque code de l'extrait existe-t-il dans son référentiel ? (une requête par colonne de code)
SELECT s.code_medicament, COUNT(*) AS nb_lignes
FROM   stg.DISPENSATION s
LEFT JOIN stg.MEDICAMENT r ON r.code_medicament = s.code_medicament
WHERE  r.code_medicament IS NULL
GROUP BY s.code_medicament;

SELECT s.code_service, COUNT(*) AS nb_lignes
FROM   stg.DISPENSATION s
LEFT JOIN stg.SERVICE r ON r.code_service = s.code_service
WHERE  r.code_service IS NULL
GROUP BY s.code_service;

SELECT s.code_fournisseur, COUNT(*) AS nb_lignes
FROM   stg.DISPENSATION s
LEFT JOIN stg.FOURNISSEUR r ON r.code_fournisseur = s.code_fournisseur
WHERE  r.code_fournisseur IS NULL
GROUP BY s.code_fournisseur;

-- 0c. Les valeurs des mesures sont-elles plausibles ? (une ligne par mesure)
SELECT N'quantite' AS mesure, MIN(quantite) AS minimum, MAX(quantite) AS maximum, AVG(CAST(quantite AS DECIMAL(12,4))) AS moyenne
FROM   stg.DISPENSATION
UNION ALL
SELECT N'prix_unitaire', MIN(prix_unitaire), MAX(prix_unitaire), AVG(prix_unitaire)
FROM   stg.DISPENSATION;
GO

/* ---------- Bloc 1 · Créer le modèle en étoile (schéma dbo) ---------- */
USE PharmaDW;
GO

-- Suppression des anciennes tables
DROP TABLE IF EXISTS dbo.FAIT_DISPENSATION;
DROP TABLE IF EXISTS dbo.DIM_MEDICAMENT;
DROP TABLE IF EXISTS dbo.DIM_SERVICE;
DROP TABLE IF EXISTS dbo.DIM_FOURNISSEUR;
DROP TABLE IF EXISTS dbo.DIM_DATE;
GO

-- Dimension médicament
CREATE TABLE dbo.DIM_MEDICAMENT (
    cle_medicament INT IDENTITY(1,1) PRIMARY KEY,
    code_medicament VARCHAR(6) NOT NULL,
    libelle NVARCHAR(60),
    classe NVARCHAR(30),
    forme NVARCHAR(20),
    statut_livret NVARCHAR(20)
);

-- Dimension service
CREATE TABLE dbo.DIM_SERVICE (
    cle_service INT IDENTITY(1,1) PRIMARY KEY,
    code_service VARCHAR(6) NOT NULL,
    libelle NVARCHAR(40),
    pole NVARCHAR(30)
);

-- Dimension fournisseur
CREATE TABLE dbo.DIM_FOURNISSEUR (
    cle_fournisseur INT IDENTITY(1,1) PRIMARY KEY,
    code_fournisseur VARCHAR(6) NOT NULL,
    nom NVARCHAR(60),
    ville NVARCHAR(30)
);

-- Dimension date
CREATE TABLE dbo.DIM_DATE (
    cle_date INT PRIMARY KEY,
    date_complete DATE NOT NULL,
    jour INT NOT NULL,
    mois INT NOT NULL,
    libelle_mois NVARCHAR(20) NOT NULL,
    trimestre INT NOT NULL,
    annee INT NOT NULL,
    num_jour_semaine INT NOT NULL,
    jour_semaine NVARCHAR(20) NOT NULL,
    est_week_end BIT NOT NULL
);

-- Table de faits
CREATE TABLE dbo.FAIT_DISPENSATION (
    num_ligne VARCHAR(12) PRIMARY KEY,
    cle_date INT NOT NULL,
    cle_medicament INT NOT NULL,
    cle_service INT NOT NULL,
    cle_fournisseur INT NOT NULL,
    quantite INT NOT NULL,
    prix_unitaire DECIMAL(8,2) NOT NULL,
    montant_mad DECIMAL(12,2) NOT NULL,

    FOREIGN KEY (cle_date)
        REFERENCES dbo.DIM_DATE(cle_date),

    FOREIGN KEY (cle_medicament)
        REFERENCES dbo.DIM_MEDICAMENT(cle_medicament),

    FOREIGN KEY (cle_service)
        REFERENCES dbo.DIM_SERVICE(cle_service),

    FOREIGN KEY (cle_fournisseur)
        REFERENCES dbo.DIM_FOURNISSEUR(cle_fournisseur)
);
GO

/* ---------- Bloc 2 · DIM_DATE, générée : FOURNI, ne rien changer ---------- */
-- Une ligne par jour du 2024-01-01 au 2025-12-31 : 731 lignes.
DELETE FROM dbo.FAIT_DISPENSATION;
DELETE FROM dbo.DIM_DATE;
SET LANGUAGE French;   -- noms des jours et des mois en français
WITH nombres AS (
    SELECT TOP (731) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 1 AS i
    FROM   sys.all_objects a CROSS JOIN sys.all_objects b
),
jours AS (
    SELECT DATEADD(DAY, i, CAST('2024-01-01' AS DATE)) AS d FROM nombres
)
INSERT INTO dbo.DIM_DATE (cle_date, date_complete, jour, mois, libelle_mois, trimestre,
                          annee, num_jour_semaine, jour_semaine, est_week_end)
SELECT CONVERT(INT, CONVERT(CHAR(8), d, 112)),           -- 2025-03-14 -> 20250314
       d, DAY(d), MONTH(d), DATENAME(MONTH, d), DATEPART(QUARTER, d), YEAR(d),
       DATEDIFF(DAY, '19000101', d) % 7 + 1,              -- le 1900-01-01 était un lundi
       DATENAME(WEEKDAY, d),
       CASE WHEN DATEDIFF(DAY, '19000101', d) % 7 >= 5 THEN 1 ELSE 0 END
FROM   jours;
GO

/* ---------- Bloc 3 · Les dimensions, avec leur membre « Inconnu » (clé -1) ---------- */
-- Le membre -1 reçoit les faits dont le code est absent du référentiel : aucune ligne perdue.
-- ROW_NUMBER() : si un référentiel contient un code deux fois, on ne garde qu'une ligne
-- (sinon la jointure du bloc 4 dupliquerait les faits).
DELETE FROM dbo.FAIT_DISPENSATION;

-- 3a. DIM_MEDICAMENT
DELETE FROM dbo.FAIT_DISPENSATION;
DELETE FROM dbo.DIM_MEDICAMENT;

SET IDENTITY_INSERT dbo.DIM_MEDICAMENT ON;

INSERT INTO dbo.DIM_MEDICAMENT
(cle_medicament, code_medicament, libelle,
 classe, forme, statut_livret)
VALUES
(-1, '?', 'Inconnu', 'Inconnu', 'Inconnu', 'Inconnu');

SET IDENTITY_INSERT dbo.DIM_MEDICAMENT OFF;

INSERT INTO dbo.DIM_MEDICAMENT
(code_medicament, libelle, classe, forme, statut_livret)
SELECT DISTINCT
    code_medicament,
    libelle,
    classe,
    forme,
    statut_livret
FROM stg.MEDICAMENT;

-- 3b. DIM_SERVICE
DELETE FROM dbo.DIM_SERVICE;

SET IDENTITY_INSERT dbo.DIM_SERVICE ON;

INSERT INTO dbo.DIM_SERVICE
(cle_service, code_service, libelle, pole)
VALUES
(-1, '?', 'Inconnu', 'Inconnu');

SET IDENTITY_INSERT dbo.DIM_SERVICE OFF;

INSERT INTO dbo.DIM_SERVICE
(code_service, libelle, pole)
SELECT DISTINCT
    code_service,
    libelle,
    pole
FROM stg.SERVICE;
-- 3c. DIM_FOURNISSEUR
DELETE FROM dbo.DIM_FOURNISSEUR;

SET IDENTITY_INSERT dbo.DIM_FOURNISSEUR ON;

INSERT INTO dbo.DIM_FOURNISSEUR
(cle_fournisseur, code_fournisseur, nom, ville)
VALUES
(-1, '?', 'Inconnu', 'Inconnu');

SET IDENTITY_INSERT dbo.DIM_FOURNISSEUR OFF;

INSERT INTO dbo.DIM_FOURNISSEUR
(code_fournisseur, nom, ville)
SELECT DISTINCT
    code_fournisseur,
    nom,
    ville
FROM stg.FOURNISSEUR;

/* ---------- Bloc 4 · La table de faits ---------- */
-- Règle 1 (aucun fait compté deux fois) : ROW_NUMBER() par num_ligne, on garde la 1re.
-- Règle 2 (aucun fait perdu)            : LEFT JOIN + COALESCE(..., -1) sur chaque dimension.
-- Règle 3 (calcul)                      : montant_mad = quantite x prix_unitaire.
DELETE FROM dbo.FAIT_DISPENSATION;
GO

WITH source AS (
    SELECT DISTINCT *
    FROM stg.DISPENSATION
)

INSERT INTO dbo.FAIT_DISPENSATION
(
    num_ligne,
    cle_date,
    cle_medicament,
    cle_service,
    cle_fournisseur,
    quantite,
    prix_unitaire,
    montant_mad
)

SELECT
    s.num_ligne,

    CONVERT(INT, CONVERT(CHAR(8),
        s.date_dispensation, 112)),

    COALESCE(m.cle_medicament, -1),

    COALESCE(se.cle_service, -1),

    COALESCE(f.cle_fournisseur, -1),

    s.quantite,

    s.prix_unitaire,

    CAST(
        s.quantite * s.prix_unitaire
        AS DECIMAL(12,2)
    )

FROM source s

LEFT JOIN dbo.DIM_MEDICAMENT m
    ON s.code_medicament = m.code_medicament

LEFT JOIN dbo.DIM_SERVICE se
    ON s.code_service = se.code_service

LEFT JOIN dbo.DIM_FOURNISSEUR f
    ON s.code_fournisseur = f.code_fournisseur;
GO
/* ---------- Bloc 5 · Contrôles : partie B de la fiche de preuves ---------- */
-- 5a. Identifiants présents plusieurs fois dans l'extrait
SELECT num_ligne, COUNT(*) AS nb
FROM   stg.DISPENSATION
GROUP BY num_ligne
HAVING COUNT(*) > 1;

-- 5b. Faits rattachés au membre « Inconnu » (une colonne par dimension)
SELECT SUM(CASE WHEN cle_medicament  = -1 THEN 1 ELSE 0 END) AS inconnus_medicament,
       SUM(CASE WHEN cle_service     = -1 THEN 1 ELSE 0 END) AS inconnus_service,
       SUM(CASE WHEN cle_fournisseur = -1 THEN 1 ELSE 0 END) AS inconnus_fournisseur
FROM   dbo.FAIT_DISPENSATION;

-- 5c. Total de contrôle : les deux lignes doivent être identiques
SELECT N'Staging (sans doublon)' AS source, COUNT(*) AS nb_lignes, SUM(s.quantite * s.prix_unitaire) AS total_montant_mad
FROM  (SELECT x.*, ROW_NUMBER() OVER (PARTITION BY x.num_ligne
                                      ORDER BY x.date_dispensation, x.code_medicament, x.code_service,
                                               x.code_fournisseur, x.quantite, x.prix_unitaire) AS rn
       FROM stg.DISPENSATION x) s
WHERE  s.rn = 1
UNION ALL
SELECT N'Entrepôt', COUNT(*), SUM(montant_mad) FROM dbo.FAIT_DISPENSATION;

-- 5d. Cardinalité des tables de l'entrepôt
SELECT N'DIM_DATE' AS table_dw, COUNT(*) AS nb_lignes FROM dbo.DIM_DATE
UNION ALL SELECT N'DIM_MEDICAMENT',  COUNT(*) FROM dbo.DIM_MEDICAMENT
UNION ALL SELECT N'DIM_SERVICE',     COUNT(*) FROM dbo.DIM_SERVICE
UNION ALL SELECT N'DIM_FOURNISSEUR', COUNT(*) FROM dbo.DIM_FOURNISSEUR
UNION ALL SELECT N'FAIT_DISPENSATION', COUNT(*) FROM dbo.FAIT_DISPENSATION;
GO

/* ---------- Bloc 6 · Requêtes de vérification des réponses (à comparer à Power BI) ---------- */
-- Q1 : coût par année et par mois
SELECT d.annee, d.mois, d.libelle_mois, SUM(f.montant_mad) AS cout_mad
FROM   dbo.FAIT_DISPENSATION f JOIN dbo.DIM_DATE d ON d.cle_date = f.cle_date
GROUP BY d.annee, d.mois, d.libelle_mois ORDER BY d.annee, d.mois;

-- Q2 : coût par service et part des antibiotiques
SELECT s.libelle AS service, SUM(f.montant_mad) AS cout_mad,
       SUM(CASE WHEN m.classe = N'Antibiotique' THEN f.montant_mad ELSE 0 END) AS cout_antibio,
       CAST(100.0 * SUM(CASE WHEN m.classe = N'Antibiotique' THEN f.montant_mad ELSE 0 END)
            / NULLIF(SUM(f.montant_mad), 0) AS DECIMAL(5,2)) AS part_antibio_pct
FROM   dbo.FAIT_DISPENSATION f
JOIN   dbo.DIM_SERVICE s     ON s.cle_service = f.cle_service
JOIN   dbo.DIM_MEDICAMENT m  ON m.cle_medicament = f.cle_medicament
GROUP BY s.libelle ORDER BY cout_mad DESC;

-- Q3 : cinq médicaments les plus coûteux
SELECT TOP (5) m.libelle, SUM(f.montant_mad) AS cout_mad
FROM   dbo.FAIT_DISPENSATION f JOIN dbo.DIM_MEDICAMENT m ON m.cle_medicament = f.cle_medicament
GROUP BY m.libelle ORDER BY cout_mad DESC;

-- Q4 : ceftriaxone, quantité par trimestre
SELECT d.annee, d.trimestre, SUM(f.quantite) AS quantite
FROM   dbo.FAIT_DISPENSATION f
JOIN   dbo.DIM_DATE d ON d.cle_date = f.cle_date
JOIN   dbo.DIM_MEDICAMENT m ON m.cle_medicament = f.cle_medicament
WHERE  m.code_medicament = 'CEFT'
GROUP BY d.annee, d.trimestre ORDER BY d.annee, d.trimestre;
GO

--Vérifier les dimensions
SELECT * FROM dbo.DIM_MEDICAMENT;

SELECT * FROM dbo.DIM_SERVICE;

SELECT * FROM dbo.DIM_FOURNISSEUR;

--Vérifier le nombre de dispensations
SELECT COUNT(*) AS nombre_faits
FROM dbo.FAIT_DISPENSATION;
--Vérifier les médicaments inconnus
SELECT COUNT(*) AS medicaments_inconnus
FROM dbo.FAIT_DISPENSATION
WHERE cle_medicament = -1;
--Vérifier les services inconnus
SELECT COUNT(*) AS services_inconnus
FROM dbo.FAIT_DISPENSATION
WHERE cle_service = -1;
--Vérifier les fournisseurs inconnus
SELECT COUNT(*) AS fournisseurs_inconnus
FROM dbo.FAIT_DISPENSATION
WHERE cle_fournisseur = -1;
--Vérifier le total financier
SELECT
    COUNT(*) AS nombre_lignes,
    SUM(montant_mad) AS cout_total
FROM dbo.FAIT_DISPENSATION;
--compare avec la staging :
SELECT
    COUNT(*) AS nombre_lignes,
    SUM(quantite * prix_unitaire) AS cout_total
FROM (
    SELECT DISTINCT *
    FROM stg.DISPENSATION
) AS source;