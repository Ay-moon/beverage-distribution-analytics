-- ================================================================
-- HeinekenDW  -  Dimensions statiques (aucun fichier CSV source)
-- À exécuter APRÈS 01_CREATE_DATABASE.sql
-- Ordre : Dim_Date → Dim_Channel → Dim_Distributor → Dim_Site
-- ================================================================

USE HeinekenDW;
GO
SET NOCOUNT ON;
SET LANGUAGE us_english;  -- assure séparateur décimal '.'
GO

-- ----------------------------------------------------------------
-- Dim_Date : 2019-01-01 → 2027-12-31  (3 287 lignes)
-- ----------------------------------------------------------------
PRINT 'Génération Dim_Date (2019–2027)...';

WITH DateRange AS (
    SELECT CAST('2019-01-01' AS DATE) AS d
    UNION ALL
    SELECT DATEADD(DAY, 1, d) FROM DateRange WHERE d < '2027-12-31'
)
INSERT INTO dbo.Dim_Date
(SK_Date, Full_Date, Day_Of_Week, Day_Name, Day_Of_Month, Day_Of_Year,
 Week_Of_Year, Month_Number, Month_Name, Quarter, Year, Is_Weekend, Is_Holiday)
SELECT
    CAST(FORMAT(d, 'yyyyMMdd') AS INT)                      AS SK_Date,
    d                                                        AS Full_Date,
    DATEPART(WEEKDAY, d)                                     AS Day_Of_Week,
    DATENAME(WEEKDAY, d)                                     AS Day_Name,
    CAST(DAY(d) AS TINYINT)                                  AS Day_Of_Month,
    CAST(DATEPART(DAYOFYEAR, d) AS SMALLINT)                 AS Day_Of_Year,
    CAST(DATEPART(WEEK, d) AS TINYINT)                       AS Week_Of_Year,
    CAST(MONTH(d) AS TINYINT)                                AS Month_Number,
    DATENAME(MONTH, d)                                       AS Month_Name,
    CAST(DATEPART(QUARTER, d) AS TINYINT)                    AS Quarter,
    CAST(YEAR(d) AS SMALLINT)                                AS Year,
    CASE WHEN DATEPART(WEEKDAY, d) IN (1,7) THEN 1 ELSE 0 END AS Is_Weekend,
    0                                                        AS Is_Holiday
FROM DateRange
OPTION (MAXRECURSION 3650);

SELECT 'Dim_Date' AS Table_Name, COUNT(*) AS Rows_Loaded FROM dbo.Dim_Date;
GO

-- ----------------------------------------------------------------
-- Dim_Channel  (SK 7001–7004)
-- ----------------------------------------------------------------
PRINT 'Chargement Dim_Channel...';

INSERT INTO dbo.Dim_Channel (SK_Channel, Channel_Code, Channel_Name, Channel_Type) VALUES
(7001, 'GMS',   'Grande et Moyenne Surface', 'Off-Trade'),
(7002, 'CHR',   'Café / Hôtel / Restaurant', 'On-Trade'),
(7003, 'ECOM',  'E-Commerce',                'Digital'),
(7004, 'EXPRT', 'Export',                    'International');

SELECT 'Dim_Channel' AS Table_Name, COUNT(*) AS Rows_Loaded FROM dbo.Dim_Channel;
GO

-- ----------------------------------------------------------------
-- Dim_Distributor  (SK 9000–9049)
-- Couvre toutes les valeurs FK_Distributor observées dans Fact_Delivery
-- ----------------------------------------------------------------
PRINT 'Chargement Dim_Distributor...';

