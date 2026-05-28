-- ================================================================
-- HeinekenDW  -  Chargement SAMPLE (test / POC / GitHub)
-- Source : sample_data/   séparateur ; encodage UTF-8
-- Volumes : 20 000 Fact_Sales | 5 000 Fact_Delivery | 5 000 Fact_Production
-- À exécuter APRÈS 01_CREATE_DATABASE.sql + 02_INSERT_STATIC_DIMS.sql
-- ================================================================

USE HeinekenDW;
GO
SET NOCOUNT ON;
SET LANGUAGE us_english;  -- séparateur décimal '.'
GO

-- Purge si rechargement
DELETE FROM dbo.Fact_Sales;
DELETE FROM dbo.Fact_Delivery;
DELETE FROM dbo.Fact_Production;
DELETE FROM dbo.Dim_Product;
DELETE FROM dbo.Dim_Customer;
DELETE FROM dbo.Dim_Geography;
GO

-- ================================================================
-- DIMENSIONS CSV
-- ================================================================

-- ----------------------------------------------------------------
-- Dim_Product  :  Discontinue_Date peut être vide → staging #temp
-- ----------------------------------------------------------------
PRINT 'Chargement Dim_Product...';

CREATE TABLE #Stg_Product (
    SK_Product       NVARCHAR(10),
    SKU_Code         NVARCHAR(20),
    Product_Name     NVARCHAR(200),
    Brand            NVARCHAR(100),
    Category         NVARCHAR(100),
    SubCategory      NVARCHAR(100),
    PackType         NVARCHAR(100),
    Volume_L         NVARCHAR(20),
    Alcohol_Pct      NVARCHAR(10),
    Is_Alcohol_Free  NVARCHAR(1),
    Is_Premium       NVARCHAR(1),
    Launch_Date      NVARCHAR(10),
    Discontinue_Date NVARCHAR(10),   -- peut être vide
    Standard_Price   NVARCHAR(20),
    Standard_Cost    NVARCHAR(20),
    Active_Flag      NVARCHAR(1)
);

BULK INSERT #Stg_Product
    FROM 'd:\ATELIER_IT\10-HEINEKEN\HEINEKEN_POC\sample_data\Dim_Product.csv'
    WITH (FIRSTROW=2, FIELDTERMINATOR=';', ROWTERMINATOR='\n', CODEPAGE='65001', TABLOCK);

INSERT INTO dbo.Dim_Product
SELECT
    CAST(SK_Product      AS INT),
    SKU_Code,
    Product_Name,
    Brand,
    Category,
    SubCategory,
    PackType,
    CAST(Volume_L        AS DECIMAL(5,3)),
    CAST(Alcohol_Pct     AS DECIMAL(5,2)),
    CAST(Is_Alcohol_Free AS BIT),
    CAST(Is_Premium      AS BIT),
    CAST(Launch_Date     AS DATE),
    NULLIF(NULLIF(Discontinue_Date, ''), 'NULL'),  -- champ vide → NULL
    CAST(Standard_Price  AS DECIMAL(10,2)),
    CAST(Standard_Cost   AS DECIMAL(10,2)),
    CAST(Active_Flag     AS BIT)
FROM #Stg_Product;

DROP TABLE #Stg_Product;
SELECT 'Dim_Product' AS Table_Name, COUNT(*) AS Rows_Loaded FROM dbo.Dim_Product;
GO

-- ----------------------------------------------------------------
-- Dim_Customer
-- ----------------------------------------------------------------
PRINT 'Chargement Dim_Customer...';

BULK INSERT dbo.Dim_Customer
    FROM 'd:\ATELIER_IT\10-HEINEKEN\HEINEKEN_POC\sample_data\Dim_Customer.csv'
    WITH (FIRSTROW=2, FIELDTERMINATOR=';', ROWTERMINATOR='\n', CODEPAGE='65001', TABLOCK);

SELECT 'Dim_Customer' AS Table_Name, COUNT(*) AS Rows_Loaded FROM dbo.Dim_Customer;
GO

-- ----------------------------------------------------------------
-- Dim_Geography  :  Departement peut être vide → normaliser en NULL
-- ----------------------------------------------------------------
PRINT 'Chargement Dim_Geography...';

