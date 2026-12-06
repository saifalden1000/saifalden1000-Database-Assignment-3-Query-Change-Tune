
USE [LmsTrainingLab];
GO

SET XACT_ABORT ON;

BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @DepartmentId INT;
    DECLARE @CreatedByUserId BIGINT;

    -- 2.1 Create the department
    SELECT @DepartmentId = Id
    FROM [academic].[Departments]
    WHERE Code = 'DSAI';

    IF @DepartmentId IS NULL
    BEGIN
        INSERT INTO [academic].[Departments]
            (Code, Name, Description)
        VALUES
            ('DSAI',
             N'Data Science & Artificial Intelligence',
             N'Department of Data Science and Artificial Intelligence');

        SET @DepartmentId = SCOPE_IDENTITY();
    END;


    -- 2.2 Create the first course
    IF NOT EXISTS (
        SELECT 1
        FROM [academic].[Courses]
        WHERE Code = 'DSAI-101'
    )
    BEGIN
        INSERT INTO [academic].[Courses]
            (DepartmentId, Code, Title, CreditHours, PassingScore)
        VALUES
            (@DepartmentId,
             'DSAI-101',
             N'Introduction to Data Analysis',
             3,
             60);
    END;


    -- 2.3 Create Summer 2027 term
    IF NOT EXISTS (
        SELECT 1
        FROM [delivery].[AcademicTerms]
        WHERE AcademicYear = 2027
          AND TermCode = 'SUMMER-2027'
    )
    BEGIN
        INSERT INTO [delivery].[AcademicTerms]
            (AcademicYear, TermCode, Name,
             StartDate, EndDate,
             RegistrationStartDate, RegistrationEndDate)
        VALUES
            (2027,
             'SUMMER-2027',
             N'Summer 2027',
             '2027-06-15',
             '2027-08-31',
             '2027-05-01',
             '2027-06-10');
    END;


    -- 2.4 Create a global announcement
    SELECT TOP (1) @CreatedByUserId = Id
    FROM [identity].[Users]
    ORDER BY Id;

    IF @CreatedByUserId IS NULL
        THROW 50001, 'No user exists to create the announcement.', 1;

    IF NOT EXISTS (
        SELECT 1
        FROM [communication].[Announcements]
        WHERE SectionId IS NULL
          AND Title = N'Summer 2027 Registration'
    )
    BEGIN
        INSERT INTO [communication].[Announcements]
            (SectionId, Title, Body, PublishedAtUtc,
             CreatedByUserId, Status)
        VALUES
            (NULL,
             N'Summer 2027 Registration',
             N'Summer 2027 registration opens on 1 May 2027. Registration closes on 10 June 2027.',
             SYSUTCDATETIME(),
             @CreatedByUserId,
             2);
    END;


    -- 2.5 Create the Teaching Assistant role
    IF NOT EXISTS (
        SELECT 1
        FROM [identity].[Roles]
        WHERE Code = 'TEACHING_ASSISTANT'
    )
    BEGIN
        INSERT INTO [identity].[Roles]
            (Code, Name, Description)
        VALUES
            ('TEACHING_ASSISTANT',
             N'Teaching Assistant',
             N'Role for teaching assistants');
    END;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;
END CATCH;


-- Verify the results

SELECT *
FROM [academic].[Departments]
WHERE Code = 'DSAI';

SELECT *
FROM [academic].[Courses]
WHERE Code = 'DSAI-101';

SELECT *
FROM [delivery].[AcademicTerms]
WHERE AcademicYear = 2027
  AND TermCode = 'SUMMER-2027';

SELECT *
FROM [communication].[Announcements]
WHERE Title = N'Summer 2027 Registration';

SELECT *
FROM [identity].[Roles]
WHERE Code = 'TEACHING_ASSISTANT';