INSERT INTO dbo.Dim_Distributor (SK_Distributor, Distributor_Code, Distributor_Name, Country, City, Active_Flag) VALUES
(9000, 'DIST-FR-000', 'Groupe Castel France',        'France',    'Paris',          1),
(9001, 'DIST-BE-001', 'Delhaize Distribution',       'Belgique',  'Bruxelles',      1),
(9002, 'DIST-DE-002', 'Rewe Logistik GmbH',          'Allemagne', 'Cologne',        1),
(9003, 'DIST-NL-003', 'Heineken NL Distribution',    'Pays-Bas',  'Amsterdam',      1),
(9004, 'DIST-ES-004', 'Distribuidora Mahou',         'Espagne',   'Madrid',         1),
(9005, 'DIST-FR-005', 'Sodiaal Distribution',        'France',    'Lyon',           1),
(9006, 'DIST-BE-006', 'AB InBev Belux',              'Belgique',  'Louvain',        1),
(9007, 'DIST-DE-007', 'Edeka Großhandel',            'Allemagne', 'Hambourg',       1),
(9008, 'DIST-NL-008', 'Sligro Food Group',           'Pays-Bas',  'Veghel',         1),
(9009, 'DIST-ES-009', 'Pascual Distribución',        'Espagne',   'Barcelone',      1),
(9010, 'DIST-FR-010', 'Metro France',                'France',    'Nanterre',       1),
(9011, 'DIST-BE-011', 'Colruyt Distribution',        'Belgique',  'Halle',          1),
(9012, 'DIST-DE-012', 'Kaufland Logistik',           'Allemagne', 'Neckarsulm',     1),
(9013, 'DIST-NL-013', 'Jumbo Foodmarkt DC',          'Pays-Bas',  'Veghel',         1),
(9014, 'DIST-ES-014', 'Carrefour España',            'Espagne',   'Alcobendas',     1),
(9015, 'DIST-FR-015', 'Auchan Logistique',           'France',    'Villeneuve',     1),
(9016, 'DIST-BE-016', 'Cactus Logistics',            'Luxembourg','Bertrange',      1),
(9017, 'DIST-DE-017', 'Netto Marken-Discount',       'Allemagne', 'Maxhuette',      1),
(9018, 'DIST-NL-018', 'Plus Retail DC',              'Pays-Bas',  'Spijkenisse',    1),
(9019, 'DIST-ES-019', 'Hipercor Distribución',       'Espagne',   'Séville',        1),
(9020, 'DIST-FR-020', 'Casino Distribution',         'France',    'Saint-Etienne',  1),
(9021, 'DIST-BE-021', 'Lidl Belgium',                'Belgique',  'Gand',           1),
(9022, 'DIST-DE-022', 'Aldi Süd Logistik',           'Allemagne', 'Mühlhausen',     1),
(9023, 'DIST-NL-023', 'Albert Heijn DC',             'Pays-Bas',  'Zaandam',        1),
(9024, 'DIST-ES-024', 'Mercadona Logística',         'Espagne',   'Valence',        1),
(9025, 'DIST-FR-025', 'Intermarché Supply',          'France',    'Pontault',       1),
(9026, 'DIST-BE-026', 'Carrefour Belgium DC',        'Belgique',  'Machelen',       1),
(9027, 'DIST-DE-027', 'Penny Markt Logistik',        'Allemagne', 'Cologne',        1),
(9028, 'DIST-NL-028', 'Hoogvliet Distributie',       'Pays-Bas',  'Bunschoten',     1),
(9029, 'DIST-ES-029', 'El Corte Inglés Log.',        'Espagne',   'Séville',        1),
(9030, 'DIST-FR-030', 'Système U Logistique',        'France',    'Rungis',         1),
(9031, 'DIST-BE-031', 'Makro Belgium',               'Belgique',  'Neder-Over',     1),
(9032, 'DIST-DE-032', 'Metro Deutschland',           'Allemagne', 'Düsseldorf',     1),
(9033, 'DIST-NL-033', 'Hanos Groothandel',           'Pays-Bas',  'Deventer',       1),
(9034, 'DIST-ES-034', 'Dia Distribución',            'Espagne',   'Alcalá',         1),
(9035, 'DIST-FR-035', 'Cora Supply Chain',           'France',    'Metz',           1),
(9036, 'DIST-BE-036', 'Proxy Delhaize DC',           'Belgique',  'Zellik',         1),
(9037, 'DIST-DE-037', 'Tegut Logistik',              'Allemagne', 'Fulda',          1),
(9038, 'DIST-NL-038', 'Ekoplaza Distributie',        'Pays-Bas',  'Purmerend',      1),
(9039, 'DIST-ES-039', 'Consum Cooperativa',          'Espagne',   'Valence',        1),
(9040, 'DIST-FR-040', 'Leclerc Scapnor',             'France',    'Gonesse',        1),
(9041, 'DIST-BE-041', 'Spar Belgium',                'Belgique',  'Londerzeel',     1),
(9042, 'DIST-DE-042', 'Real Logistik',               'Allemagne', 'Moenchengladbach',1),
(9043, 'DIST-NL-043', 'Dirk van den Broek',          'Pays-Bas',  'Mijdrecht',      1),
(9044, 'DIST-ES-044', 'Alcampo Logística',           'Espagne',   'Alcobendas',     1),
(9045, 'DIST-FR-045', 'Biocoop Réseau',              'France',    'Montreuil',      1),
(9046, 'DIST-BE-046', 'Okay Supermarkets',           'Belgique',  'Deinze',         1),
(9047, 'DIST-DE-047', 'Norma Logistik',              'Allemagne', 'Nuremberg',      1),
(9048, 'DIST-NL-048', 'Vomar Voordeelmarkt',         'Pays-Bas',  'Alkmaar',        1),
(9049, 'DIST-ES-049', 'Ahorramas Distribución',      'Espagne',   'Madrid',         1);

SELECT 'Dim_Distributor' AS Table_Name, COUNT(*) AS Rows_Loaded FROM dbo.Dim_Distributor;
GO

-- ----------------------------------------------------------------
-- Dim_Site  (SK 8000–8006)
-- Déduit des codes batch dans Fact_Production :
--   8000=MRS(Marseille), 8003=AMS(Amsterdam), 8005=PAR(Paris), 8006=MUN(Munich)
-- ----------------------------------------------------------------
PRINT 'Chargement Dim_Site...';

INSERT INTO dbo.Dim_Site (SK_Site, Site_Code, Site_Name, Country, City, Capacity_HL) VALUES
(8000, 'BR-MRS-01', 'Brasserie Heineken Marseille',  'France',    'Marseille',  2500000.00),
(8001, 'BR-LYN-01', 'Brasserie Heineken Lyon',       'France',    'Lyon',       1800000.00),
(8002, 'BR-BRX-01', 'Brasserie Heineken Bruxelles',  'Belgique',  'Bruxelles',  1500000.00),
(8003, 'BR-AMS-01', 'Brasserie Heineken Amsterdam',  'Pays-Bas',  'Amsterdam',  3000000.00),
(8004, 'BR-MAD-01', 'Brasserie Heineken Madrid',     'Espagne',   'Madrid',     2200000.00),
(8005, 'BR-PAR-01', 'Brasserie Heineken Paris',      'France',    'Paris',      2800000.00),
(8006, 'BR-MUN-01', 'Brasserie Heineken Munich',     'Allemagne', 'Munich',     3500000.00);

SELECT 'Dim_Site' AS Table_Name, COUNT(*) AS Rows_Loaded FROM dbo.Dim_Site;
GO

PRINT '=== Dimensions statiques chargées avec succès. ===';
GO
