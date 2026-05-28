-- ================================================================
-- HeinekenDW  -  Création de la base de données et des tables
-- SQL Server 2019+   |   Collation : French_CI_AS
-- ================================================================

USE master;
GO

-- Recréation propre (DROP si déjà existante)
IF EXISTS (SELECT name FROM sys.databases WHERE name = 'HeinekenDW')
BEGIN
    ALTER DATABASE HeinekenDW SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE HeinekenDW;
END
GO

CREATE DATABASE HeinekenDW
    COLLATE French_CI_AS;
GO

USE HeinekenDW;
GO

-- ================================================================
-- DIMENSIONS
-- ================================================================

-- Dim_Date (peuplée par script 02 via CTE récursive)
CREATE TABLE dbo.Dim_Date (
    SK_Date        INT           NOT NULL,  -- format YYYYMMDD
    Full_Date      DATE          NOT NULL,
    Day_Of_Week    TINYINT       NOT NULL,
    Day_Name       NVARCHAR(20)  NOT NULL,
    Day_Of_Month   TINYINT       NOT NULL,
    Day_Of_Year    SMALLINT      NOT NULL,
    Week_Of_Year   TINYINT       NOT NULL,
    Month_Number   TINYINT       NOT NULL,
    Month_Name     NVARCHAR(20)  NOT NULL,
    Quarter        TINYINT       NOT NULL,
    Year           SMALLINT      NOT NULL,
    Is_Weekend     BIT           NOT NULL  DEFAULT 0,
    Is_Holiday     BIT           NOT NULL  DEFAULT 0,
    CONSTRAINT PK_Dim_Date PRIMARY KEY (SK_Date)
);
GO

-- Dim_Product  (SK : 1000–1099)
CREATE TABLE dbo.Dim_Product (
    SK_Product       INT            NOT NULL,
    SKU_Code         NVARCHAR(20)   NOT NULL,
    Product_Name     NVARCHAR(200)  NOT NULL,
    Brand            NVARCHAR(100)  NOT NULL,
    Category         NVARCHAR(100)  NOT NULL,
    SubCategory      NVARCHAR(100)  NOT NULL,
    PackType         NVARCHAR(100)  NOT NULL,
    Volume_L         DECIMAL(5,3)   NOT NULL,
    Alcohol_Pct      DECIMAL(5,2)   NOT NULL,
    Is_Alcohol_Free  BIT            NOT NULL  DEFAULT 0,
    Is_Premium       BIT            NOT NULL  DEFAULT 0,
    Launch_Date      DATE           NOT NULL,
    Discontinue_Date DATE           NULL,
    Standard_Price   DECIMAL(10,2)  NOT NULL,
    Standard_Cost    DECIMAL(10,2)  NOT NULL,
    Active_Flag      BIT            NOT NULL  DEFAULT 1,
    CONSTRAINT PK_Dim_Product PRIMARY KEY (SK_Product)
);
GO

-- Dim_Customer  (SK : 5000+)
CREATE TABLE dbo.Dim_Customer (
    SK_Customer     INT            NOT NULL,
    Customer_Code   NVARCHAR(20)   NOT NULL,
    Customer_Name   NVARCHAR(200)  NOT NULL,
    Customer_Type   NVARCHAR(10)   NOT NULL,   -- CHR, GMS, HM
    Segment         NVARCHAR(50)   NOT NULL,   -- On-Trade, Off-Trade
    Account_Manager NVARCHAR(100)  NOT NULL,
    Country         NVARCHAR(100)  NOT NULL,
    City            NVARCHAR(100)  NOT NULL,
    Credit_Limit    DECIMAL(15,2)  NOT NULL,
    Payment_Terms   NVARCHAR(50)   NOT NULL,
    Active_Flag     BIT            NOT NULL  DEFAULT 1,
    Start_Date      DATE           NOT NULL,
    CONSTRAINT PK_Dim_Customer PRIMARY KEY (SK_Customer)
);
GO

