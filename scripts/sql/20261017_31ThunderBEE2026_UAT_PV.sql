-- Target: 31ThunderBEE2026_UAT. Creates PV_H and PV_D tables atomically.
-- Existing tables are intentionally rejected; inspect their schema before adapting.
USE [31ThunderBEE2026_UAT];
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET ANSI_NULL_DFLT_ON ON;
SET XACT_ABORT ON;
GO
IF DB_NAME() <> N'31ThunderBEE2026_UAT'
    THROW 51000, 'Incorrect target database.', 1;
IF @@TRANCOUNT <> 0
    THROW 51001, 'Run outside an existing transaction.', 1;
BEGIN TRY
    BEGIN TRANSACTION;
    IF OBJECT_ID(N'dbo.PV_H') IS NOT NULL OR OBJECT_ID(N'dbo.PV_D') IS NOT NULL
        THROW 51002, 'A target object already exists. Inspect its schema before applying.', 1;

    -- 1. Create PV_H (Header Table)
    CREATE TABLE dbo.PV_H (
        Doc_Id int IDENTITY(1,1) NOT NULL,
        Comp_Id int NULL,
        AP_Code nvarchar(20) NULL,
        EmpName nvarchar(100) NULL,
        Contact_Name nvarchar(200) NULL,
        Contact_Phone nvarchar(50) NULL,
        Doc_No nvarchar(50) NOT NULL,
        Doc_Date datetime NULL,
        DOC_TYPE_CODE nvarchar(10) NULL,
        PURPOSE_CODE nvarchar(10) NULL,
        Doc_Currency nvarchar(8) NULL,
        IsVat tinyint NULL,
        VAT_PERCENT decimal(5,2) NULL,
        BILL_DISC_KIND nvarchar(10) NULL,
        Discount_Value decimal(18,4) NULL,
        VENDOR_ADDRESS nvarchar(500) NULL,
        DELIVERY_SITE nvarchar(200) NULL,
        WARRANTY_CODE nvarchar(20) NULL,
        REF_PO_NO nvarchar(50) NULL,
        Ref_DocDate datetime NULL,
        PAYMENT_TERM_CODE nvarchar(500) NULL,
        DELIVERY_TERM_CODE nvarchar(20) NULL,
        SUBTOTAL decimal(18,4) NULL,
        BILL_DISC_AMT decimal(18,4) NULL,
        AFTER_DISCOUNT decimal(18,4) NULL,
        VAT_AMOUNT decimal(18,4) NULL,
        GRAND_TOTAL decimal(18,4) NULL,
        REMARK nvarchar(500) NULL,
        DOC_STATUS int NULL,
        STATUS_REASON nvarchar(500) NULL,
        REF_QT_NO nvarchar(50) NULL,
        PROJECT_NAME nvarchar(200) NULL,
        PAY_TO nvarchar(200) NULL,
        BANK_ACCOUNT nvarchar(100) NULL,
        REF_PO_ID bigint NULL,
        REF_PO_KIND nvarchar(10) NULL,
        Created_By_Id int NULL,
        Created_By_Name nvarchar(200) NULL,
        Update_By_Id int NULL,
        Update_By_Name nvarchar(200) NULL,
        UPDATED_BY_ID int NULL,
        UPDATED_BY_NAME nvarchar(200) NULL,
        Created_Date datetime2 NULL,
        Update_Date datetime2 NULL,
        PAID_BY nvarchar(255) NULL,
        CONSTRAINT PK_PV_H PRIMARY KEY (Doc_Id)
    );

    CREATE UNIQUE INDEX UQ_PV_H_Doc_No ON dbo.PV_H (Doc_No);

    ALTER TABLE dbo.PV_H ADD CONSTRAINT DF_PV_H_Comp_Id DEFAULT ((1)) FOR Comp_Id;
    ALTER TABLE dbo.PV_H ADD CONSTRAINT DF_PV_H_Doc_Currency DEFAULT (N'THB') FOR Doc_Currency;
    ALTER TABLE dbo.PV_H ADD CONSTRAINT DF_PV_H_IsVat DEFAULT ((0)) FOR IsVat;
    ALTER TABLE dbo.PV_H ADD CONSTRAINT DF_PV_H_VAT_PERCENT DEFAULT ((0)) FOR VAT_PERCENT;
    ALTER TABLE dbo.PV_H ADD CONSTRAINT DF_PV_H_BILL_DISC_KIND DEFAULT (N'amount') FOR BILL_DISC_KIND;
    ALTER TABLE dbo.PV_H ADD CONSTRAINT DF_PV_H_Discount_Value DEFAULT ((0)) FOR Discount_Value;
    ALTER TABLE dbo.PV_H ADD CONSTRAINT DF_PV_H_SUBTOTAL DEFAULT ((0)) FOR SUBTOTAL;
    ALTER TABLE dbo.PV_H ADD CONSTRAINT DF_PV_H_BILL_DISC_AMT DEFAULT ((0)) FOR BILL_DISC_AMT;
    ALTER TABLE dbo.PV_H ADD CONSTRAINT DF_PV_H_AFTER_DISCOUNT DEFAULT ((0)) FOR AFTER_DISCOUNT;
    ALTER TABLE dbo.PV_H ADD CONSTRAINT DF_PV_H_VAT_AMOUNT DEFAULT ((0)) FOR VAT_AMOUNT;
    ALTER TABLE dbo.PV_H ADD CONSTRAINT DF_PV_H_GRAND_TOTAL DEFAULT ((0)) FOR GRAND_TOTAL;
    ALTER TABLE dbo.PV_H ADD CONSTRAINT DF_PV_H_DOC_STATUS DEFAULT ((1)) FOR DOC_STATUS;
    ALTER TABLE dbo.PV_H ADD CONSTRAINT DF_PV_H_Created_Date DEFAULT (sysutcdatetime()) FOR Created_Date;
    ALTER TABLE dbo.PV_H ADD CONSTRAINT DF_PV_H_Update_Date DEFAULT (sysutcdatetime()) FOR Update_Date;

    -- 2. Create PV_D (Detail Table)
    CREATE TABLE dbo.PV_D (
        Doc_D_Id int IDENTITY(1,1) NOT NULL,
        Doc_Id int NOT NULL,
        Doc_No nvarchar(50) NULL,
        Line_No int NULL,
        Item_Id int NULL,
        SKU nvarchar(50) NULL,
        Item_Name nvarchar(255) NULL,
        Name_Internal nvarchar(500) NULL,
        Item_Unit nvarchar(50) NULL,
        Item_Qty decimal(18,4) NULL,
        Item_Price_Unit decimal(18,4) NULL,
        Line_Disc_Kind nvarchar(10) NULL,
        Line_Discount decimal(18,4) NULL,
        Line_Amt decimal(18,4) NULL,
        Line_Type nvarchar(20) NULL,
        Item_Type nvarchar(20) NULL,
        CONSTRAINT PK_PV_D PRIMARY KEY (Doc_D_Id),
        CONSTRAINT FK_PV_D_PV_H FOREIGN KEY (Doc_Id) REFERENCES dbo.PV_H (Doc_Id)
    );

    CREATE INDEX IX_PV_D_DocID ON dbo.PV_D (Doc_Id);
    CREATE INDEX IX_PV_D_DocNo ON dbo.PV_D (Doc_No);

    ALTER TABLE dbo.PV_D ADD CONSTRAINT DF_PV_D_Item_Id DEFAULT ((0)) FOR Item_Id;
    ALTER TABLE dbo.PV_D ADD CONSTRAINT DF_PV_D_Item_Qty DEFAULT ((0)) FOR Item_Qty;
    ALTER TABLE dbo.PV_D ADD CONSTRAINT DF_PV_D_Item_Price_Unit DEFAULT ((0)) FOR Item_Price_Unit;
    ALTER TABLE dbo.PV_D ADD CONSTRAINT DF_PV_D_Line_Disc_Kind DEFAULT (N'%') FOR Line_Disc_Kind;
    ALTER TABLE dbo.PV_D ADD CONSTRAINT DF_PV_D_Line_Discount DEFAULT ((0)) FOR Line_Discount;
    ALTER TABLE dbo.PV_D ADD CONSTRAINT DF_PV_D_Line_Amt DEFAULT ((0)) FOR Line_Amt;
    ALTER TABLE dbo.PV_D ADD CONSTRAINT DF_PV_D_Line_Type DEFAULT (N'normal') FOR Line_Type;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO
