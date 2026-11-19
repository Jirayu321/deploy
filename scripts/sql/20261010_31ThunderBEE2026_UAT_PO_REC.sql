-- Target: 31ThunderBEE2026_UAT. Creates the four supplied tables atomically.
-- Existing tables are intentionally rejected; inspect their schema before adapting.
-- REC_H string defaults '(NULL)' are preserved exactly as supplied.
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
    IF OBJECT_ID(N'dbo.PO_H') IS NOT NULL OR OBJECT_ID(N'dbo.PO_D') IS NOT NULL
       OR OBJECT_ID(N'dbo.REC_H') IS NOT NULL OR OBJECT_ID(N'dbo.REC_D') IS NOT NULL
        THROW 51002, 'A target table already exists. Inspect existing schema before applying.', 1;
    IF OBJECT_ID(N'dbo.Tb_Set_WH', N'U') IS NULL
        THROW 51003, 'Required table dbo.Tb_Set_WH does not exist.', 1;
CREATE TABLE dbo."PO_H"(
     "Doc_Id" int IDENTITY(1,1) NOT NULL,
    "Doc_Version" int NOT NULL,
    "Comp_Id" int NOT NULL,
    "Req_Dept" int,
    "PO_Dept" int,
    "AP_ID" int,
    "AP_Code" varchar(20),
    "ACC_Code" varchar(20),
    "PO_By_id" int,
    "PO_By_Name" varchar(255),
    "PO_By_Position" varchar(255),
    "Doc_No" varchar(20),
    "Doc_Rev" int,
    "Doc_Date" datetime,
    "Doc_DueDate" datetime,
    "Doc_Status" int,
    "Doc_Status_Paid" int,
    "Doc_Status_Receive" int,
    "Doc_SEQ" varchar(20),
    "Doc_Code" varchar(10),
    "Doc_Type" int,
    "DOC_TYPE_CODE" varchar(32),
    "DOC_TYPE_DESCRIPTION" nvarchar(255),
    "Doc_Currency" varchar(5),
    "Doc_For" int,
    "Doc_Is_PRC" varchar(1),
    "Doc_Shipment" varchar(255),
    "Doc_Delivery" varchar(255),
    "Ref_DocID" int,
    "Ref_Doc" varchar(20),
    "Ref_DocDate" datetime,
    "Ref_ProjectID" int,
    "Ref_ProjectNo" varchar(20),
    "Transport_Type" int,
    "Contact_Name" varchar(255),
    "Contact_Phone" varchar(50),
    "Doc_Remark1" nvarchar(255),
    "Doc_Remark2" nvarchar(255),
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
    "PURPOSE_CODE" varchar(32),
    "PURPOSE_DESCRIPTION" nvarchar(255),
    "WARRANTY_CODE" varchar(32),
    "WARRANTY_DAYS" int,
    "WARRANTY_DESCRIPTION" nvarchar(255),
    "DELIVERY_DATE" date,
    "DELIVERY_TERM_CODE" varchar(32),
    "DELIVERY_TERM_DESCRIPTION" nvarchar(255),
    "DELIVERY_SITE" nvarchar(500),
    "VENDOR_CODE" varchar(20),
    "VENDOR_NAME" nvarchar(200),
    "VENDOR_ADDRESS" nvarchar(500),
    "Validity_day" varchar(100),
    "Validity_day_DESCRIPTION" nvarchar(255),
    "Validity_Days" int,
    "Validity_Date" date,
    "PO_Ref" varchar(255),
    "PO_Term_Payment" varchar(255),
    "PO_Deliver_Time" varchar(255),
    "REF_PR_NO" varchar(64),
    "SUBTOTAL" decimal(18,4) NOT NULL,
    "BILL_DISC_AMT" decimal(18,4) NOT NULL,
    "BILL_DISC_KIND" varchar(8),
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
    "STATUS_REASON" nvarchar(max),
    "Cancel_Date" datetime,
    "Cancel_By_Id" int,
    "Cancel_By_Name" varchar(50) ,
    PRIMARY KEY(Doc_Id) 
); 
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PO_H', 
@level2type = N'Column', @level2name = 'Doc_Id',
@name = N'MS_Description', @value = N'Running ID';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PO_H', 
@level2type = N'Column', @level2name = 'Req_Dept',
@name = N'MS_Description', @value = N'แผนกที่ขอชื้อ';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PO_H', 
@level2type = N'Column', @level2name = 'PO_Dept',
@name = N'MS_Description', @value = N'แผนกที่ออกใบสั่งชื้อ';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PO_H', 
@level2type = N'Column', @level2name = 'AP_ID',
@name = N'MS_Description', @value = N'FK อ้างอิงไปหาเจ้าหนี้ Tb_Set_AP.AP_Id';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PO_H', 
@level2type = N'Column', @level2name = 'AP_Code',
@name = N'MS_Description', @value = N'อ้างอิง รหัสเจ้าหนี้ Tb_Set_AP.AP_Code';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PO_H', 
@level2type = N'Column', @level2name = 'ACC_Code',
@name = N'MS_Description', @value = N'รหัสบัญชี ยังไม่รู้ ใส่เป็น 0000 ไว้ก่อน';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PO_H', 
@level2type = N'Column', @level2name = 'Doc_No',
@name = N'MS_Description', @value = N'เลขเอกสาร PO6706000X เป็นต้น';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PO_H', 
@level2type = N'Column', @level2name = 'Doc_Date',
@name = N'MS_Description', @value = N'วันที่เอกสาร เลือกเองได้';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PO_H', 
@level2type = N'Column', @level2name = 'Doc_DueDate',
@name = N'MS_Description', @value = N'วันที่ต้องชำระ';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PO_H', 
@level2type = N'Column', @level2name = 'Doc_Status',
@name = N'MS_Description', @value = N'1 รออนุมัติ 2 กำลังดำเนินการ 3 ไม่อนุมัติ  4 ปิดงาน  13ยกเลิก';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PO_H', 
@level2type = N'Column', @level2name = 'Doc_Status_Paid',
@name = N'MS_Description', @value = N'1 รอจ่าย 2 ค้างจ่าย 3 จ่ายครบ';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PO_H', 
@level2type = N'Column', @level2name = 'Doc_Status_Receive',
@name = N'MS_Description', @value = N'1 รอรับสินค้า  2ค้างรับ  3รับสินค้าครบ';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PO_H', 
@level2type = N'Column', @level2name = 'Doc_Code',
@name = N'MS_Description', @value = N'รหัสเอกสาร PO';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PO_H', 
@level2type = N'Column', @level2name = 'Doc_Type',
@name = N'MS_Description', @value = N'1 สินค้า 2 บริการ 3 โปรเจค 4 ของขวัญ 5 โอที';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PO_H', 
@level2type = N'Column', @level2name = 'Doc_For',
@name = N'MS_Description', @value = N'1 ซื้อมาเพื่อใช้  2 ซื้อมาเพื่อขาย';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PO_H', 
@level2type = N'Column', @level2name = 'Doc_Is_PRC',
@name = N'MS_Description', @value = N'สถานะว่า มีใบรับสินค้ารึยัง Y=รับแล้ว N=ยังไม่รับ  Default N ไว้';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PO_H', 
@level2type = N'Column', @level2name = 'Ref_DocID',
@name = N'MS_Description', @value = N'FK ไปอ้างอิง Doc_Id PR_H';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PO_H', 
@level2type = N'Column', @level2name = 'Ref_Doc',
@name = N'MS_Description', @value = N'อ้างอิงเลขเอกสาร PR_H.Doc_No';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PO_H', 
@level2type = N'Column', @level2name = 'Ref_DocDate',
@name = N'MS_Description', @value = N'อ้างอิงวันที่เอกสาร PR_H.Doc_Date';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PO_H', 
@level2type = N'Column', @level2name = 'Ref_ProjectID',
@name = N'MS_Description', @value = N'id อ้างอิงโปรเจค (ถ้ามี)';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PO_H', 
@level2type = N'Column', @level2name = 'Ref_ProjectNo',
@name = N'MS_Description', @value = N'เลขอ้างอิงโปรเจค (ถ้ามี)';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PO_H', 
@level2type = N'Column', @level2name = 'Transport_Type',
@name = N'MS_Description', @value = N'วิธีจัดส่ง 1รับเอง/2ผู้ขายส่ง/3ส่งผ่านผู้ให้บริการ';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PO_H', 
@level2type = N'Column', @level2name = 'Action_Hold',
@name = N'MS_Description', @value = N'สถานะการ Hold เอกสาร Default = 0 ไว้ก่อน';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PO_H', 
@level2type = N'Column', @level2name = 'Discount_Value',
@name = N'MS_Description', @value = N'ยอดส่วนลดมูลค่า';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PO_H', 
@level2type = N'Column', @level2name = 'Discount_Value_Type',
@name = N'MS_Description', @value = N'1= ลดเป็นบาท  2=ลดเป็น %';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PO_H', 
@level2type = N'Column', @level2name = 'Discount_Cash',
@name = N'MS_Description', @value = N'ยอดส่วนลดเงินสด';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PO_H', 
@level2type = N'Column', @level2name = 'Discount_Cash_Type',
@name = N'MS_Description', @value = N'1= ลดเป็นบาท  2=ลดเป็น %';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PO_H', 
@level2type = N'Column', @level2name = 'Discount_Transport',
@name = N'MS_Description', @value = N'ยอดส่วนลดค่าขนส่ง';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PO_H', 
@level2type = N'Column', @level2name = 'Discount_Transport_Type',
@name = N'MS_Description', @value = N'1= ลดเป็นบาท  2=ลดเป็น %';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PO_H', 
@level2type = N'Column', @level2name = 'IsVat',
@name = N'MS_Description', @value = N'1= vat 2=ไม่ vat';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PO_H', 
@level2type = N'Column', @level2name = 'Approved_Memo',
@name = N'MS_Description', @value = N'หมายเหตุผู้อนุมัติรายการ อัพเดทมาจาก Web ( ถ้ามี ซึ่งระบบนี้ไม่มี )';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PO_H', 
@level2type = N'Column', @level2name = 'Printed_Status',
@name = N'MS_Description', @value = N'N ยังไม่ปริ้น Y ปริ้นแล้ว';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PO_H', 
@level2type = N'Column', @level2name = 'Created_Date',
@name = N'MS_Description', @value = N'วันที่สร้างเอกสาร';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PO_H', 
@level2type = N'Column', @level2name = 'Created_By_Id',
@name = N'MS_Description', @value = N'id คนสร้างเอกสาร';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PO_H', 
@level2type = N'Column', @level2name = 'Created_By_Name',
@name = N'MS_Description', @value = N'ผู้สร้างเอกสาร';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'PO_H', 
@level2type = N'Column', @level2name = 'STATUS_REASON',
@name = N'MS_Description', @value = N'เหตุผลของการไม่อนุมัติ'; 
ALTER TABLE "dbo"."PO_H" ADD CONSTRAINT [DF_PO_H_Doc_Version] DEFAULT ((1)) FOR "Doc_Version";
ALTER TABLE "dbo"."PO_H" ADD CONSTRAINT [DF_PO_H_Req_Dept] DEFAULT (NULL) FOR "Req_Dept";
ALTER TABLE "dbo"."PO_H" ADD CONSTRAINT [DF_PO_H_PO_Dept] DEFAULT (NULL) FOR "PO_Dept";
ALTER TABLE "dbo"."PO_H" ADD CONSTRAINT [DF_PO_H_VAT_INCLUSIVE] DEFAULT ((0)) FOR "VAT_INCLUSIVE";
ALTER TABLE "dbo"."PO_H" ADD CONSTRAINT [DF_PO_H_SUBTOTAL] DEFAULT ((0)) FOR "SUBTOTAL";
ALTER TABLE "dbo"."PO_H" ADD CONSTRAINT [DF_PO_H_BILL_DISC_AMT] DEFAULT ((0)) FOR "BILL_DISC_AMT";
ALTER TABLE "dbo"."PO_H" ADD CONSTRAINT [DF_PO_H_AFTER_DISCOUNT] DEFAULT ((0)) FOR "AFTER_DISCOUNT";
ALTER TABLE "dbo"."PO_H" ADD CONSTRAINT [DF_PO_H_VAT_AMOUNT] DEFAULT ((0)) FOR "VAT_AMOUNT";
ALTER TABLE "dbo"."PO_H" ADD CONSTRAINT [DF_PO_H_GRAND_TOTAL] DEFAULT ((0)) FOR "GRAND_TOTAL";
CREATE TABLE dbo."REC_H"(
     "Doc_Id" int IDENTITY(1,1) NOT NULL,
    "Comp_Id" int NOT NULL,
    "Req_Dept" int,
    "PO_Dept" int,
    "REC_Dept" int,
    "AP_Id" int,
    "AP_Code" varchar(20),
    "Discount_Value" numeric(18,2),
    "Is_Vat" int,
    "Doc_No" varchar(20),
    "Doc_Date" datetime,
    "Doc_Status" int,
    "Contact_Name" varchar(255),
    "Contact_Phone" varchar(255),
    "Doc_Type_Code" varchar(32),
    "Doc_Currency" varchar(8),
    "Project" varchar(255),
    "Subject" varchar(255),
    "Vat_Percent" decimal(6,2),
    "Payment_Term_Code" nvarchar(500),
    "Purpose_Code" varchar(32),
    "Warranty_Code" varchar(32),
    "Ref_PO_Id" int,
    "Ref_PO_No" varchar(64),
    "Ref_PO_Date" date,
    "Delivery_Term_Code" varchar(32),
    "Delivery_Site" nvarchar(500),
    "Subtotal" decimal(18,4),
    "Bill_Disc_Amt" decimal(18,4),
    "Bill_Disc_Kind" varchar(8),
    "After_Discount" decimal(18,4),
    "Vat_Amount" decimal(18,4),
    "Grand_Total" decimal(18,4),
    "Remark" nvarchar(max),
    "Vat_Inclusive" bit NOT NULL,
    "Vendor_Name" nvarchar(200),
    "Vendor_Address" nvarchar(500),
    "Discount_Value_Second" numeric(18,2),
    "Discount_Value_Third" numeric(18,2),
    "Created_Date" datetime,
    "Created_By_Name" varchar(50),
    "Created_By_Id" int,
    "Update_Date" datetime,
    "Update_By_Name" varchar(50),
    "Update_By_Id" int,
    "Approved_Date" datetime,
    "Approved_By_Name" varchar(50),
    "Approved_By_Id" int,
    "STATUS_REASON" nvarchar(max),
    "Cancel_Date" datetime,
    "Cancel_By_Name" varchar(50),
    "Is_Paid" bit NOT NULL,
    "Payment_Due_Date" datetime,
    "PAYMENT_STATUS" int NOT NULL,
    "WH_Id" int,
    "Delivery_Date" date,
    "PO_Discount_Allocated" bit NOT NULL,
    "Price_Variance_Reason" nvarchar(1000),
    "Price_Variance" bit NOT NULL,
    "Variance_Approved_By_Id" int,
    "Variance_Approved_By_Name" nvarchar(200),
    "Variance_Approved_Date" datetime ,
    PRIMARY KEY(Doc_Id) ,
    CONSTRAINT FK_REC_H_WH FOREIGN key("WH_Id") REFERENCES dbo."Tb_Set_WH"("WH_Id") 
); 
CREATE UNIQUE INDEX UX_REC_H_DocNo ON dbo."REC_H"("Doc_No");
CREATE INDEX IX_REC_H_Date ON dbo."REC_H"("Doc_Date");
CREATE INDEX IX_REC_H_Status ON dbo."REC_H"("Doc_Status");
CREATE INDEX IX_REC_H_CompId ON dbo."REC_H"("Comp_Id");
CREATE INDEX IX_REC_H_RefPoNo ON dbo."REC_H"("Ref_PO_No"); 
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'REC_H', 
@level2type = N'Column', @level2name = 'Doc_Id',
@name = N'MS_Description', @value = N'Running ID';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'REC_H', 
@level2type = N'Column', @level2name = 'Req_Dept',
@name = N'MS_Description', @value = N'แผนกที่ขอชื้อ';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'REC_H', 
@level2type = N'Column', @level2name = 'PO_Dept',
@name = N'MS_Description', @value = N'แผนกที่ออกใบสั่งชื้อ';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'REC_H', 
@level2type = N'Column', @level2name = 'REC_Dept',
@name = N'MS_Description', @value = N'แผนกทีทำเอกสารรับสินค้า';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'REC_H', 
@level2type = N'Column', @level2name = 'AP_Code',
@name = N'MS_Description', @value = N'อ้างอิง รหัสเจ้าหนี้ Tb_Set_AP.AP_Code';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'REC_H', 
@level2type = N'Column', @level2name = 'Discount_Value',
@name = N'MS_Description', @value = N'ยอดส่วนลดมูลค่า';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'REC_H', 
@level2type = N'Column', @level2name = 'Is_Vat',
@name = N'MS_Description', @value = N'1= vat 2=ไม่ vat';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'REC_H', 
@level2type = N'Column', @level2name = 'Created_Date',
@name = N'MS_Description', @value = N'วันที่สร้างเอกสาร';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'REC_H', 
@level2type = N'Column', @level2name = 'Created_By_Name',
@name = N'MS_Description', @value = N'ผู้สร้างเอกสาร';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'REC_H', 
@level2type = N'Column', @level2name = 'Created_By_Id',
@name = N'MS_Description', @value = N'id คนสร้างเอกสาร';
EXEC sp_addextendedproperty 
@level0type = N'Schema', @level0name = 'dbo',
@level1type = N'Table', @level1name = 'REC_H', 
@level2type = N'Column', @level2name = 'STATUS_REASON',
@name = N'MS_Description', @value = N'เหตุผลของการไม่อนุมัติ'; 
ALTER TABLE "dbo"."REC_H" ADD CONSTRAINT [DF_REC_H_Req_Dept] DEFAULT (NULL) FOR "Req_Dept";
ALTER TABLE "dbo"."REC_H" ADD CONSTRAINT [DF_REC_H_PO_Dept] DEFAULT (NULL) FOR "PO_Dept";
ALTER TABLE "dbo"."REC_H" ADD CONSTRAINT [DF_REC_H_REC_Dept] DEFAULT (NULL) FOR "REC_Dept";
ALTER TABLE "dbo"."REC_H" ADD CONSTRAINT [DF_REC_H_Purpose_Code] DEFAULT '(NULL)' FOR "Purpose_Code";
ALTER TABLE "dbo"."REC_H" ADD CONSTRAINT [DF_REC_H_Warranty_Code] DEFAULT '(NULL)' FOR "Warranty_Code";
ALTER TABLE "dbo"."REC_H" ADD CONSTRAINT [DF_REC_H_Delivery_Term_Code] DEFAULT '(NULL)' FOR "Delivery_Term_Code";
ALTER TABLE "dbo"."REC_H" ADD CONSTRAINT [DF_REC_H_Delivery_Site] DEFAULT '(NULL)' FOR "Delivery_Site";
ALTER TABLE "dbo"."REC_H" ADD CONSTRAINT [DF_REC_H_Vat_Inclusive] DEFAULT ((1)) FOR "Vat_Inclusive";
ALTER TABLE "dbo"."REC_H" ADD CONSTRAINT [DF_REC_H_Is_Paid] DEFAULT ((0)) FOR "Is_Paid";
ALTER TABLE "dbo"."REC_H" ADD CONSTRAINT [DF_REC_H_PAYMENT_STATUS] DEFAULT ((1)) FOR "PAYMENT_STATUS";
ALTER TABLE "dbo"."REC_H" ADD CONSTRAINT [DF_REC_H_PO_Discount_Allocated] DEFAULT ((0)) FOR "PO_Discount_Allocated";
ALTER TABLE "dbo"."REC_H" ADD CONSTRAINT [DF_REC_H_Price_Variance] DEFAULT ((0)) FOR "Price_Variance";
CREATE TABLE dbo.PO_D (
    DT_Id int IDENTITY(1,1) NOT NULL,
    Doc_ID int NOT NULL,
    [Line] int NOT NULL,
    Item_Id int NOT NULL,
    Item_Code varchar(20),
    Item_Name varchar(max),
    Item_Qty numeric(18,2),
    Item_Unit varchar(10),
    Item_Price_Unit numeric(28,4),
    Item_Discount numeric(18,2),
    Item_DisType int,
    Item_Total numeric(18,2),
    Item_REC_Qty numeric(18,2),
    Item_REC_Balance numeric(18,2),
    Item_Status int,
    WH_ID int,
    Zone_ID int,
    LT_ID int,
    DS_SEQ varchar(20),
    Item_Name_En varchar(255),
    Is_Free varchar(1),
    Item_Desc varchar(500),
    item_recive int,
    Doc_No varchar(32),
    LINE_NO int,
    SKU varchar(64),
    PRODUCT_NAME nvarchar(max),
    NAME_INTERNAL nvarchar(max),
    LINE_DISC_KIND varchar(8),
    LINE_DISCOUNT decimal(18,4),
    LINE_AMT decimal(18,4),
    LINE_TYPE varchar(8),
    VAT_INCLUSIVE bit,
    Item_Warranty nvarchar(200)
);
ALTER TABLE dbo.PO_D ADD CONSTRAINT DF_PO_D_LINE_AMT DEFAULT ((0)) FOR LINE_AMT;