-- Dim_Geography  (SK : 3000+)
CREATE TABLE dbo.Dim_Geography (
    SK_Geo          INT            NOT NULL,
    Country_Code    CHAR(2)        NOT NULL,
    Country         NVARCHAR(100)  NOT NULL,
    Region          NVARCHAR(100)  NOT NULL,
    Departement     NVARCHAR(100)  NULL,
    City            NVARCHAR(100)  NOT NULL,
    PostalCode      NVARCHAR(10)   NOT NULL,
    Sales_Territory NVARCHAR(100)  NOT NULL,
    Continent       NVARCHAR(50)   NOT NULL,
    Latitude        DECIMAL(9,6)   NOT NULL,
    Longitude       DECIMAL(9,6)   NOT NULL,
    CONSTRAINT PK_Dim_Geography PRIMARY KEY (SK_Geo)
);
GO

-- Dim_Channel  (SK : 7001–7004, statique — chargé par script 02)
CREATE TABLE dbo.Dim_Channel (
    SK_Channel    INT            NOT NULL,
    Channel_Code  NVARCHAR(20)   NOT NULL,
    Channel_Name  NVARCHAR(100)  NOT NULL,
    Channel_Type  NVARCHAR(50)   NOT NULL,
    CONSTRAINT PK_Dim_Channel PRIMARY KEY (SK_Channel)
);
GO

-- Dim_Distributor  (SK : 9000–9049, statique — chargé par script 02)
CREATE TABLE dbo.Dim_Distributor (
    SK_Distributor    INT            NOT NULL,
    Distributor_Code  NVARCHAR(20)   NOT NULL,
    Distributor_Name  NVARCHAR(200)  NOT NULL,
    Country           NVARCHAR(100)  NOT NULL,
    City              NVARCHAR(100)  NOT NULL,
    Active_Flag       BIT            NOT NULL  DEFAULT 1,
    CONSTRAINT PK_Dim_Distributor PRIMARY KEY (SK_Distributor)
);
GO

-- Dim_Site  (SK : 8000–8006, statique — chargé par script 02)
CREATE TABLE dbo.Dim_Site (
    SK_Site      INT            NOT NULL,
    Site_Code    NVARCHAR(20)   NOT NULL,
    Site_Name    NVARCHAR(200)  NOT NULL,
    Country      NVARCHAR(100)  NOT NULL,
    City         NVARCHAR(100)  NOT NULL,
    Capacity_HL  DECIMAL(15,2)  NOT NULL,
    CONSTRAINT PK_Dim_Site PRIMARY KEY (SK_Site)
);
GO

-- ================================================================
-- TABLES DE FAITS
-- ================================================================

CREATE TABLE dbo.Fact_Sales (
    FK_Date            INT            NOT NULL,
    FK_Product         INT            NOT NULL,
    FK_Customer        INT            NOT NULL,
    FK_Geography       INT            NOT NULL,
    FK_Channel         INT            NOT NULL,
    Invoice_Number     NVARCHAR(30)   NOT NULL,
    Quantity_Units     INT            NOT NULL,
    Volume_HL          DECIMAL(10,4)  NOT NULL,
    Gross_Revenue_EUR  DECIMAL(15,2)  NOT NULL,
    Discount_EUR       DECIMAL(15,2)  NOT NULL  DEFAULT 0,
    Net_Revenue_EUR    DECIMAL(15,2)  NOT NULL,
    COGS_EUR           DECIMAL(15,2)  NOT NULL,
    Gross_Margin_EUR   DECIMAL(15,2)  NOT NULL,
    Promo_Flag         BIT            NOT NULL  DEFAULT 0,
    Promo_Code         NVARCHAR(50)   NULL,
    CONSTRAINT PK_Fact_Sales       PRIMARY KEY (Invoice_Number),
    CONSTRAINT FK_Sales_Date       FOREIGN KEY (FK_Date)       REFERENCES dbo.Dim_Date(SK_Date),
    CONSTRAINT FK_Sales_Product    FOREIGN KEY (FK_Product)    REFERENCES dbo.Dim_Product(SK_Product),
    CONSTRAINT FK_Sales_Customer   FOREIGN KEY (FK_Customer)   REFERENCES dbo.Dim_Customer(SK_Customer),
    CONSTRAINT FK_Sales_Geo        FOREIGN KEY (FK_Geography)  REFERENCES dbo.Dim_Geography(SK_Geo),
    CONSTRAINT FK_Sales_Channel    FOREIGN KEY (FK_Channel)    REFERENCES dbo.Dim_Channel(SK_Channel)
);
GO

