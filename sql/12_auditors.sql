
USE [LmsTrainingLab];
GO

-- 12.1 Record course passing-score changes

IF OBJECT_ID(
    N'[academic].[CoursePassingScoreHistory]', N'U'
) IS NULL
BEGIN
    CREATE TABLE [academic].[CoursePassingScoreHistory]
    (
        HistoryId BIGINT IDENTITY(1,1) PRIMARY KEY,
        CourseId INT NOT NULL,
        CourseCode VARCHAR(30) NOT NULL,
        OldPassingScore DECIMAL(5,2) NOT NULL,
        NewPassingScore DECIMAL(5,2) NOT NULL,
        ChangedAtUtc DATETIME2(0) NOT NULL,
        ChangedBy SYSNAME NOT NULL
    );
END;
GO

DECLARE @DepartmentId INT;
DECLARE @NewPassingScore DECIMAL(5,2) = 70;
DECLARE @ChangedAtUtc DATETIME2(0) = SYSUTCDATETIME();
DECLARE @ChangedBy SYSNAME = SUSER_SNAME();

SELECT @DepartmentId = Id
FROM [academic].[Departments]
WHERE Code = 'DSAI';

IF @DepartmentId IS NULL
    THROW 50001, 'DSAI department was not found.', 1;


UPDATE [academic].[Courses]
SET PassingScore = @NewPassingScore

OUTPUT
    DELETED.Id,
    DELETED.Code,
    DELETED.PassingScore,
    INSERTED.PassingScore,
    @ChangedAtUtc,
    @ChangedBy

INTO [academic].[CoursePassingScoreHistory]
(
    CourseId,
    CourseCode,
    OldPassingScore,
    NewPassingScore,
    ChangedAtUtc,
    ChangedBy
)

WHERE DepartmentId = @DepartmentId
  AND PassingScore <> @NewPassingScore;
GO

SELECT *
FROM [academic].[CoursePassingScoreHistory]
ORDER BY HistoryId DESC;
GO


-- 12.2 Archive and delete expired announcements

IF OBJECT_ID(
    N'[communication].[AnnouncementsArchive]', N'U'
) IS NULL
BEGIN
    CREATE TABLE [communication].[AnnouncementsArchive]
    (
        Id BIGINT PRIMARY KEY,
        SectionId BIGINT NULL,
        Title NVARCHAR(200) NOT NULL,
        Body NVARCHAR(MAX) NOT NULL,
        PublishedAtUtc DATETIME2(0) NULL,
        ExpiresAtUtc DATETIME2(0) NULL,
        CreatedByUserId BIGINT NOT NULL,
        CreatedAtUtc DATETIME2(0) NOT NULL,
        UpdatedAtUtc DATETIME2(0) NOT NULL,
        Status TINYINT NOT NULL,
        ArchivedAtUtc DATETIME2(0) NOT NULL
    );
END;
GO

DECLARE @ArchivedAtUtc DATETIME2(0) = SYSUTCDATETIME();

DELETE FROM [communication].[Announcements]

OUTPUT
    DELETED.Id,
    DELETED.SectionId,
    DELETED.Title,
    DELETED.Body,
    DELETED.PublishedAtUtc,
    DELETED.ExpiresAtUtc,
    DELETED.CreatedByUserId,
    DELETED.CreatedAtUtc,
    DELETED.UpdatedAtUtc,
    DELETED.Status,
    @ArchivedAtUtc

INTO [communication].[AnnouncementsArchive]
(
    Id,
    SectionId,
    Title,
    Body,
    PublishedAtUtc,
    ExpiresAtUtc,
    CreatedByUserId,
    CreatedAtUtc,
    UpdatedAtUtc,
    Status,
    ArchivedAtUtc
)

WHERE ExpiresAtUtc < DATEADD(
    MONTH, -6, SYSUTCDATETIME()
);
GO

SELECT *
FROM [communication].[AnnouncementsArchive]
ORDER BY ArchivedAtUtc DESC;
GO

PRINT 'Task 12 completed successfully.';
GO
