
USE [LmsTrainingLab];
GO

-- Task 7: Create the production indexes once

IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = 'IX_Users_Email'
      AND object_id = OBJECT_ID('[identity].[Users]')
)
    CREATE INDEX IX_Users_Email
    ON [identity].[Users] (Email)
    INCLUDE (FirstName, LastName);

IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = 'IX_Users_LastName'
      AND object_id = OBJECT_ID('[identity].[Users]')
)
    CREATE INDEX IX_Users_LastName
    ON [identity].[Users] (LastName)
    INCLUDE (FirstName, Email);

IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = 'IX_Users_CreatedAtUtc'
      AND object_id = OBJECT_ID('[identity].[Users]')
)
    CREATE INDEX IX_Users_CreatedAtUtc
    ON [identity].[Users] (CreatedAtUtc)
    INCLUDE (Email);

IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = 'IX_Payments_PaidAtUtc'
      AND object_id = OBJECT_ID('[finance].[Payments]')
)
    CREATE INDEX IX_Payments_PaidAtUtc
    ON [finance].[Payments] (PaidAtUtc)
    INCLUDE (InvoiceId, Amount);

IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = 'IX_Invoices_Number'
      AND object_id = OBJECT_ID('[finance].[Invoices]')
)
    CREATE INDEX IX_Invoices_Number
    ON [finance].[Invoices] (InvoiceNumber);
GO

SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO




-- 7.1 BEFORE

SELECT Id, Email
FROM [identity].[Users]
WHERE YEAR(CreatedAtUtc) = 2026
  AND MONTH(CreatedAtUtc) = 3;



-- 7.1 AFTER

SELECT Id, Email
FROM [identity].[Users]
WHERE CreatedAtUtc >= '20260301'
  AND CreatedAtUtc <  '20260401';






  
-- 7.2 BEFORE

SELECT
    Id,
    InvoiceId,
    Amount
FROM [finance].[Payments]
WHERE DATEDIFF(DAY, PaidAtUtc, SYSUTCDATETIME()) <= 30;






-- 7.2 AFTER

SELECT
    Id,
    InvoiceId,
    Amount
FROM [finance].[Payments]
WHERE PaidAtUtc >=
      DATEADD(DAY, -30, CONVERT(date, SYSUTCDATETIME()));
