
USE [LmsTrainingLab];
GO


IF OBJECT_ID(N'[dbo].[Task8_SortSpill_Demo]', N'P') IS NOT NULL
    DROP PROCEDURE [dbo].[Task8_SortSpill_Demo];
GO

IF OBJECT_ID(N'[dbo].[Task8SortSpillLab]', N'U') IS NOT NULL
    DROP TABLE [dbo].[Task8SortSpillLab];
GO


CREATE TABLE [dbo].[Task8SortSpillLab]
(
    Id INT IDENTITY(1,1) PRIMARY KEY CLUSTERED,
    Category VARCHAR(10) NOT NULL,
    SortKey INT NOT NULL,
    Payload VARCHAR(1200) NOT NULL,
    UnindexedValue VARCHAR(30) NOT NULL
);
GO


;WITH Numbers AS
(
    SELECT TOP (10)
        CONVERT(INT, ROW_NUMBER() OVER (ORDER BY (SELECT NULL))) AS n
    FROM sys.all_objects
)
INSERT INTO [dbo].[Task8SortSpillLab]
    (Category, SortKey, Payload, UnindexedValue)
SELECT
    'RARE',
    n,
    REPLICATE('R', 1200),
    CONCAT('Group-', n % 100)
FROM Numbers;
GO


;WITH Numbers AS
(
    SELECT TOP (30000)
        CONVERT(INT, ROW_NUMBER() OVER (ORDER BY (SELECT NULL))) AS n
    FROM sys.all_objects AS a
    CROSS JOIN sys.all_objects AS b
)
INSERT INTO [dbo].[Task8SortSpillLab]
    (Category, SortKey, Payload, UnindexedValue)
SELECT
    'HOT',
    n,
    REPLICATE('H', 1200),
    CONCAT('Group-', n % 100)
FROM Numbers;
GO


CREATE NONCLUSTERED INDEX [IX_Task8SortSpill_Category]
ON [dbo].[Task8SortSpillLab] (Category)
INCLUDE (SortKey, Payload);
GO


SELECT Category, COUNT(*) AS RecordCount
FROM [dbo].[Task8SortSpillLab]
GROUP BY Category;
GO





CREATE PROCEDURE [dbo].[Task8_SortSpill_Demo]
    @Category VARCHAR(10)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        SortKey,
        Payload
    FROM [dbo].[Task8SortSpillLab]
    WHERE Category = @Category
    ORDER BY SortKey DESC;
END;
GO



SET STATISTICS IO ON;
SET STATISTICS TIME ON;

EXEC [dbo].[Task8_SortSpill_Demo]
    @Category = 'RARE';

    
EXEC [dbo].[Task8_SortSpill_Demo]
    @Category = 'HOT';



    
USE [LmsTrainingLab];
GO

DROP PROCEDURE IF EXISTS [dbo].[Task8_SortSpill_Demo];
DROP TABLE IF EXISTS [dbo].[Task8SortSpillLab];
GO

CREATE TABLE [dbo].[Task8SortSpillLab]
(
    Id INT IDENTITY(1,1) PRIMARY KEY CLUSTERED,
    Category VARCHAR(10) NOT NULL,
    SortKey INT NOT NULL,
    Payload VARCHAR(1200) NOT NULL,
    UnindexedValue VARCHAR(30) NOT NULL
);

;WITH Numbers AS
(
    SELECT TOP (10)
        ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
    FROM sys.all_objects
)
INSERT INTO [dbo].[Task8SortSpillLab]
    (Category, SortKey, Payload, UnindexedValue)
SELECT
    'RARE',
    n,
    REPLICATE('R', 1200),
    CONCAT('Group-', n % 100)
FROM Numbers;
GO

CREATE NONCLUSTERED INDEX [IX_Task8SortSpill_Category]
ON [dbo].[Task8SortSpillLab] (Category)
INCLUDE (SortKey, Payload);
GO

UPDATE STATISTICS [dbo].[Task8SortSpillLab]
    [IX_Task8SortSpill_Category]
WITH FULLSCAN, NORECOMPUTE;
GO


--------------------



CREATE PROCEDURE [dbo].[Task8_SortSpill_Demo]
    @Category VARCHAR(10)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT SortKey, Payload
    FROM [dbo].[Task8SortSpillLab]
    WHERE Category = @Category
    ORDER BY SortKey DESC;
END;
GO


EXEC [dbo].[Task8_SortSpill_Demo]
    @Category = 'RARE';
GO


-------------------------

;WITH Numbers AS
(
    SELECT TOP (30000)
        ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
    FROM sys.all_objects AS a
    CROSS JOIN sys.all_objects AS b
)
INSERT INTO [dbo].[Task8SortSpillLab]
    (Category, SortKey, Payload, UnindexedValue)
SELECT
    'HOT',
    n,
    REPLICATE('H', 1200),
    CONCAT('Group-', n % 100)
FROM Numbers;
GO




SET STATISTICS IO ON;
SET STATISTICS TIME ON;

EXEC [dbo].[Task8_SortSpill_Demo]
    @Category = 'HOT';
GO


-----------------


IF NOT EXISTS
(
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IX_Task8SortSpill_Category_SortKey'
      AND object_id = OBJECT_ID('[dbo].[Task8SortSpillLab]')
)
BEGIN
    CREATE NONCLUSTERED INDEX
        [IX_Task8SortSpill_Category_SortKey]
    ON [dbo].[Task8SortSpillLab]
        (Category, SortKey DESC)
    INCLUDE (Payload);
END;
GO

UPDATE STATISTICS [dbo].[Task8SortSpillLab]
WITH FULLSCAN;
GO

ALTER PROCEDURE [dbo].[Task8_SortSpill_Demo]
    @Category VARCHAR(10)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT SortKey, Payload
    FROM [dbo].[Task8SortSpillLab]
    WHERE Category = @Category
    ORDER BY SortKey DESC
    OPTION (RECOMPILE);
END;
GO

EXEC [dbo].[Task8_SortSpill_Demo]
    @Category = 'HOT';
GO
