/* =====================================================================
   TE Bitstream Speed Optimization - landline status tracking
   Database : RPA_Statistics (SQL Server, same DB used by db_conn /
              Start_RPA_Database_Connection)
   Run once before deploying the new Speed Optimization + Monitor.
   ===================================================================== */
USE [RPA_Statistics];
GO

/* ---------------------------------------------------------------------
   1) One row per landline per run.
      - Landline, TE_Profile : copied from the input file
      - insertion_date       : when the run inserted the row (the run date
                               = CAST(insertion_date AS DATE))
      - processing_date      : last time the landline finished successfully
                               (NOT changed when it fails)
      - sequence_number      : batch / parallel sequence (1..4)
      - status               : NULL (not processed yet) | 'success' | 'failed'
   --------------------------------------------------------------------- */
IF OBJECT_ID(N'[dbo].[SpeedOptimization_Landlines]', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[SpeedOptimization_Landlines]
    (
        [id]               BIGINT IDENTITY(1,1) NOT NULL,
        [Landline]         NVARCHAR(50)  NOT NULL,
        [TE_Profile]       NVARCHAR(100) NULL,
        [insertion_date]   DATETIME      NOT NULL,
        [processing_date]  DATETIME      NULL,
        [sequence_number]  INT           NOT NULL,
        [status]           VARCHAR(10)   NULL,
        CONSTRAINT [PK_SpeedOptimization_Landlines] PRIMARY KEY CLUSTERED ([id]),
        CONSTRAINT [CK_SpeedOptimization_Landlines_status]
            CHECK ([status] IS NULL OR [status] IN ('success', 'failed'))
    );

    /* Monitor / report queries filter by run date and status */
    CREATE NONCLUSTERED INDEX [IX_SpeedOptimization_Landlines_date_status]
        ON [dbo].[SpeedOptimization_Landlines] ([insertion_date], [status])
        INCLUDE ([processing_date], [sequence_number]);

    /* Per-landline status updates */
    CREATE NONCLUSTERED INDEX [IX_SpeedOptimization_Landlines_landline]
        ON [dbo].[SpeedOptimization_Landlines] ([Landline], [sequence_number], [insertion_date]);
END
GO

/* ---------------------------------------------------------------------
   2) Monitor audit log: one row per re-trigger decision that started a
      new job. Also used to cap the number of re-triggers per run date.
   --------------------------------------------------------------------- */
IF OBJECT_ID(N'[dbo].[SpeedOptimization_Monitor_Log]', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[SpeedOptimization_Monitor_Log]
    (
        [id]                BIGINT IDENTITY(1,1) NOT NULL,
        [run_date]          DATE          NOT NULL,
        [retrigger_time]    DATETIME      NOT NULL CONSTRAINT [DF_SpeedOptimization_Monitor_Log_time] DEFAULT (GETDATE()),
        [reason]            NVARCHAR(200) NOT NULL,
        [failed_count]      INT           NOT NULL,
        [null_count]        INT           NOT NULL,
        [retriggered_count] INT           NOT NULL,
        [killed_job_ids]    NVARCHAR(500) NULL,
        [api_status_code]   INT           NULL,
        CONSTRAINT [PK_SpeedOptimization_Monitor_Log] PRIMARY KEY CLUSTERED ([id])
    );

    CREATE NONCLUSTERED INDEX [IX_SpeedOptimization_Monitor_Log_run_date]
        ON [dbo].[SpeedOptimization_Monitor_Log] ([run_date]);
END
GO
