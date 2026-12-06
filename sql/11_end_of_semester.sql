
USE [LmsTrainingLab];
GO

SET XACT_ABORT ON;



BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @DsaiDepartmentId INT;
    DECLARE @CompletedStatusId TINYINT;

    DECLARE @CoursesUpdated INT;
    DECLARE @EnrollmentsGraded INT;
    DECLARE @RolesRemoved INT;

    -- 11.1 Raise the passing score of all DSAI courses
    SELECT @DsaiDepartmentId = Id
    FROM [academic].[Departments]
    WHERE Code = 'DSAI';

    IF @DsaiDepartmentId IS NULL
        THROW 50001, 'DSAI department was not found.', 1;

    UPDATE [academic].[Courses]
    SET PassingScore = 65
    WHERE DepartmentId = @DsaiDepartmentId
      AND PassingScore <> 65;

    SET @CoursesUpdated = @@ROWCOUNT;


    -- 11.2 Assign letter grades to completed enrollments
    SELECT @CompletedStatusId = Id
    FROM [ref].[EnrollmentStatuses]
    WHERE Code = 'COMPLETED';

    IF @CompletedStatusId IS NULL
        THROW 50002, 'COMPLETED enrollment status was not found.', 1;

    UPDATE [delivery].[Enrollments]
    SET FinalGrade =
        CASE
            WHEN FinalScore >= 90 THEN 'A'
            WHEN FinalScore >= 80 THEN 'B'
            WHEN FinalScore >= 70 THEN 'C'
            WHEN FinalScore >= 60 THEN 'D'
            ELSE 'F'
        END
    WHERE EnrollmentStatusId = @CompletedStatusId
      AND CompletedAtUtc IS NOT NULL
      AND FinalScore IS NOT NULL;

    SET @EnrollmentsGraded = @@ROWCOUNT;


    -- 11.3 Remove the Teaching Assistant role


    UPDATE [identity].[Roles]
    SET IsDeleted = 1
    WHERE Code = 'TEACHING_ASSISTANT'
      AND IsSystem = 0
      AND IsDeleted = 0;

    SET @RolesRemoved = @@ROWCOUNT;

    COMMIT TRANSACTION;

    SELECT
        @CoursesUpdated AS CoursesUpdated,
        @EnrollmentsGraded AS EnrollmentsGraded,
        @RolesRemoved AS RolesRemoved;

END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;
END CATCH;
GO



-- 11.4 Create and use the payment staging table


IF OBJECT_ID(N'[dbo].[PaymentImportStaging]', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[PaymentImportStaging]
    (
        StageId BIGINT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_PaymentImportStaging PRIMARY KEY,

        InvoiceId BIGINT NOT NULL,
        PaymentMethodId TINYINT NOT NULL,
        Amount DECIMAL(12,2) NOT NULL,
        CurrencyCode CHAR(3) NOT NULL,
        ExternalReference NVARCHAR(200) NULL,
        PaidAtUtc DATETIME2(0) NULL,
        CreatedByUserId BIGINT NOT NULL,
        CreatedAtUtc DATETIME2(0) NOT NULL,
        Kind TINYINT NOT NULL,
        Status TINYINT NOT NULL,

        StagedAtUtc DATETIME2(0) NOT NULL
            CONSTRAINT DF_PaymentImportStaging_StagedAtUtc
            DEFAULT SYSUTCDATETIME()
    );
END;
GO


TRUNCATE TABLE [dbo].[PaymentImportStaging];

IF (SELECT COUNT_BIG(*) FROM [finance].[Payments]) < 3
    THROW 50003, 'At least three payments are required for this demonstration.', 1;


INSERT INTO [dbo].[PaymentImportStaging]
(
    InvoiceId,
    PaymentMethodId,
    Amount,
    CurrencyCode,
    ExternalReference,
    PaidAtUtc,
    CreatedByUserId,
    CreatedAtUtc,
    Kind,
    Status
)
SELECT TOP (3)
    InvoiceId,
    PaymentMethodId,
    Amount,
    CurrencyCode,
    ExternalReference,
    PaidAtUtc,
    CreatedByUserId,
    CreatedAtUtc,
    Kind,
    Status
FROM [finance].[Payments]
ORDER BY CreatedAtUtc DESC, Id DESC;


SELECT *
FROM [dbo].[PaymentImportStaging]
ORDER BY StageId;

SELECT COUNT(*) AS RowsBeforeTruncate
FROM [dbo].[PaymentImportStaging];


TRUNCATE TABLE [dbo].[PaymentImportStaging];

SELECT COUNT(*) AS RowsAfterTruncate
FROM [dbo].[PaymentImportStaging];
GO



-- 11.5 Safely clean up practice objects

DROP PROCEDURE IF EXISTS [dbo].[Task8_SortSpill_Demo];
GO

DROP TABLE IF EXISTS [dbo].[Task8SortSpillLab];
GO

DROP TABLE IF EXISTS [dbo].[PaymentImportStaging];
GO

DROP TABLE IF EXISTS #FinanceMeeting;
GO

PRINT 'Task 11 completed successfully.';
GO
