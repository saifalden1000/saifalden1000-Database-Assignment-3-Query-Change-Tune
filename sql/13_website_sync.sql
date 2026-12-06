
USE [LmsTrainingLab];
GO

-- 13.1 Create the website catalog table

IF OBJECT_ID(N'[dbo].[WebsiteCourseCatalog]', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[WebsiteCourseCatalog]
    (
        CourseId INT NOT NULL,
        CourseCode VARCHAR(30) NOT NULL,
        CourseTitle NVARCHAR(200) NOT NULL,
        CreditHours DECIMAL(4,2) NOT NULL,
        IsVisible BIT NOT NULL,
        LastSyncedAtUtc DATETIME2(0) NOT NULL,

        CONSTRAINT PK_WebsiteCourseCatalog
            PRIMARY KEY (CourseId)
    );
END;
GO


-- 13.2 First synchronization

PRINT 'FIRST SYNC';

MERGE [dbo].[WebsiteCourseCatalog] AS target

USING
(
    SELECT
        Id AS CourseId,
        Code AS CourseCode,
        Title AS CourseTitle,
        CreditHours,
        IsActive
    FROM [academic].[Courses]
) AS source

ON target.CourseId = source.CourseId

WHEN MATCHED AND
(
       target.CourseCode <> source.CourseCode
    OR target.CourseTitle <> source.CourseTitle
    OR target.CreditHours <> source.CreditHours
    OR target.IsVisible <> source.IsActive
)
THEN
    UPDATE SET
        CourseCode = source.CourseCode,
        CourseTitle = source.CourseTitle,
        CreditHours = source.CreditHours,
        IsVisible = source.IsActive,
        LastSyncedAtUtc = SYSUTCDATETIME()

WHEN NOT MATCHED BY TARGET
    AND source.IsActive = 1
THEN
    INSERT
    (
        CourseId,
        CourseCode,
        CourseTitle,
        CreditHours,
        IsVisible,
        LastSyncedAtUtc
    )
    VALUES
    (
        source.CourseId,
        source.CourseCode,
        source.CourseTitle,
        source.CreditHours,
        1,
        SYSUTCDATETIME()
    )

OUTPUT
    $action AS ActionTaken,
    COALESCE(inserted.CourseId, deleted.CourseId) AS CourseId,
    deleted.CourseCode AS OldCode,
    inserted.CourseCode AS NewCode,
    deleted.CourseTitle AS OldTitle,
    inserted.CourseTitle AS NewTitle,
    deleted.CreditHours AS OldCredits,
    inserted.CreditHours AS NewCredits,
    deleted.IsVisible AS OldVisibility,
    inserted.IsVisible AS NewVisibility;

-- 13.3 Test: Rename one course and deactivate another

DECLARE @RenameCourseId INT;
DECLARE @DeactivateCourseId INT;

SELECT TOP (1)
    @RenameCourseId = Id
FROM [academic].[Courses]
WHERE IsActive = 1
ORDER BY Id ASC;

SELECT TOP (1)
    @DeactivateCourseId = Id
FROM [academic].[Courses]
WHERE IsActive = 1
  AND Id <> @RenameCourseId
ORDER BY Id DESC;

IF @RenameCourseId IS NULL
   OR @DeactivateCourseId IS NULL
    THROW 50001, 'At least two active courses are required for this test.', 1;

UPDATE [academic].[Courses]
SET Title = LEFT(Title, 180) + N' [Sync Test]'
WHERE Id = @RenameCourseId;

UPDATE [academic].[Courses]
SET IsActive = 0
WHERE Id = @DeactivateCourseId;

SELECT
    Id,
    Code,
    Title,
    IsActive
FROM [academic].[Courses]
WHERE Id IN (@RenameCourseId, @DeactivateCourseId);


-- 13.4 Second synchronization

PRINT 'SECOND SYNC';

MERGE [dbo].[WebsiteCourseCatalog] AS target

USING
(
    SELECT
        Id AS CourseId,
        Code AS CourseCode,
        Title AS CourseTitle,
        CreditHours,
        IsActive
    FROM [academic].[Courses]
) AS source

ON target.CourseId = source.CourseId

WHEN MATCHED AND
(
       target.CourseCode <> source.CourseCode
    OR target.CourseTitle <> source.CourseTitle
    OR target.CreditHours <> source.CreditHours
    OR target.IsVisible <> source.IsActive
)
THEN
    UPDATE SET
        CourseCode = source.CourseCode,
        CourseTitle = source.CourseTitle,
        CreditHours = source.CreditHours,
        IsVisible = source.IsActive,
        LastSyncedAtUtc = SYSUTCDATETIME()

WHEN NOT MATCHED BY TARGET
    AND source.IsActive = 1
THEN
    INSERT
    (
        CourseId,
        CourseCode,
        CourseTitle,
        CreditHours,
        IsVisible,
        LastSyncedAtUtc
    )
    VALUES
    (
        source.CourseId,
        source.CourseCode,
        source.CourseTitle,
        source.CreditHours,
        1,
        SYSUTCDATETIME()
    )

OUTPUT
    $action AS ActionTaken,
    COALESCE(inserted.CourseId, deleted.CourseId) AS CourseId,
    deleted.CourseCode AS OldCode,
    inserted.CourseCode AS NewCode,
    deleted.CourseTitle AS OldTitle,
    inserted.CourseTitle AS NewTitle,
    deleted.CreditHours AS OldCredits,
    inserted.CreditHours AS NewCredits,
    deleted.IsVisible AS OldVisibility,
    inserted.IsVisible AS NewVisibility;


-- 13.5 Third synchronization

PRINT 'THIRD SYNC - EXPECTED: NO CHANGES';

MERGE [dbo].[WebsiteCourseCatalog] AS target

USING
(
    SELECT
        Id AS CourseId,
        Code AS CourseCode,
        Title AS CourseTitle,
        CreditHours,
        IsActive
    FROM [academic].[Courses]
) AS source

ON target.CourseId = source.CourseId

WHEN MATCHED AND
(
       target.CourseCode <> source.CourseCode
    OR target.CourseTitle <> source.CourseTitle
    OR target.CreditHours <> source.CreditHours
    OR target.IsVisible <> source.IsActive
)
THEN
    UPDATE SET
        CourseCode = source.CourseCode,
        CourseTitle = source.CourseTitle,
        CreditHours = source.CreditHours,
        IsVisible = source.IsActive,
        LastSyncedAtUtc = SYSUTCDATETIME()

WHEN NOT MATCHED BY TARGET
    AND source.IsActive = 1
THEN
    INSERT
    (
        CourseId,
        CourseCode,
        CourseTitle,
        CreditHours,
        IsVisible,
        LastSyncedAtUtc
    )
    VALUES
    (
        source.CourseId,
        source.CourseCode,
        source.CourseTitle,
        source.CreditHours,
        1,
        SYSUTCDATETIME()
    )

OUTPUT
    $action AS ActionTaken,
    COALESCE(inserted.CourseId, deleted.CourseId) AS CourseId,
    deleted.CourseCode AS OldCode,
    inserted.CourseCode AS NewCode,
    deleted.CourseTitle AS OldTitle,
    inserted.CourseTitle AS NewTitle,
    deleted.CreditHours AS OldCredits,
    inserted.CreditHours AS NewCredits,
    deleted.IsVisible AS OldVisibility,
    inserted.IsVisible AS NewVisibility;


-- 13.6 Final website catalog

SELECT
    CourseId,
    CourseCode,
    CourseTitle,
    CreditHours,
    IsVisible,
    LastSyncedAtUtc
FROM [dbo].[WebsiteCourseCatalog]
ORDER BY CourseCode;
GO
