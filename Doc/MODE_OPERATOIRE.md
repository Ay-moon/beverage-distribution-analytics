# Mode opératoire — Création et alimentation de HeinekenDW

## Prérequis

| Élément | Requis |
|---------|--------|
| SQL Server | 2019 ou supérieur |
| SSMS ou Azure Data Studio | Toute version récente |
| Accès | `sysadmin` ou `dbcreator` + `bulkadmin` |
| Chemin local | `d:\ATELIER_IT\10-HEINEKEN\HEINEKEN_POC\` |

---

## Schéma de la base (modèle en étoile)

```
                    Dim_Date
                       │
    Dim_Channel ── Fact_Sales ── Dim_Customer
                       │
                  Dim_Geography ─────────────── Fact_Delivery ── Dim_Distributor
                       │                              │
                  Dim_Product ──────────────── Fact_Production ── Dim_Site
```

### Dimensions

| Table | SK range | Colonnes clés | Source |
|-------|----------|---------------|--------|
| Dim_Date | YYYYMMDD int | Full_Date, Year, Quarter, Month_Number | Générée (CTE) |
| Dim_Product | 1000–1099 | SKU_Code, Brand, Category, PackType, Volume_L | CSV |
| Dim_Customer | 5000+ | Customer_Type, Segment, Country | CSV |
| Dim_Geography | 3000+ | Country_Code, Region, City, Sales_Territory | CSV |
| Dim_Channel | 7001–7004 | Channel_Code, Channel_Type | Statique |
| Dim_Distributor | 9000–9049 | Distributor_Name, Country | Statique |
| Dim_Site | 8000–8006 | Site_Code, Site_Name, Capacity_HL | Statique |

### Tables de faits

| Table | Clé primaire | Métriques principales |
|-------|-------------|----------------------|
| Fact_Sales | Invoice_Number | Quantity_Units, Volume_HL, Net_Revenue_EUR, Gross_Margin_EUR |
| Fact_Delivery | Order_Number | Qty_Ordered, Qty_Delivered, Lead_Time_Days, OTIF_Flag |
| Fact_Production | Batch_Number | Volume_Produced_HL, OEE_Pct, Waste_HL, Energy_kWh |

---

## Étapes de création (mode TEST avec sample_data)

### Étape 1 — Créer la base et les tables
```sql
-- Ouvrir dans SSMS et exécuter :
Doc\SQL\01_CREATE_DATABASE.sql
```
Résultat attendu : `HeinekenDW : base et tables créées avec succès.`

### Étape 2 — Charger les dimensions statiques
```sql
Doc\SQL\02_INSERT_STATIC_DIMS.sql
```
Résultat attendu :
```
Dim_Date        3 287 lignes
Dim_Channel         4 lignes
Dim_Distributor    50 lignes
Dim_Site            7 lignes
```

### Étape 3 — Charger les données SAMPLE (test / GitHub)
```sql
Doc\SQL\03_BULK_INSERT_SAMPLE.sql
```
Résultat attendu :
```
Dim_Product      ~100 lignes
Dim_Customer     ~500 lignes
Dim_Geography   ~2500 lignes
Fact_Sales      20 000 lignes
Fact_Delivery    5 000 lignes
Fact_Production  5 000 lignes
```

### Étape 4 — Vérification rapide
```sql
-- Contrôle des counts
SELECT TABLE_NAME, TABLE_ROWS
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA = 'dbo'
ORDER BY TABLE_NAME;

-- Contrôle jointure sample
SELECT TOP 5
    d.Full_Date, p.Brand, c.Customer_Name, g.Country,
    s.Net_Revenue_EUR
