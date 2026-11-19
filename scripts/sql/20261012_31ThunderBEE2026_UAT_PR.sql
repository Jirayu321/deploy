-- Creates the supplied PR tables atomically. Existing objects cause an error.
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
    IF OBJECT_ID(N'dbo.PR_H') IS NOT NULL OR OBJECT_ID(N'dbo.PR_D') IS NOT NULL
        THROW 51002, 'A target object already exists. Inspect its schema before applying.', 1;
CREATE TABLE dbo."PR_H"(
     "Doc_Id" int IDENTITY(1,1) NOT NULL,
    "Doc_Version" int NOT NULL,
    "Comp_Id" int NOT NULL,
    "Req_Dept" int,
    "AP_ID" int,
    "AP_Code" varchar(20),
    "PR_By_Id" int,
    "PR_By_Name" varchar(255),
    "PR_By_Position" varchar(255),
    "Contact_Name" varchar(255),
    "Contact_Phone" varchar(50),
    "Doc_No" varchar(20),
    "Doc_Rev" int,
    "Doc_Date" datetime,
    "Doc_DueDate" datetime,
    "Doc_Status" int,
    "Doc_SEQ" varchar(20),
    "Doc_Code" int,
    "Doc_Type" int,
    "DOC_TYPE_CODE" varchar(32),
    "DOC_TYPE_DESCRIPTION" nvarchar(255),
    "Doc_Currency" varchar(5),
    "Doc_For" int,
    "Doc_Is_PRC" varchar(1),
    "Doc_Is_PO" int,
    "Doc_Shipment" varchar(255),
    "Doc_Delivery" varchar(255),
    "Ref_DocID" int,
    "Ref_Doc" varchar(20),
    "Ref_DocDate" datetime,
    "Ref_ProjectID" int,
    "Ref_ProjectNo" varchar(20),
    "Transport_Type" int,
    "Doc_Remark1" nvarchar(2000),
    "Doc_Remark2" nvarchar(2000),
    "REMARK" nvarchar(max),
    "Attention_To" varchar(255),
    "Project" varchar(255),
    "Subject" varchar(255),
    "Action_Hold" int,
    "Discount_Value" numeric(18,2),
    "Discount_Value_Type" int,
    "Discount_Cash" numeric(18,2),
    "Discount_Cash_Type" int,
    "Discount_Transport" numeric(18,2),
    "Discount_Transport_Type" int,
    "IsVat" int,
    "VAT_INCLUSIVE" bit,
    "VAT_PERCENT" decimal(6,2),
    "PAYMENT_TERM_CODE" nvarchar(500),
    "PAYMENT_TERM_DESCRIPTION" nvarchar(255),
    "CreditTermDay" int,
    "CreditTerm1Day" int,
    "CreditTerm1Remark" varchar(50),
    "CreditTerm2Remark" varchar(50),
    "Payment_Text" varchar(255),
    "Payment_Text2" varchar(255),
    "ACC_Code" varchar(20),
    "PURPOSE_CODE" varchar(32),
    "PURPOSE_DESCRIPTION" nvarchar(255),
    "WARRANTY_CODE" varchar(32),
    "WARRANTY_DAYS" int,
    "WARRANTY_DESCRIPTION" nvarchar(500),
    "DELIVERY_DATE" date,
    "DELIVERY_TERM_CODE" varchar(32),
    "DELIVERY_TERM_DESCRIPTION" nvarchar(255),
    "DELIVERY_SITE" nvarchar(500),
    "VENDOR_CODE" varchar(32),
    "VENDOR_NAME" varchar(200),
    "VENDOR_ADDRESS" nvarchar(500),
    "Validity_day" varchar(100),
    "Validity_day_DESCRIPTION" nvarchar(255),
    "Validity_Days" int,
    "Validity_Date" date,
    "REF_PO_NO" varchar(64),
    "REF_PO_DATE" date,
    "REF_QT_NO" varchar(64),
    "REF_QT_DATE" date,
    "SUBTOTAL" decimal(18,4) NOT NULL,
    "BILL_DISC_AMT" decimal(18,4) NOT NULL,
    "BILL_DISC_KIND" varchar(8),
    "BILL_DISCOUNT" decimal(18,4),
    "AFTER_DISCOUNT" decimal(18,4) NOT NULL,
    "VAT_AMOUNT" decimal(18,4) NOT NULL,
    "GRAND_TOTAL" decimal(18,4) NOT NULL,
    "Approved_Memo" nvarchar(100),
    "Printed_Status" varchar(1),
    "Printed_Date" datetime,
    "Printed_By_ID" varchar(50),
    "Printed_By_Name" varchar(50),
    "Created_Date" datetime,
    "Created_By_Id" int,
    "Created_By_Name" varchar(50),
    "Update_Date" datetime,
    "Update_By_Id" int,
    "Update_By_Name" varchar(50),
    "Approved_Date" datetime,
    "Approved_By_Id" int,
    "Approved_By_Name" varchar(50),
    "STATUS_REASON" nvarchar(500),
    "Cancel_Date" datetime,
    "Cancel_By_Id" int,
    "Cancel_By_Name" varchar(50) ,
    PRIMARY KEY(Doc_Id) 
); 
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PR_H', 
@level2type = N'Column', @level2name = 'Doc_Id',
@name = N'MS_Description', @value = N'Running ID';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PR_H', 
@level2type = N'Column', @level2name = 'Req_Dept',
@name = N'MS_Description', @value = N'แผนกที่ขอชื้อ';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PR_H', 
@level2type = N'Column', @level2name = 'AP_ID',
@name = N'MS_Description', @value = N'FK อ้างอิงไปหาเจ้าหนี้ Tb_Set_AP.AP_Id';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PR_H', 
@level2type = N'Column', @level2name = 'AP_Code',
@name = N'MS_Description', @value = N'อ้างอิง รหัสเจ้าหนี้ Tb_Set_AP.AP_Code';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PR_H', 
@level2type = N'Column', @level2name = 'PR_By_Id',
@name = N'MS_Description', @value = N'id พนักงานที่ขอซื้อ';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PR_H', 
@level2type = N'Column', @level2name = 'Doc_No',
@name = N'MS_Description', @value = N'เลขเอกสาร PR6706000X เป็นต้น';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PR_H', 
@level2type = N'Column', @level2name = 'Doc_Date',
@name = N'MS_Description', @value = N'วันที่เอกสาร เลือกเองได้';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PR_H', 
@level2type = N'Column', @level2name = 'Doc_DueDate',
@name = N'MS_Description', @value = N'วันที่ต้องชำระ';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PR_H', 
@level2type = N'Column', @level2name = 'Doc_Status',
@name = N'MS_Description', @value = N'1 รออนุมัติ 2อนุมัติ 3ไม่อนุมัติ  13ยกเลิก';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PR_H', 
@level2type = N'Column', @level2name = 'Doc_SEQ',
@name = N'MS_Description', @value = N'240704160101135   Formatdatetime(''YYMMDDHHMMSSZZZ'',Now)';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PR_H', 
@level2type = N'Column', @level2name = 'Doc_Code',
@name = N'MS_Description', @value = N'รหัสเอกสาร PR = 1';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PR_H', 
@level2type = N'Column', @level2name = 'Doc_Type',
@name = N'MS_Description', @value = N'1 สินค้า 2 บริการ 3 โปรเจค 4 ของขวัญ 5 โอที';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PR_H', 
@level2type = N'Column', @level2name = 'Doc_For',
@name = N'MS_Description', @value = N'1 ซื้อมาเพื่อใช้  2 ซื้อมาเพื่อขาย';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PR_H', 
@level2type = N'Column', @level2name = 'Doc_Is_PRC',
@name = N'MS_Description', @value = N'สถานะว่า มีใบรับสินค้ารึยัง Y=รับแล้ว N=ยังไม่รับ  Default N ไว้';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PR_H', 
@level2type = N'Column', @level2name = 'Doc_Is_PO',
@name = N'MS_Description', @value = N'สถานะว่าถูกนำไปออก PO รึยัง 1=ออกแล้ว 0=ยังไม่ออก PO Default 0 ไว้';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PR_H', 
@level2type = N'Column', @level2name = 'Ref_DocID',
@name = N'MS_Description', @value = N'id อ้างอิงเอกสารต้นทาง ( ถ้ามี )';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PR_H', 
@level2type = N'Column', @level2name = 'Ref_Doc',
@name = N'MS_Description', @value = N'เลขอ้างอิงเอกสารต้นทาง ( ถ้ามี )';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PR_H', 
@level2type = N'Column', @level2name = 'Ref_DocDate',
@name = N'MS_Description', @value = N'วันที่อ้างอิงเอกสารต้นทาง ( ถ้ามี )';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PR_H', 
@level2type = N'Column', @level2name = 'Ref_ProjectID',
@name = N'MS_Description', @value = N'id อ้างอิงโปรเจค';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PR_H', 
@level2type = N'Column', @level2name = 'Ref_ProjectNo',
@name = N'MS_Description', @value = N'เลขอ้างอิงโปรเจค';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PR_H', 
@level2type = N'Column', @level2name = 'Transport_Type',
@name = N'MS_Description', @value = N'วิธีจัดส่ง 1รับเอง/2ผู้ขายส่ง/3ส่งผ่านผู้ให้บริการ';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PR_H', 
@level2type = N'Column', @level2name = 'Action_Hold',
@name = N'MS_Description', @value = N'สถานะการ Hold เอกสาร Default = 0 ไว้ก่อน';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PR_H', 
@level2type = N'Column', @level2name = 'Discount_Value',
@name = N'MS_Description', @value = N'ส่วนลดมูลค่า';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PR_H', 
@level2type = N'Column', @level2name = 'Discount_Value_Type',
@name = N'MS_Description', @value = N'1= ลดเป็นบาท  2=ลดเป็น %';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PR_H', 
@level2type = N'Column', @level2name = 'Discount_Cash_Type',
@name = N'MS_Description', @value = N'1= ลดเป็นบาท  2=ลดเป็น %';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PR_H', 
@level2type = N'Column', @level2name = 'Discount_Transport_Type',
@name = N'MS_Description', @value = N'1= ลดเป็นบาท  2=ลดเป็น %';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PR_H', 
@level2type = N'Column', @level2name = 'IsVat',
@name = N'MS_Description', @value = N'1= vat 2=ไม่ vat';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PR_H', 
@level2type = N'Column', @level2name = 'ACC_Code',
@name = N'MS_Description', @value = N'รหัสบัญชี ยังไม่รู้ ใส่เป็น 0000 ไว้ก่อน';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PR_H', 
@level2type = N'Column', @level2name = 'VENDOR_NAME',
@name = N'MS_Description', @value = N'ยังไม่มีข้อมูลจะใส่ สร้างฟิวด์ไว้ก่อนเฉยๆ';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PR_H', 
@level2type = N'Column', @level2name = 'Approved_Memo',
@name = N'MS_Description', @value = N'หมายเหตุผู้อนุมัติรายการ อัพเดทมาจาก Web';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PR_H', 
@level2type = N'Column', @level2name = 'Printed_Status',
@name = N'MS_Description', @value = N'N ยังไม่ปริ้น Y ปริ้นแล้ว Default = N ไว้';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PR_H', 
@level2type = N'Column', @level2name = 'Created_Date',
@name = N'MS_Description', @value = N'วันที่สร้างเอกสาร';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PR_H', 
@level2type = N'Column', @level2name = 'Created_By_Id',
@name = N'MS_Description', @value = N'id คนสร้างเอกสาร';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PR_H', 
@level2type = N'Column', @level2name = 'Created_By_Name',
@name = N'MS_Description', @value = N'ผู้สร้างเอกสาร'; 
ALTER TABLE "dbo"."PR_H" ADD CONSTRAINT [DF_PR_H_Doc_Version] DEFAULT ((1)) FOR "Doc_Version";
ALTER TABLE "dbo"."PR_H" ADD CONSTRAINT [DF_PR_H_Req_Dept] DEFAULT (NULL) FOR "Req_Dept";
ALTER TABLE "dbo"."PR_H" ADD CONSTRAINT [DF_PR_H_Doc_Currency] DEFAULT (N'THB') FOR "Doc_Currency";
ALTER TABLE "dbo"."PR_H" ADD CONSTRAINT [DF_PR_H_Discount_Value] DEFAULT ((0)) FOR "Discount_Value";
ALTER TABLE "dbo"."PR_H" ADD CONSTRAINT [DF_PR_H_VAT_INCLUSIVE] DEFAULT ((0)) FOR "VAT_INCLUSIVE";
ALTER TABLE "dbo"."PR_H" ADD CONSTRAINT [DF_PR_H_SUBTOTAL] DEFAULT ((0)) FOR "SUBTOTAL";
ALTER TABLE "dbo"."PR_H" ADD CONSTRAINT [DF_PR_H_BILL_DISC_AMT] DEFAULT ((0)) FOR "BILL_DISC_AMT";
ALTER TABLE "dbo"."PR_H" ADD CONSTRAINT [DF_PR_H_AFTER_DISCOUNT] DEFAULT ((0)) FOR "AFTER_DISCOUNT";
ALTER TABLE "dbo"."PR_H" ADD CONSTRAINT [DF_PR_H_VAT_AMOUNT] DEFAULT ((0)) FOR "VAT_AMOUNT";
ALTER TABLE "dbo"."PR_H" ADD CONSTRAINT [DF_PR_H_GRAND_TOTAL] DEFAULT ((0)) FOR "GRAND_TOTAL";
CREATE TABLE dbo.PR_D (
    DT_Id int IDENTITY(1,1) NOT NULL,
    Doc_ID int NOT NULL,
    [Line] int NOT NULL,
    Item_Id int NOT NULL,
    Item_Code varchar(20),
    Item_Name varchar(200),
    Item_Qty numeric(18,2),
    Item_Unit varchar(10),
    Item_Price_Unit numeric(18,2),
    Item_Discount numeric(18,2),
    Item_DisType int,
    Item_Total numeric(18,2),
    Item_Status int,
    WH_ID int,
    Zone_ID int,
    LT_ID int,
    DS_SEQ varchar(20),
    Item_Desc varchar(500),
    VAT_INCLUSIVE bit,
    Item_Warranty nvarchar(200)
);
CREATE INDEX IX_PR_D ON dbo.PR_D (DT_Id);
EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'Running ID ของ PR_D', @level0type=N'Schema', @level0name=N'dbo', @level1type=N'Table', @level1name=N'PR_D', @level2type=N'Column', @level2name=N'DT_Id';
EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'FK ไป Doc_Id ของ PR_H', @level0type=N'Schema', @level0name=N'dbo', @level1type=N'Table', @level1name=N'PR_D', @level2type=N'Column', @level2name=N'Doc_ID';
EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'ยอดส่วนลด', @level0type=N'Schema', @level0name=N'dbo', @level1type=N'Table', @level1name=N'PR_D', @level2type=N'Column', @level2name=N'Item_Discount';
EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'ประเภทส่วนลดแต่ละรายการ 1= ลดเป็นบาท  2=ลดเป็น %', @level0type=N'Schema', @level0name=N'dbo', @level1type=N'Table', @level1name=N'PR_D', @level2type=N'Column', @level2name=N'Item_DisType';
EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'ยอดรวม หลังจากหัดส่วนลด แต่ละรายการ', @level0type=N'Schema', @level0name=N'dbo', @level1type=N'Table', @level1name=N'PR_D', @level2type=N'Column', @level2name=N'Item_Total';
EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'สถานะของ Item Default 1 ไว้', @level0type=N'Schema', @level0name=N'dbo', @level1type=N'Table', @level1name=N'PR_D', @level2type=N'Column', @level2name=N'Item_Status';
EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'FK WH_Id ไปที่ Tb_Set_WH', @level0type=N'Schema', @level0name=N'dbo', @level1type=N'Table', @level1name=N'PR_D', @level2type=N'Column', @level2name=N'WH_ID';
EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'Default = 1 ไว้', @level0type=N'Schema', @level0name=N'dbo', @level1type=N'Table', @level1name=N'PR_D', @level2type=N'Column', @level2name=N'Zone_ID';
EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'Default = 1 ไว้', @level0type=N'Schema', @level0name=N'dbo', @level1type=N'Table', @level1name=N'PR_D', @level2type=N'Column', @level2name=N'LT_ID';
    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO
