/* =====================================================================
   TE Bitstream Speed Optimization - add new_customer flag
   Database : RPA_Statistics (SQL Server, accessed through db_conn)
   new_customer : 'Y' = new customer, 'N' = existing customer,
                  NULL = unknown / older input file / historical rows
   Run once, before deploying the version that inserts new_customer.
   ===================================================================== */
USE [RPA_Statistics];
GO

IF COL_LENGTH(N'[dbo].[SpeedOptimization_Landlines]', N'new_customer') IS NULL
BEGIN
    ALTER TABLE [dbo].[SpeedOptimization_Landlines]
        ADD [new_customer] CHAR(  1) NULL
            CONSTRAINT [CK_SpeedOptimization_Landlines_new_customer]
            CHECK ([new_customer] IN ('Y', 'N'));
END
GO
