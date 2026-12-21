
/*
================================================================================
    LAYER       : BRONZE
    PROCEDURE   : bronze.load_bronze
================================================================================

    DESCRIPTION :
    Cette procedure automatise le chargement des donnees provenant
    des systemes sources CRM et ERP vers la couche Bronze du Data Warehouse.

    OBJECTIFS :
    - Creer les tables Bronze si elles n'existent pas.
    - Centraliser les operations de chargement ETL.
    - Reinitialiser les tables avant chaque nouveau chargement.
    - Importer les donnees brutes depuis les fichiers CSV.
    - Suivre la duree de chargement de chaque table.
    - Mesurer la duree totale du processus ETL.
    - Gerer les erreurs avec TRY / CATCH.
    - Assurer la coherence des operations avec les transactions.

    SOURCE FILES :
    CRM : cust_info.csv, prd_info.csv, sales_details.csv
    ERP : CUST_AZ12.csv, LOC_A101.csv, PX_CAT_G1V2.csv

    LOADING STRATEGY :
    Full Load : les anciennes donnees sont supprimees avant
    chaque nouveau chargement.

================================================================================
*/


-- ==========================================
-- ETAPE 0 : SELECTIONNER LA DATABASE
-- ==========================================

USE DataWarehouse;
GO


-- ==========================================
-- ETAPE 1 : CREATION DU SCHEMA BRONZE
-- ==========================================

-- Creer le schema s'il n'existe pas deja.

IF SCHEMA_ID('bronze') IS NULL
    EXEC('CREATE SCHEMA bronze');
GO


-- ==========================================
-- ETAPE 2 : CREATION DES TABLES BRONZE
-- Creer les tables uniquement si elles n'existent pas.
-- ==========================================


-- 1. CRM CUSTOMER INFORMATION

IF OBJECT_ID('bronze.crm_cust_info', 'U') IS NULL
BEGIN
    CREATE TABLE bronze.crm_cust_info
    (
        cst_id INT,
        cst_key NVARCHAR(50),
        cst_firstname NVARCHAR(50),
        cst_lastname NVARCHAR(50),
        cst_marital_status NVARCHAR(10),
        cst_gndr NVARCHAR(10),
        cst_create_date DATE
    );

    PRINT 'Table created: bronze.crm_cust_info';
END;
GO


-- 2. CRM PRODUCT INFORMATION

IF OBJECT_ID('bronze.crm_prd_info', 'U') IS NULL
BEGIN
    CREATE TABLE bronze.crm_prd_info
    (
        prd_id INT,
        prd_key NVARCHAR(50),
        prd_nm NVARCHAR(100),
        prd_cost INT,
        prd_line NVARCHAR(10),
        prd_start_dt DATE,
        prd_end_dt DATE
    );

    PRINT 'Table created: bronze.crm_prd_info';
END;
GO


-- 3. CRM SALES DETAILS

IF OBJECT_ID('bronze.crm_sales_details', 'U') IS NULL
BEGIN
    CREATE TABLE bronze.crm_sales_details
    (
        sls_ord_num NVARCHAR(50),
        sls_prd_key NVARCHAR(50),
        sls_cust_id INT,
        sls_order_dt INT,
        sls_ship_dt INT,
        sls_due_dt INT,
        sls_sales INT,
        sls_quantity INT,
        sls_price INT
    );

    PRINT 'Table created: bronze.crm_sales_details';
END;
GO


-- 4. ERP CUSTOMER INFORMATION

IF OBJECT_ID('bronze.erp_cust_az12', 'U') IS NULL
BEGIN
    CREATE TABLE bronze.erp_cust_az12
    (
        CID NVARCHAR(50),
        BDATE DATE,
        GEN NVARCHAR(20)
    );

    PRINT 'Table created: bronze.erp_cust_az12';
END;
GO


-- 5. ERP CUSTOMER LOCATION

IF OBJECT_ID('bronze.erp_loc_a101', 'U') IS NULL
BEGIN
    CREATE TABLE bronze.erp_loc_a101
    (
        CID NVARCHAR(50),
        CNTRY NVARCHAR(50)
    );

    PRINT 'Table created: bronze.erp_loc_a101';
END;
GO


-- 6. ERP PRODUCT CATEGORIES

IF OBJECT_ID('bronze.erp_px_cat_g1v2', 'U') IS NULL
BEGIN
    CREATE TABLE bronze.erp_px_cat_g1v2
    (
        ID NVARCHAR(50),
        CAT NVARCHAR(50),
        SUBCAT NVARCHAR(100),
        MAINTENANCE NVARCHAR(10)
    );

    PRINT 'Table created: bronze.erp_px_cat_g1v2';
END;
GO


-- ==========================================
-- ETAPE 3 : CREATION DE LA STORED PROCEDURE
-- ==========================================

