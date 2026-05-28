# Mode opératoire complet
## HeinekenDW — Création BDD · Connexion Power BI · Publication GitHub

---

## Partie 1 — Créer la base de données HeinekenDW

### Prérequis

| Élément | Version / Détail |
|---------|-----------------|
| SQL Server | 2019 ou supérieur |
| SSMS | 19+ ou Azure Data Studio |
| Droits SQL | `sysadmin` **ou** `dbcreator` + `bulkadmin` |
| Chemin des CSV | `d:\ATELIER_IT\10-HEINEKEN\HEINEKEN_POC\sample_data\` |

### Étape 1.1 — Créer la structure

Ouvrir SSMS → se connecter au serveur → **Nouvelle requête** → exécuter :

```
Doc\SQL\01_CREATE_DATABASE.sql
```

Message attendu en bas :
```
HeinekenDW : base et tables créées avec succès.
```

Ce script crée :
- La base `HeinekenDW` (collation `French_CI_AS`)
- 7 tables de dimension : `Dim_Date`, `Dim_Product`, `Dim_Customer`, `Dim_Geography`, `Dim_Channel`, `Dim_Distributor`, `Dim_Site`
- 3 tables de faits : `Fact_Sales`, `Fact_Delivery`, `Fact_Production`
- Toutes les clés primaires et contraintes FK

### Étape 1.2 — Charger les dimensions statiques

```
Doc\SQL\02_INSERT_STATIC_DIMS.sql
```

Résultats attendus :

| Table | Lignes |
|-------|--------|
| Dim_Date | 3 287 (2019–2027) |
| Dim_Channel | 4 |
| Dim_Distributor | 50 |
| Dim_Site | 7 |

### Étape 1.3 — Charger les données (mode TEST)

```
Doc\SQL\03_BULK_INSERT_SAMPLE.sql
```

Résultats attendus :

| Table | Lignes |
|-------|--------|
| Dim_Product | ~100 |
| Dim_Customer | ~500 |
| Dim_Geography | ~2 500 |
| Fact_Sales | 20 000 |
| Fact_Delivery | 5 000 |
| Fact_Production | 5 000 |

Le script affiche en fin d'exécution un **contrôle FK orphelins** — toutes les valeurs doivent être à `0`.

### Vérification rapide

```sql
USE HeinekenDW;

-- Compter les lignes de chaque table
SELECT t.name AS Table_Name,
       p.rows AS Row_Count
FROM sys.tables t
JOIN sys.partitions p ON p.object_id = t.object_id
WHERE p.index_id IN (0,1)
ORDER BY t.name;

-- Test jointure complète
SELECT TOP 5
    d.Full_Date,
    p.Brand,
    p.Product_Name,
    c.Customer_Name,
    c.Country,
    ch.Channel_Name,
    s.Net_Revenue_EUR,
    s.Gross_Margin_EUR