CREATE TABLE dbo.REC_D (
    DT_Id int IDENTITY(1,1) NOT NULL,
    ref_PO_D_Id int,
    Item_Id int,
    Item_Name varchar(200),
    Item_Qty numeric(18,2),
    Item_Unit varchar(10),
    Item_Price_Unit numeric(28,4),
    Doc_Id int NOT NULL,
    Doc_No varchar(32),
    Line_No int,
    SKU varchar(50),
    Name_Internal nvarchar(500),
    Line_Disc_Kind varchar(8),
    Line_Discount decimal(14,4),
    Line_Amt decimal(14,4),
    Line_Type varchar(20),
    Item_Warranty varchar(50),
    Lot_No nvarchar(50),
    Expire_Date date,
    Item_Code_Ref nvarchar(50),
    Item_Name_Ref nvarchar(200),
    Supplier_Ref int,
    Is_Gift bit NOT NULL,
    CONSTRAINT FK_REC_D_REC_H FOREIGN KEY (Doc_Id) REFERENCES dbo.REC_H (Doc_Id)
);
CREATE INDEX IX_REC_D_DocId ON dbo.REC_D (Doc_Id);
CREATE INDEX IX_REC_D_DocNo ON dbo.REC_D (Doc_No);
CREATE INDEX IX_REC_D_SKU ON dbo.REC_D (SKU);
CREATE INDEX IX_REC_D_PO_Line ON dbo.REC_D (ref_PO_D_Id, Doc_Id, Item_Qty);
ALTER TABLE dbo.REC_D ADD CONSTRAINT DF_REC_D_ref_PO_D_Id DEFAULT (NULL) FOR ref_PO_D_Id;
ALTER TABLE dbo.REC_D ADD CONSTRAINT DF_REC_D_Is_Gift DEFAULT ((0)) FOR Is_Gift;
EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'Running ID ของ PO_D', @level0type=N'Schema', @level0name=N'dbo', @level1type=N'Table', @level1name=N'PO_D', @level2type=N'Column', @level2name=N'DT_Id';
EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'FK ไป Doc_Id ของ PO_H', @level0type=N'Schema', @level0name=N'dbo', @level1type=N'Table', @level1name=N'PO_D', @level2type=N'Column', @level2name=N'Doc_ID';
EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'ยอดส่วนลด', @level0type=N'Schema', @level0name=N'dbo', @level1type=N'Table', @level1name=N'PO_D', @level2type=N'Column', @level2name=N'Item_Discount';
EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'ประเภทส่วนลดแต่ละรายการ 1= ลดเป็นบาท  2=ลดเป็น %', @level0type=N'Schema', @level0name=N'dbo', @level1type=N'Table', @level1name=N'PO_D', @level2type=N'Column', @level2name=N'Item_DisType';
EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'ยอดรวม หลังจากหัดส่วนลด แต่ละรายการ', @level0type=N'Schema', @level0name=N'dbo', @level1type=N'Table', @level1name=N'PO_D', @level2type=N'Column', @level2name=N'Item_Total';
EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'จำนวนที่รับเข้าไปแล้ว', @level0type=N'Schema', @level0name=N'dbo', @level1type=N'Table', @level1name=N'PO_D', @level2type=N'Column', @level2name=N'Item_REC_Qty';
EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'จำนวนค้างรับ แต่ละ Item   ถ้าจำนวนค้างรับ = 0 ทุก Item PO_H.Doc_Status_Receive ต้อง = 3', @level0type=N'Schema', @level0name=N'dbo', @level1type=N'Table', @level1name=N'PO_D', @level2type=N'Column', @level2name=N'Item_REC_Balance';
EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'สถานะของ Item Default 1 ไว้', @level0type=N'Schema', @level0name=N'dbo', @level1type=N'Table', @level1name=N'PO_D', @level2type=N'Column', @level2name=N'Item_Status';
EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'FK WH_Id ไปที่ Tb_Set_WH', @level0type=N'Schema', @level0name=N'dbo', @level1type=N'Table', @level1name=N'PO_D', @level2type=N'Column', @level2name=N'WH_ID';
EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'Default = 1 ไว้', @level0type=N'Schema', @level0name=N'dbo', @level1type=N'Table', @level1name=N'PO_D', @level2type=N'Column', @level2name=N'Zone_ID';
EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'Default = 1 ไว้', @level0type=N'Schema', @level0name=N'dbo', @level1type=N'Table', @level1name=N'PO_D', @level2type=N'Column', @level2name=N'LT_ID';
EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'Running ID ของ REC_D', @level0type=N'Schema', @level0name=N'dbo', @level1type=N'Table', @level1name=N'REC_D', @level2type=N'Column', @level2name=N'DT_Id';
EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'อ้างอิง ID ตรารง PO_D', @level0type=N'Schema', @level0name=N'dbo', @level1type=N'Table', @level1name=N'REC_D', @level2type=N'Column', @level2name=N'ref_PO_D_Id';
    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO
SELECT t.name AS table_name, COUNT(c.column_id) AS column_count
FROM sys.tables AS t
JOIN sys.columns AS c ON c.object_id = t.object_id
WHERE t.schema_id = SCHEMA_ID(N'dbo') AND t.name IN (N'PO_H', N'PO_D', N'REC_H', N'REC_D')
GROUP BY t.name;
