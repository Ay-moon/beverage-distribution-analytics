# Beverage Distribution Analytics — Power BI & SQL Server

> Entrepôt de données analytique dédié à la **distribution de boissons** :
> modèle en étoile sur **SQL Server**, visualisé dans **Power BI Desktop**,
> couvrant les domaines Commercial, Logistique de livraison et Production.

---

## Aperçu du rapport

### Vue commerciale — Revenus, marges et performance par marque
![Commercial Overview](Doc/Commercial%20Overview.png)

### Vue logistique — Flux de livraison, OTIF et supply chain
![Supply Chain](Doc/Supply_chain.png)

---

## Objectif du projet

Ce POC démontre la construction complète d'un pipeline analytique pour une entreprise de **distribution de boissons** :

1. **Modélisation** — Schéma en étoile : 7 dimensions + 3 tables de faits
2. **Alimentation** — Chargement `BULK INSERT` depuis fichiers CSV (UTF-8, séparateur `;`)
3. **Visualisation** — Rapport Power BI connecté à SQL Server en mode Import

---

## Domaines couverts

| Domaine | Table de faits | Métriques clés |
|---------|---------------|----------------|
| **Commercial** | `Fact_Sales` | Net Revenue, Gross Margin %, Promo rate |
| **Logistique** | `Fact_Delivery` | OTIF, On-Time, In-Full, Lead Time, Délais |
| **Production** | `Fact_Production` | OEE, Volume produit, Waste %, Energy kWh |

---

## Stack technique

![SQL Server](https://img.shields.io/badge/SQL%20Server-2019+-CC2927?logo=microsoftsqlserver&logoColor=white)
![Power BI](https://img.shields.io/badge/Power%20BI-Desktop-F2C811?logo=powerbi&logoColor=black)
![CSV](https://img.shields.io/badge/Data-CSV%20%7C%20UTF--8-blue)
![Git](https://img.shields.io/badge/Git-versioned-F05032?logo=git&logoColor=white)

---

## Structure du dépôt

```
beverage-distribution-analytics/
├── sample_data/              # Jeu de données réduit (tests / démo)
│   ├── Dim_Customer.csv
│   ├── Dim_Geography.csv
│   ├── Dim_Product.csv
│   ├── Fact_Sales_sample.csv         (20 000 lignes)
│   ├── Fact_Delivery_sample.csv      ( 5 000 lignes)
│   └── Fact_Production_sample.csv    ( 5 000 lignes)
├── Doc/
│   ├── SQL/
│   │   ├── 01_CREATE_DATABASE.sql    # Création BDD + tables + FK
│   │   ├── 02_INSERT_STATIC_DIMS.sql # Dim_Date, Channel, Distributor, Site
│   │   ├── 03_BULK_INSERT_SAMPLE.sql # Chargement sample_data (tests)
│   │   └── 04_BULK_INSERT_FULL.sql   # Chargement complet (production)
│   ├── MODE_OPERATOIRE.md            # Procédure BDD détaillée
│   ├── MODE_OPERATOIRE_COMPLET.md    # Guide complet BDD + Power BI + GitHub
│   ├── Commercial Overview.png
│   └── Supply_chain.png
├── .gitignore
└── README.md
```

---

## Démarrage rapide

### 1 — Créer la base de données (SQL Server)

```sql
-- Exécuter dans SSMS dans cet ordre :
Doc/SQL/01_CREATE_DATABASE.sql     -- Structure + FK
Doc/SQL/02_INSERT_STATIC_DIMS.sql  -- Dim_Date, Channel, Distributor, Site
Doc/SQL/03_BULK_INSERT_SAMPLE.sql  -- Données sample_data/
```

### 2 — Connecter Power BI

```
Obtenir des données → SQL Server
Serveur   : localhost
Base      : BeverageDistributionDW
Mode      : Import
Tables    : toutes (10 tables)
```

### 3 — Rapport léger pour GitHub

```
Fichier → Exporter → Template Power BI (.pbit)
```

---

## Prérequis

- SQL Server 2019+ avec droits `bulkadmin`
- Power BI Desktop (version récente)
- Git 2.x

---

## Auteur

**Aymen Jebabli** — jebabli.aymen@gmail.com