FROM dbo.Fact_Sales s
JOIN dbo.Dim_Date      d  ON d.SK_Date      = s.FK_Date
JOIN dbo.Dim_Product   p  ON p.SK_Product   = s.FK_Product
JOIN dbo.Dim_Customer  c  ON c.SK_Customer  = s.FK_Customer
JOIN dbo.Dim_Channel   ch ON ch.SK_Channel  = s.FK_Channel;
```

### Résolution des erreurs courantes

**Erreur de conversion numérique**
```
Bulk load data conversion error (type mismatch)
```
Ajouter `SET LANGUAGE us_english;` en tête du script BULK INSERT.

**Accès refusé au fichier CSV**  
BULK INSERT s'exécute côté serveur SQL Server. Si SQL Server est distant,
déposer les CSV dans un partage réseau accessible au compte de service SQL.

**Violation de clé étrangère**  
Le script 02 (dimensions statiques) doit être exécuté **avant** le script 03.

---

## Partie 2 — Connecter Power BI Desktop à HeinekenDW

### Prérequis

- Power BI Desktop installé (version 2024+)
- SQL Server accessible depuis le poste (firewall TCP 1433 ouvert)
- La base `HeinekenDW` chargée (Partie 1 complète)

### Étape 2.1 — Importer les données depuis SQL Server

1. Ouvrir **Power BI Desktop**
2. Ruban **Accueil** → **Obtenir des données** → **SQL Server**
3. Renseigner :

| Champ | Valeur |
|-------|--------|
| Serveur | `localhost` (ou nom du serveur distant) |
| Base de données | `HeinekenDW` |
| Mode de connexion | **Importer** |

4. Cliquer **OK**
5. Authentification : choisir **Windows** (authentification intégrée) ou **Base de données** si compte SQL
6. Dans le navigateur, sélectionner toutes les tables :

```
✅ dbo.Dim_Channel
✅ dbo.Dim_Customer
✅ dbo.Dim_Date
✅ dbo.Dim_Distributor
✅ dbo.Dim_Geography
✅ dbo.Dim_Product
✅ dbo.Dim_Site
✅ dbo.Fact_Delivery
✅ dbo.Fact_Production
✅ dbo.Fact_Sales
```

7. Cliquer **Charger** (ou **Transformer les données** pour vérifier les types)

### Étape 2.2 — Vérifier le modèle de données

Aller dans la vue **Modèle** (icône en forme de diagramme, barre gauche).

Les relations attendues :

| Table Fait | Colonne FK | Table Dim | Colonne SK |
|-----------|-----------|-----------|-----------|
| Fact_Sales | FK_Date | Dim_Date | SK_Date |
| Fact_Sales | FK_Product | Dim_Product | SK_Product |
| Fact_Sales | FK_Customer | Dim_Customer | SK_Customer |
| Fact_Sales | FK_Geography | Dim_Geography | SK_Geo |
| Fact_Sales | FK_Channel | Dim_Channel | SK_Channel |
| Fact_Delivery | FK_Date_Order | Dim_Date | SK_Date |
| Fact_Delivery | FK_Product | Dim_Product | SK_Product |
| Fact_Delivery | FK_Geography | Dim_Geography | SK_Geo |
| Fact_Delivery | FK_Distributor | Dim_Distributor | SK_Distributor |
| Fact_Production | FK_Date | Dim_Date | SK_Date |
| Fact_Production | FK_Product | Dim_Product | SK_Product |
| Fact_Production | FK_Site | Dim_Site | SK_Site |

> Si Power BI n'a pas détecté les relations automatiquement : vue **Modèle** → glisser-déposer les colonnes FK vers les colonnes SK correspondantes.

### Étape 2.3 — Options recommandées avant de sauvegarder

**Désactiver les tables de dates automatiques** (évite de gonfler le fichier) :  
Fichier → Options → Fichier actuel → Chargement des données → **décocher "Date/heure automatique"**

**Vérifier les types de données** dans chaque table :
- Colonnes `_EUR`, `_HL`, `_Pct` → Nombre décimal
- Colonnes `SK_*` / `FK_*` → Nombre entier
- Colonnes `_Flag` → Booléen (Vrai/Faux)
- Colonnes `_Date`, `Full_Date` → Date

### Étape 2.4 — Créer quelques mesures DAX de base

Dans l'onglet **Modèle de données** → **Nouvelle mesure** :

```dax
-- Revenus nets totaux
[Net Revenue Total] = SUM(Fact_Sales[Net_Revenue_EUR])

-- Marge brute %
[Gross Margin %] = DIVIDE(SUM(Fact_Sales[Gross_Margin_EUR]), SUM(Fact_Sales[Gross_Revenue_EUR]))

-- Taux OTIF
[OTIF Rate] = AVERAGE(Fact_Delivery[OTIF_Flag])

-- OEE moyen production
[OEE Moyen] = AVERAGE(Fact_Production[OEE_Pct])