FROM dbo.Fact_Sales s
JOIN dbo.Dim_Date     d ON d.SK_Date    = s.FK_Date
JOIN dbo.Dim_Product  p ON p.SK_Product = s.FK_Product
JOIN dbo.Dim_Customer c ON c.SK_Customer = s.FK_Customer
JOIN dbo.Dim_Geography g ON g.SK_Geo    = s.FK_Geography;
```

---

## Étapes de création (mode PRODUCTION avec data_csv)

Même Étapes 1 et 2, puis :

### Étape 3 — Charger les données complètes
```sql
Doc\SQL\04_BULK_INSERT_FULL.sql
```
Volumes approximatifs (30+8+3 fichiers) :
- Fact_Sales : ~1 500 000 lignes
- Fact_Delivery : ~400 000 lignes
- Fact_Production : ~150 000 lignes

---

## Résolution des erreurs courantes

### Erreur de conversion sur colonnes décimales
```
Bulk load data conversion error (type mismatch) for row X, column Y
```
Cause : SQL Server configuré avec séparateur décimal `,` (locale française).
Solution : Ajouter en tête de script :
```sql
SET LANGUAGE us_english;
```

### Erreur sur Discontinue_Date vide
Déjà géré via staging table `#Stg_Product` dans les scripts 03 et 04.

### Erreur BULK INSERT chemin (accès refusé)
BULK INSERT s'exécute côté serveur SQL Server (pas SSMS).
Le chemin doit être accessible depuis le **service SQL Server**, pas depuis le poste client.
Si SQL Server est distant, copier les CSV dans un dossier partagé ou utiliser `OPENROWSET`.

### Violation FK lors du chargement des faits
Vérifier que le script 02 a bien été exécuté avant le script 03/04.
Le contrôle orphelins en fin de script 03 liste les FK non résolues.

---

## Compatibilité des fichiers sample_data avec la BDD

### Résultat : COMPATIBLE avec 3 points d'attention

| Fichier | Séparateur | Encodage | En-têtes | Colonnes | Statut |
|---------|-----------|----------|----------|----------|--------|
| Dim_Product.csv | `;` | UTF-8 | Ligne 1 | 16 | ✅ Compatible |
| Dim_Customer.csv | `;` | UTF-8 | Ligne 1 | 12 | ✅ Compatible |
| Dim_Geography.csv | `;` | UTF-8 | Ligne 1 | 11 | ✅ Compatible |
| Fact_Sales_sample.csv | `;` | UTF-8 | Ligne 1 | 15 | ✅ Compatible |
| Fact_Delivery_sample.csv | `;` | UTF-8 | Ligne 1 | 18 | ✅ Compatible |
| Fact_Production_sample.csv | `;` | UTF-8 | Ligne 1 | 17 | ✅ Compatible |

### Points d'attention

**1. Champs vides → NULL requis**

| Colonne | Table | Traitement |
|---------|-------|-----------|
| `Discontinue_Date` | Dim_Product | Champ vide `;;` → staging table + `NULLIF` |
| `Departement` | Dim_Geography | Champ vide → `UPDATE ... SET = NULL` post-load |
| `Promo_Code` | Fact_Sales | Fin de ligne vide → `UPDATE ... SET = NULL` post-load |
| `Downtime_Cause` | Fact_Production | Champ vide → `UPDATE ... SET = NULL` post-load |

**2. Dimensions statiques absentes des CSV**

Les FK suivants sont référencés dans les facts mais n'ont **aucun fichier CSV** :
- `FK_Channel` (7001–7004) → chargé par script 02 (Dim_Channel statique)
- `FK_Distributor` (9000–9049) → chargé par script 02 (Dim_Distributor statique)
- `FK_Site` (8000–8006) → chargé par script 02 (Dim_Site statique)

Le script 02 doit impérativement être exécuté **avant** les BULK INSERT des faits.

**3. Ancien script 03_BULK_INSERT_ALL.sql à ne plus utiliser**

| Problème | Ancien script | Nouveau script (04) |
|----------|--------------|---------------------|
| Chemin | `\08-POC-MISSION_INFO\HEINEKEN\` | `\10-HEINEKEN\HEINEKEN_POC\` |
| Fact_Sales | 18 fichiers | 30 fichiers (0000–0029) |
| Fact_Delivery | 5 fichiers | 8 fichiers (0000–0007) |
| Fact_Production | 2 fichiers | 3 fichiers (0000–0002) |
