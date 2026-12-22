#  Projet Data Warehouse – Gestion Pharmacie

##  Présentation du projet

Ce projet universitaire a été réalisé dans le cadre du module **M357 – Data Warehousing & Business Intelligence en Santé**, au sein de la Licence Informatique Décisionnelle en Santé Digitale à l'UM6SS Rabat.

Il porte sur la conception et la réalisation d'un entrepôt de données dédié à l'analyse des dispensations pharmaceutiques de la Clinique Ennour, sur les années 2024 et 2025.

L'objectif est d'exploiter les données de dispensation afin d'analyser les coûts des médicaments, leur consommation et leur répartition par service et fournisseur.

*Les données utilisées dans ce projet sont fictives.*

##  Objectifs du projet

- Concevoir un entrepôt de données adapté à la gestion pharmaceutique.
- Mettre en place une architecture en étoile.
- Réaliser le processus ETL (Extraction, Transformation et Chargement).
- Contrôler et nettoyer les données.
- Analyser les coûts et les quantités de médicaments délivrés.
- Développer un tableau de bord interactif avec Power BI.

## Technologies utilisées

- **SQL Server** : création et gestion de l'entrepôt de données.
- **SQL Server Management Studio (SSMS)** : exécution des scripts et requêtes SQL.
- **Power BI** : visualisation et analyse des données.
- **DAX** : création des mesures et indicateurs analytiques.

##  Architecture du projet

Le projet repose sur une architecture Data Warehouse organisée en deux parties :

1. **Staging Area (stg)** : zone de préparation et de contrôle des données sources.
2. **Entrepôt de données (dbo)** : modèle dimensionnel en étoile composé d'une table de faits et de quatre dimensions.

### Modèle dimensionnel

- `FAIT_DISPENSATION` : table centrale contenant les quantités, les prix unitaires et les montants.
- `DIM_DATE` : informations temporelles.
- `DIM_MEDICAMENT` : informations sur les médicaments.
- `DIM_SERVICE` : informations sur les services hospitaliers.
- `DIM_FOURNISSEUR` : informations sur les fournisseurs.

![Architecture du projet](architecture.png)

##  Structure du dépôt

```text
Projet-DW-PHARMACIE/
│
├── architecture.png
│
├── Les requetes sur SSMS/
│   ├── 01_WPharmaDW_donnees.sql
│   ├── 02_wPharmaDW_alimentation.sql
│   └── wSQLQuery2.sql
│
├── POWER BI/
│   └── Projet_WPharmaDW.pbix
│
├── WFiche_de_preuves_G_S3_Pharmacie.pdf
│
└── Presentation DW Pharmacie.pptx
```

##  Réalisation du projet

### 1. Préparation des données

Création de la base `PharmaDW`, des tables sources dans la staging area et insertion des données fictives.

### 2. Profilage et contrôle des données

Identification des doublons, des codes médicaments inconnus et vérification de la cohérence des mesures.

### 3. Modélisation dimensionnelle

Création d'un schéma en étoile comprenant quatre dimensions et une table de faits.

### 4. Processus ETL

Extraction, transformation et chargement des données depuis la staging area vers l'entrepôt de données.

### 5. Analyse et visualisation

Création d'un tableau de bord Power BI avec des indicateurs, des graphiques et des filtres interactifs.

##  Résultats principaux

- **4 552** lignes initiales dans la staging area.
- **4 532** dispensations chargées dans la table de faits après traitement des doublons.
- **731** lignes dans la dimension Date.
- **1 342 026,35 MAD** de coût total sur les deux années.
- **+9,82 %** d'évolution du coût total entre 2024 et 2025.

##  Indicateurs analysés

- Coût total des médicaments.
- Quantité totale délivrée.
- Nombre de dispensations.
- Coût des antibiotiques.
- Part des antibiotiques dans le coût total.
- Évolution des dépenses par année et par mois.
- Répartition des coûts par service, médicament et fournisseur.

##  Membres du groupe

- **Fatima Ezzahrae Lamharess** – Modélisation.
- **Malak El Haoua** – Alimentation de l'entrepôt.
- **Wissal Khabioui** – Restitution et visualisation.

##  Établissement

Université Mohammed VI des Sciences et de la Santé (UM6SS) – Rabat.

**Formation :** Licence Informatique Décisionnelle en Santé Digitale.

**Module :** M357 – Data Warehousing & Business Intelligence en Santé.

**Année universitaire :** 2026–2027.