-- Volume produit total (hL)
[Volume Produit HL] = SUM(Fact_Production[Volume_Produced_HL])
```

### Étape 2.5 — Enregistrer en version légère pour GitHub

**Option A — Fichier .pbix allégé (données incluses)**
```
Fichier → Enregistrer sous → Rapport_POC_sample.pbix
```

**Option B — Template .pbit (sans données, recommandé pour Git)**
```
Fichier → Exporter → Template Power BI (.pbit)
→ Nommer : Rapport_POC_template.pbit
→ Description : "Template HeinekenDW — charger depuis SQL Server"
```

> Le `.pbit` ne contient que la structure du rapport (visuels, mesures, modèle) sans les données.  
> C'est la meilleure option pour GitHub : fichier < 5 MB, rechargeable sur n'importe quel poste avec la BDD.

---

## Partie 3 — Publier sur GitHub

### Prérequis

- Git installé : `git --version` doit retourner 2.x+
- Compte GitHub actif
- Dépôt GitHub créé (vide, sans README)

### Étape 3.1 — Configurer votre identité Git (une seule fois)

Ouvrir un terminal PowerShell dans le dossier projet :

```powershell
cd "d:\ATELIER_IT\10-HEINEKEN\HEINEKEN_POC"

# Configurer votre identité LOCALEMENT pour ce projet
git config user.name  "Alexandre Lasmar"
git config user.email "alexlasmar56@gmail.com"
```

> Utiliser `--local` (défaut) pour que cette config ne s'applique qu'à ce dépôt.

### Étape 3.2 — Initialiser le dépôt Git

```powershell
git init
git config user.name  "Alexandre Lasmar"
git config user.email "alexlasmar56@gmail.com"
```

### Étape 3.3 — Premier commit

```powershell
# Vérifier ce qui sera commité (doit exclure .pbix volumineux et data_csv)
git status

# Ajouter les fichiers du projet
git add README.md
git add .gitignore
git add sample_data/
git add Doc/SQL/
git add Doc/MODE_OPERATOIRE.md
git add Doc/MODE_OPERATOIRE_COMPLET.md
git add Doc/Supply_chain.png
git add "Doc/Commercial Overview.png"

# Ajouter le rapport léger si créé
# git add Rapport_POC_sample.pbix
# git add Rapport_POC_template.pbit

# Vérifier les fichiers en staging
git status

# Créer le commit initial
git commit -m "Initial commit — HeinekenDW POC Power BI"
```

### Étape 3.4 — Lier au dépôt GitHub et pousser

```powershell
# Remplacer <votre-username> et <nom-du-repo> par vos valeurs
git remote add origin https://github.com/<votre-username>/<nom-du-repo>.git

git branch -M main

git push -u origin main
```

### Étape 3.5 — Vérifications avant publication

Avant le push, vérifier que les fichiers sensibles ou lourds sont bien exclus :

```powershell
# Lister tous les fichiers trackés par Git
git ls-files

# Vérifier qu'aucun .pbix lourd n'est inclus
git ls-files | Select-String "\.pbix"

# Vérifier la taille du repo local
git count-objects -vH
```

Résultats attendus :
- Aucun fichier `Rapport_POC_full.pbix`
- Aucun fichier dans `data_csv/`
- Taille du dépôt < 10 MB

### Étape 3.6 — Décrire le dépôt sur GitHub

Sur la page GitHub du dépôt, renseigner :

- **Description** : `Entrepôt de données analytique Heineken — SQL Server + Power BI POC`
- **Topics** : `powerbi`, `sql-server`, `data-warehouse`, `etl`, `analytics`
- **Website** : (laisser vide ou mettre un lien de démo Power BI Service si publié)

---

## Récapitulatif des fichiers du dépôt

| Fichier / Dossier | Versionné | Raison |
|-------------------|-----------|--------|
| `README.md` | ✅ | Documentation principale |
| `.gitignore` | ✅ | Configuration Git |
| `sample_data/*.csv` | ✅ | Données légères pour tests |
| `Doc/SQL/*.sql` | ✅ | Scripts de création et alimentation BDD |
| `Doc/MODE_OPERATOIRE*.md` | ✅ | Documentation technique |
| `Doc/*.png` | ✅ | Schémas et captures |
| `Rapport_POC_sample.pbix` | ✅ (si < 100 MB) | Rapport Power BI léger |
| `Rapport_POC_template.pbit` | ✅ | Template Power BI (recommandé) |
| `Rapport_POC_full.pbix` | ❌ | 210 MB — exclu par .gitignore |
| `Doc/Rapport_POC_full.pbix` | ❌ | Doublon exclu par .gitignore |
| `data_csv/` | ❌ | Données brutes volumineuses, stockées localement |
| `.vscode/` | ❌ | Configuration IDE personnelle |