CREATE OR ALTER PROCEDURE bronze.load_bronze
AS
BEGIN

    -- Eviter l'affichage des messages du nombre de lignes affectees.
    SET NOCOUNT ON;


    -- Variables pour suivre la duree du chargement.
    DECLARE @batch_start_time DATETIME2;
    DECLARE @batch_end_time DATETIME2;
    DECLARE @table_start_time DATETIME2;
    DECLARE @table_end_time DATETIME2;


    -- Enregistrer le debut du processus ETL.
    SET @batch_start_time = SYSDATETIME();


    BEGIN TRY

        -- Demarrer une transaction pour securiser le chargement.
        BEGIN TRANSACTION;

        PRINT '==========================================';
        PRINT 'STARTING BRONZE LOADING';
        PRINT '==========================================';


        -- ==========================================
        -- ETAPE 3.1 : CHARGER LES DONNEES CRM
        -- ==========================================


        -- 1. CRM CUSTOMER INFORMATION

        SET @table_start_time = SYSDATETIME();

        PRINT '>> Truncating Table: bronze.crm_cust_info';

        TRUNCATE TABLE bronze.crm_cust_info;

        PRINT '>> Inserting Data Into: bronze.crm_cust_info';

        BULK INSERT bronze.crm_cust_info
        FROM 'C:\sql\dwh_project\01_datasets\source_crm\cust_info.csv'
        WITH (
            FIRSTROW = 2,
            FIELDTERMINATOR = ',',
            ROWTERMINATOR = '0x0d0a',
            TABLOCK
        );

        SET @table_end_time = SYSDATETIME();

        PRINT '>> Load Duration: ' +
            CAST(
                CAST(
                    DATEDIFF_BIG(
                        MILLISECOND,
                        @table_start_time,
                        @table_end_time
                    ) / 1000.0 AS DECIMAL(10,3)
                ) AS NVARCHAR(20)
            ) + ' seconds';

        PRINT '>> --------------';


        -- 2. CRM PRODUCT INFORMATION

        SET @table_start_time = SYSDATETIME();

        PRINT '>> Truncating Table: bronze.crm_prd_info';

        TRUNCATE TABLE bronze.crm_prd_info;

        PRINT '>> Inserting Data Into: bronze.crm_prd_info';

        BULK INSERT bronze.crm_prd_info
        FROM 'C:\sql\dwh_project\01_datasets\source_crm\prd_info.csv'
        WITH (
            FIRSTROW = 2,
            FIELDTERMINATOR = ',',
            ROWTERMINATOR = '0x0d0a',
            TABLOCK
        );

        SET @table_end_time = SYSDATETIME();

        PRINT '>> Load Duration: ' +
            CAST(
                CAST(
                    DATEDIFF_BIG(
                        MILLISECOND,
                        @table_start_time,
                        @table_end_time
                    ) / 1000.0 AS DECIMAL(10,3)
                ) AS NVARCHAR(20)
            ) + ' seconds';

        PRINT '>> --------------';


        -- 3. CRM SALES DETAILS

        SET @table_start_time = SYSDATETIME();

        PRINT '>> Truncating Table: bronze.crm_sales_details';

        TRUNCATE TABLE bronze.crm_sales_details;

        PRINT '>> Inserting Data Into: bronze.crm_sales_details';

        BULK INSERT bronze.crm_sales_details
        FROM 'C:\sql\dwh_project\01_datasets\source_crm\sales_details.csv'
        WITH (
            FIRSTROW = 2,
            FIELDTERMINATOR = ',',
            ROWTERMINATOR = '0x0d0a',
            TABLOCK
        );

        SET @table_end_time = SYSDATETIME();

        PRINT '>> Load Duration: ' +
            CAST(
                CAST(
                    DATEDIFF_BIG(
                        MILLISECOND,
                        @table_start_time,
                        @table_end_time
                    ) / 1000.0 AS DECIMAL(10,3)
                ) AS NVARCHAR(20)
            ) + ' seconds';

        PRINT '>> --------------';


        -- ==========================================
        -- ETAPE 3.2 : CHARGER LES DONNEES ERP
        -- ==========================================


        -- 4. ERP CUSTOMER INFORMATION

        SET @table_start_time = SYSDATETIME();

        PRINT '>> Truncating Table: bronze.erp_cust_az12';

        TRUNCATE TABLE bronze.erp_cust_az12;

        PRINT '>> Inserting Data Into: bronze.erp_cust_az12';

        BULK INSERT bronze.erp_cust_az12
        FROM 'C:\sql\dwh_project\01_datasets\source_erp\CUST_AZ12.csv'
        WITH (
            FIRSTROW = 2,
            FIELDTERMINATOR = ',',
            ROWTERMINATOR = '0x0d0a',
            TABLOCK
        );

        SET @table_end_time = SYSDATETIME();

        PRINT '>> Load Duration: ' +
            CAST(
                CAST(
                    DATEDIFF_BIG(
                        MILLISECOND,
                        @table_start_time,
                        @table_end_time
                    ) / 1000.0 AS DECIMAL(10,3)
                ) AS NVARCHAR(20)
            ) + ' seconds';

        PRINT '>> --------------';


        -- 5. ERP CUSTOMER LOCATION

        SET @table_start_time = SYSDATETIME();

        PRINT '>> Truncating Table: bronze.erp_loc_a101';

        TRUNCATE TABLE bronze.erp_loc_a101;

        PRINT '>> Inserting Data Into: bronze.erp_loc_a101';

        BULK INSERT bronze.erp_loc_a101
        FROM 'C:\sql\dwh_project\01_datasets\source_erp\LOC_A101.csv'
        WITH (
            FIRSTROW = 2,
            FIELDTERMINATOR = ',',
            ROWTERMINATOR = '0x0d0a',
            TABLOCK
        );

        SET @table_end_time = SYSDATETIME();

        PRINT '>> Load Duration: ' +
            CAST(
                CAST(
                    DATEDIFF_BIG(
                        MILLISECOND,
                        @table_start_time,
                        @table_end_time
                    ) / 1000.0 AS DECIMAL(10,3)
                ) AS NVARCHAR(20)
            ) + ' seconds';

        PRINT '>> --------------';


        -- 6. ERP PRODUCT CATEGORIES

        SET @table_start_time = SYSDATETIME();

        PRINT '>> Truncating Table: bronze.erp_px_cat_g1v2';

        TRUNCATE TABLE bronze.erp_px_cat_g1v2;

        PRINT '>> Inserting Data Into: bronze.erp_px_cat_g1v2';

        BULK INSERT bronze.erp_px_cat_g1v2
        FROM 'C:\sql\dwh_project\01_datasets\source_erp\PX_CAT_G1V2.csv'
        WITH (
            FIRSTROW = 2,
            FIELDTERMINATOR = ',',
            ROWTERMINATOR = '0x0d0a',
            TABLOCK
        );

        SET @table_end_time = SYSDATETIME();

        PRINT '>> Load Duration: ' +
            CAST(
                CAST(
                    DATEDIFF_BIG(
                        MILLISECOND,
                        @table_start_time,
                        @table_end_time
                    ) / 1000.0 AS DECIMAL(10,3)
                ) AS NVARCHAR(20)
            ) + ' seconds';

        PRINT '>> --------------';


        -- ==========================================
        -- ETAPE 4 : VALIDER LE CHARGEMENT
        -- ==========================================

        -- Confirmer toutes les operations.
        COMMIT TRANSACTION;


        -- Enregistrer la fin du processus ETL.
        SET @batch_end_time = SYSDATETIME();

        PRINT '==========================================';
        PRINT 'BRONZE LOADING COMPLETED SUCCESSFULLY';

        PRINT '>> Total Load Duration: ' +
            CAST(
                CAST(
                    DATEDIFF_BIG(
                        MILLISECOND,
                        @batch_start_time,
                        @batch_end_time
                    ) / 1000.0 AS DECIMAL(10,3)
                ) AS NVARCHAR(20)
            ) + ' seconds';

        PRINT '==========================================';


    END TRY


    -- ==========================================
    -- ETAPE 5 : GESTION DES ERREURS
    -- ==========================================

    BEGIN CATCH

        -- Annuler la transaction en cas d'erreur.
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        -- Afficher les informations relatives a l'erreur.
        PRINT '==========================================';
        PRINT 'ERROR OCCURRED DURING BRONZE LOADING';
        PRINT '==========================================';

        PRINT 'Error Number: ' +
            CAST(ERROR_NUMBER() AS NVARCHAR(10));

        PRINT 'Error Message: ' + ERROR_MESSAGE();

        PRINT 'Error Line: ' +
            CAST(ERROR_LINE() AS NVARCHAR(10));

        PRINT 'Error Procedure: ' +
            ISNULL(ERROR_PROCEDURE(), 'N/A');

        PRINT '==========================================';

        -- Transmettre l'erreur a SQL Server.
        THROW;

    END CATCH

END;
GO


-- ==========================================
-- ETAPE 6 : EXECUTION DE LA PROCEDURE
-- ==========================================

EXEC bronze.load_bronze;
GO


-- ==========================================
-- ETAPE 7 : VERIFICATION DU NOMBRE DE LIGNES
-- ==========================================

SELECT 'crm_cust_info' AS table_name, COUNT(*) AS total_rows
FROM bronze.crm_cust_info

UNION ALL

SELECT 'crm_prd_info', COUNT(*)
FROM bronze.crm_prd_info

UNION ALL

SELECT 'crm_sales_details', COUNT(*)
FROM bronze.crm_sales_details

UNION ALL

SELECT 'erp_cust_az12', COUNT(*)
FROM bronze.erp_cust_az12

UNION ALL

SELECT 'erp_loc_a101', COUNT(*)
FROM bronze.erp_loc_a101

UNION ALL

SELECT 'erp_px_cat_g1v2', COUNT(*)
FROM bronze.erp_px_cat_g1v2;

GO