BULK INSERT dbo.Dim_Geography
    FROM 'd:\ATELIER_IT\10-HEINEKEN\HEINEKEN_POC\sample_data\Dim_Geography.csv'
    WITH (FIRSTROW=2, FIELDTERMINATOR=';', ROWTERMINATOR='\n', CODEPAGE='65001', TABLOCK);

UPDATE dbo.Dim_Geography SET Departement = NULL WHERE Departement = '';

SELECT 'Dim_Geography' AS Table_Name, COUNT(*) AS Rows_Loaded FROM dbo.Dim_Geography;
GO

-- ================================================================
-- TABLES DE FAITS
-- ================================================================

-- ----------------------------------------------------------------
-- Fact_Sales  :  Promo_Code peut être vide en fin de ligne → NULL
-- ----------------------------------------------------------------
PRINT 'Chargement Fact_Sales (sample ~20 000 lignes)...';

BULK INSERT dbo.Fact_Sales
    FROM 'd:\ATELIER_IT\10-HEINEKEN\HEINEKEN_POC\sample_data\Fact_Sales_sample.csv'
    WITH (FIRSTROW=2, FIELDTERMINATOR=';', ROWTERMINATOR='\n',
          CODEPAGE='65001', BATCHSIZE=5000, TABLOCK);

UPDATE dbo.Fact_Sales SET Promo_Code = NULL WHERE Promo_Code = '';

SELECT 'Fact_Sales' AS Table_Name, COUNT(*) AS Rows_Loaded FROM dbo.Fact_Sales;
GO

-- ----------------------------------------------------------------
-- Fact_Delivery
-- ----------------------------------------------------------------
PRINT 'Chargement Fact_Delivery (sample ~5 000 lignes)...';

BULK INSERT dbo.Fact_Delivery
    FROM 'd:\ATELIER_IT\10-HEINEKEN\HEINEKEN_POC\sample_data\Fact_Delivery_sample.csv'
    WITH (FIRSTROW=2, FIELDTERMINATOR=';', ROWTERMINATOR='\n',
          CODEPAGE='65001', BATCHSIZE=5000, TABLOCK);

SELECT 'Fact_Delivery' AS Table_Name, COUNT(*) AS Rows_Loaded FROM dbo.Fact_Delivery;
GO

-- ----------------------------------------------------------------
-- Fact_Production  :  Downtime_Cause peut être vide → NULL
-- ----------------------------------------------------------------
PRINT 'Chargement Fact_Production (sample ~5 000 lignes)...';

BULK INSERT dbo.Fact_Production
    FROM 'd:\ATELIER_IT\10-HEINEKEN\HEINEKEN_POC\sample_data\Fact_Production_sample.csv'
    WITH (FIRSTROW=2, FIELDTERMINATOR=';', ROWTERMINATOR='\n',
          CODEPAGE='65001', BATCHSIZE=5000, TABLOCK);

UPDATE dbo.Fact_Production SET Downtime_Cause = NULL WHERE Downtime_Cause = '';

SELECT 'Fact_Production' AS Table_Name, COUNT(*) AS Rows_Loaded FROM dbo.Fact_Production;
GO

-- ================================================================
-- Contrôle rapide des intégrités
-- ================================================================
PRINT 'Contrôle FK orphelins...';

SELECT 'Fact_Sales FK_Product orphan' AS Check_Name, COUNT(*) AS Cnt
FROM dbo.Fact_Sales f
WHERE NOT EXISTS (SELECT 1 FROM dbo.Dim_Product p WHERE p.SK_Product = f.FK_Product)
UNION ALL
SELECT 'Fact_Sales FK_Customer orphan', COUNT(*)
FROM dbo.Fact_Sales f
WHERE NOT EXISTS (SELECT 1 FROM dbo.Dim_Customer c WHERE c.SK_Customer = f.FK_Customer)
UNION ALL
SELECT 'Fact_Delivery FK_Distributor orphan', COUNT(*)
FROM dbo.Fact_Delivery f
WHERE NOT EXISTS (SELECT 1 FROM dbo.Dim_Distributor d WHERE d.SK_Distributor = f.FK_Distributor)
UNION ALL
SELECT 'Fact_Production FK_Site orphan', COUNT(*)
FROM dbo.Fact_Production f
WHERE NOT EXISTS (SELECT 1 FROM dbo.Dim_Site s WHERE s.SK_Site = f.FK_Site);
GO

PRINT '=== Chargement SAMPLE terminé. ===';
GO