CREATE TABLE dbo.Fact_Delivery (
    FK_Date_Order         INT            NOT NULL,
    FK_Date_Delivery      INT            NOT NULL,
    FK_Date_Planned       INT            NOT NULL,
    FK_Distributor        INT            NOT NULL,
    FK_Product            INT            NOT NULL,
    FK_Geography          INT            NOT NULL,
    Order_Number          NVARCHAR(30)   NOT NULL,
    Qty_Ordered           INT            NOT NULL,
    Qty_Delivered         INT            NOT NULL,
    Qty_Refused           INT            NOT NULL  DEFAULT 0,
    Lead_Time_Days        INT            NOT NULL,
    Planned_LeadTime_Days INT            NOT NULL,
    Delay_Days            INT            NOT NULL  DEFAULT 0,
    OTIF_Flag             BIT            NOT NULL  DEFAULT 0,
    OnTime_Flag           BIT            NOT NULL  DEFAULT 0,
    InFull_Flag           BIT            NOT NULL  DEFAULT 0,
    Delivery_Status       NVARCHAR(50)   NOT NULL,
    Damage_Flag           BIT            NOT NULL  DEFAULT 0,
    CONSTRAINT PK_Fact_Delivery        PRIMARY KEY (Order_Number),
    CONSTRAINT FK_Delivery_DateOrder   FOREIGN KEY (FK_Date_Order)    REFERENCES dbo.Dim_Date(SK_Date),
    CONSTRAINT FK_Delivery_DateDeliv   FOREIGN KEY (FK_Date_Delivery) REFERENCES dbo.Dim_Date(SK_Date),
    CONSTRAINT FK_Delivery_DatePlan    FOREIGN KEY (FK_Date_Planned)  REFERENCES dbo.Dim_Date(SK_Date),
    CONSTRAINT FK_Delivery_Distrib     FOREIGN KEY (FK_Distributor)   REFERENCES dbo.Dim_Distributor(SK_Distributor),
    CONSTRAINT FK_Delivery_Product     FOREIGN KEY (FK_Product)       REFERENCES dbo.Dim_Product(SK_Product),
    CONSTRAINT FK_Delivery_Geo         FOREIGN KEY (FK_Geography)     REFERENCES dbo.Dim_Geography(SK_Geo)
);
GO

CREATE TABLE dbo.Fact_Production (
    FK_Date             INT            NOT NULL,
    FK_Site             INT            NOT NULL,
    FK_Product          INT            NOT NULL,
    Batch_Number        NVARCHAR(50)   NOT NULL,
    Shift               NVARCHAR(20)   NOT NULL,   -- Matin, Apres-midi, Nuit
    Volume_Produced_HL  DECIMAL(10,2)  NOT NULL,
    Volume_Planned_HL   DECIMAL(10,2)  NOT NULL,
    Waste_HL            DECIMAL(10,2)  NOT NULL  DEFAULT 0,
    Energy_kWh          DECIMAL(12,2)  NOT NULL,
    Water_HL            DECIMAL(10,2)  NOT NULL,
    OEE_Pct             DECIMAL(5,2)   NOT NULL,
    Availability_Pct    DECIMAL(5,2)   NOT NULL,
    Performance_Pct     DECIMAL(5,2)   NOT NULL,
    Quality_Pct         DECIMAL(5,2)   NOT NULL,
    Downtime_Hours      DECIMAL(6,2)   NOT NULL  DEFAULT 0,
    Downtime_Cause      NVARCHAR(200)  NULL,
    QC_Status           NVARCHAR(50)   NOT NULL,
    CONSTRAINT PK_Fact_Production      PRIMARY KEY (Batch_Number),
    CONSTRAINT FK_Production_Date      FOREIGN KEY (FK_Date)    REFERENCES dbo.Dim_Date(SK_Date),
    CONSTRAINT FK_Production_Site      FOREIGN KEY (FK_Site)    REFERENCES dbo.Dim_Site(SK_Site),
    CONSTRAINT FK_Production_Product   FOREIGN KEY (FK_Product) REFERENCES dbo.Dim_Product(SK_Product)
);
GO

PRINT '=== HeinekenDW : base et tables créées avec succès. ===';
GO
