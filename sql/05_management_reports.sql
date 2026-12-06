
USE [LmsTrainingLab];
GO

-- 5.1 Course catalog
SELECT
    Code AS [Course Code],
    Title AS [Course Title],
    CreditHours AS [Credit Hours]
FROM [academic].[Courses]
ORDER BY CreditHours DESC, Title ASC;


-- 5.2 Five random students
SELECT TOP (5)
    Id,
    StudentNumber,
    AdmissionDate
FROM [identity].[StudentProfiles]
ORDER BY NEWID();


-- 5.3 Emails with spaces at the beginning or end
SELECT
    Id,
    Email
FROM [identity].[Users]
WHERE DATALENGTH(Email) <>
      DATALENGTH(LTRIM(RTRIM(Email)));


-- 5.4 Emails that are not stored in lowercase
SELECT
    Id,
    Email
FROM [identity].[Users]
WHERE Email COLLATE Latin1_General_100_BIN2 <>
      LOWER(Email) COLLATE Latin1_General_100_BIN2;


-- 5.5 Clearly invalid email addresses
SELECT
    Id,
    Email
FROM [identity].[Users]
WHERE CHARINDEX('@', Email) = 0
   OR CHARINDEX('@', Email) = 1
   OR CHARINDEX('.', Email, CHARINDEX('@', Email) + 1) = 0;


-- 5.6 Distinct email providers
SELECT DISTINCT
    SUBSTRING(
        Email,
        CHARINDEX('@', Email) + 1,
        LEN(Email)
    ) AS EmailProvider
FROM [identity].[Users]
WHERE CHARINDEX('@', Email) > 0
ORDER BY EmailProvider ASC;


-- 5.7 Users ordered by most recent login, NULL values last
SELECT
    Id,
    FirstName,
    LastName,
    Email,
    LastLoginAtUtc
FROM [identity].[Users]
ORDER BY
    CASE WHEN LastLoginAtUtc IS NULL THEN 1 ELSE 0 END,
    LastLoginAtUtc DESC;


-- 5.8 Payments received during October 2026
SELECT
    Id,
    InvoiceId,
    Amount,
    CurrencyCode,
    PaidAtUtc
FROM [finance].[Payments]
WHERE PaidAtUtc >= '2026-10-01'
  AND PaidAtUtc <  '2026-11-01'
ORDER BY PaidAtUtc ASC;


-- 5.9 Payments between midnight and 5 AM Cairo time
SELECT
    Id,
    InvoiceId,
    Amount,
    PaidAtUtc,
    PaidAtUtc AT TIME ZONE 'UTC'
               AT TIME ZONE 'Egypt Standard Time' AS PaidAtCairo
FROM [finance].[Payments]
WHERE CAST(
    PaidAtUtc AT TIME ZONE 'UTC'
              AT TIME ZONE 'Egypt Standard Time'
    AS time
) >= '00:00:00'
  AND CAST(
    PaidAtUtc AT TIME ZONE 'UTC'
              AT TIME ZONE 'Egypt Standard Time'
    AS time
) < '05:00:00';


-- 5.10 Attendance sessions held on Friday
SELECT
    Id,
    SectionId,
    SessionDate,
    StartsAtUtc,
    EndsAtUtc,
    Topic
FROM [attendance].[AttendanceSessions]
WHERE DATEDIFF(DAY, '19000105', SessionDate) % 7 = 0;


-- 5.11 Egyptian mobile numbers only
SELECT
    Id,
    FirstName,
    LastName,
    PhoneNumber
FROM [identity].[Users]
WHERE
    REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
        PhoneNumber, N' ', N''), N'-', N''), N'(', N''), N')', N''), N'+', N''), N'.', N'')
        LIKE N'010%'
 OR REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
        PhoneNumber, N' ', N''), N'-', N''), N'(', N''), N')', N''), N'+', N''), N'.', N'')
        LIKE N'011%'
 OR REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
        PhoneNumber, N' ', N''), N'-', N''), N'(', N''), N')', N''), N'+', N''), N'.', N'')
        LIKE N'012%'
 OR REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
        PhoneNumber, N' ', N''), N'-', N''), N'(', N''), N')', N''), N'+', N''), N'.', N'')
        LIKE N'015%'
 OR REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
        PhoneNumber, N' ', N''), N'-', N''), N'(', N''), N')', N''), N'+', N''), N'.', N'')
        LIKE N'2010%'
 OR REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
        PhoneNumber, N' ', N''), N'-', N''), N'(', N''), N')', N''), N'+', N''), N'.', N'')
        LIKE N'2011%'
 OR REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
        PhoneNumber, N' ', N''), N'-', N''), N'(', N''), N')', N''), N'+', N''), N'.', N'')
        LIKE N'2012%'
 OR REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
        PhoneNumber, N' ', N''), N'-', N''), N'(', N''), N')', N''), N'+', N''), N'.', N'')
        LIKE N'2015%'
 OR REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
        PhoneNumber, N' ', N''), N'-', N''), N'(', N''), N')', N''), N'+', N''), N'.', N'')
        LIKE N'002010%'
 OR REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
        PhoneNumber, N' ', N''), N'-', N''), N'(', N''), N')', N''), N'+', N''), N'.', N'')
        LIKE N'002011%'
 OR REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
        PhoneNumber, N' ', N''), N'-', N''), N'(', N''), N')', N''), N'+', N''), N'.', N'')
        LIKE N'002012%'
 OR REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
        PhoneNumber, N' ', N''), N'-', N''), N'(', N''), N')', N''), N'+', N''), N'.', N'')
        LIKE N'002015%';


-- 5.12 Mask phone numbers
SELECT
    Id,
    FirstName,
    LastName,
    PhoneNumber,
    CASE
        WHEN PhoneNumber IS NULL THEN NULL
        WHEN LEN(PhoneNumber) <= 5
            THEN REPLICATE('*', LEN(PhoneNumber))
        ELSE
            LEFT(PhoneNumber, 3)
            + REPLICATE('*', LEN(PhoneNumber) - 5)
            + RIGHT(PhoneNumber, 2)
    END AS MaskedPhoneNumber
FROM [identity].[Users]
WHERE PhoneNumber IS NOT NULL;


-- 5.13 Extract the running number from invoice numbers
SELECT
    Id,
    InvoiceNumber,
    TRY_CONVERT(
        BIGINT,
        CASE
            WHEN CHARINDEX('-', REVERSE(InvoiceNumber)) > 0
            THEN RIGHT(
                InvoiceNumber,
                CHARINDEX('-', REVERSE(InvoiceNumber)) - 1
            )
        END
    ) AS RunningNumber
FROM [finance].[Invoices]
ORDER BY RunningNumber ASC;


-- 5.14 Format lesson duration
SELECT
    Id,
    Title,
    EstimatedMinutes,
    CASE
        WHEN EstimatedMinutes IS NULL THEN 'Not set'
        WHEN EstimatedMinutes < 60
            THEN CONCAT(EstimatedMinutes, ' min')
        ELSE
            CONCAT(
                EstimatedMinutes / 60,
                ' h ',
                EstimatedMinutes % 60,
                ' min'
            )
    END AS LessonLength
FROM [content].[Lessons];


-- 5.15 Announcements containing a percentage
SELECT
    Id,
    Title,
    Body
FROM [communication].[Announcements]
WHERE CHARINDEX(N'%', Title) > 0
   OR CHARINDEX(N'%', Body) > 0;


-- 5.16 Five largest invoices, including ties
SELECT TOP (5) WITH TIES
    Id,
    InvoiceNumber,
    TotalAmount,
    CurrencyCode
FROM [finance].[Invoices]
ORDER BY TotalAmount DESC;


-- 5.17 Top 10 percent of payments by amount
SELECT TOP (10) PERCENT
    Id,
    InvoiceId,
    Amount,
    CurrencyCode,
    PaidAtUtc
FROM [finance].[Payments]
ORDER BY Amount DESC;


-- 5.18 Sections not located in Hall A, including NULL locations
SELECT
    Id,
    CourseId,
    TermId,
    SectionCode,
    Location
FROM [delivery].[Sections]
WHERE Location <> N'Hall A'
   OR Location IS NULL;


-- 5.19 Invoices with outstanding balances
SELECT
    Id,
    InvoiceNumber,
    TotalAmount,
    PaidAmount,
    TotalAmount - PaidAmount AS AmountOwed,

    CASE
        WHEN PaidAmount = 0 THEN 'Not paid'
        ELSE 'Partially paid'
    END AS PaymentState,

    CASE
        WHEN DueAtUtc IS NOT NULL
         AND DueAtUtc < SYSUTCDATETIME()
            THEN 'Overdue'
        ELSE 'Not overdue'
    END AS OverdueStatus,

    CAST(
        100.0 * PaidAmount / NULLIF(TotalAmount, 0)
        AS DECIMAL(5, 1)
    ) AS PercentagePaid

FROM [finance].[Invoices]
WHERE TotalAmount > PaidAmount
ORDER BY AmountOwed DESC;


-- 5.20 Page 3 of users, 20 users per page
SELECT
    Id,
    FirstName,
    LastName,
    Email,
    CreatedAtUtc
FROM [identity].[Users]
ORDER BY CreatedAtUtc DESC, Id DESC
OFFSET 40 ROWS
FETCH NEXT 20 ROWS ONLY;


-- 5.21 Next 50 audit logs using keyset pagination
DECLARE @LastSeenId INT = 0;
-- Replace 0 with the last Id displayed on the previous page.

SELECT TOP (50)
    Id,
    OccurredAtUtc,
    ActorUserId,
    ActionCode,
    EntitySchema,
    EntityName,
    EntityKey,
    CorrelationId,
    OldValuesJson,
    NewValuesJson,
    ClientIpAddress
FROM [operations].[AuditLogs]
WHERE Id > @LastSeenId
ORDER BY Id ASC;


-- 5.22 Correct query for the latest 10 payments
SELECT TOP (10)
    Id,
    InvoiceId,
    Amount,
    CurrencyCode,
    PaidAtUtc
FROM [finance].[Payments]
ORDER BY PaidAtUtc DESC, Id DESC;


-- 5.23 Ten longest published lesson titles that exceed 40 characters

SELECT TOP (10)
    UPPER(TRIM(Title)) AS LessonTitle,
    LEN(MAX(UPPER(TRIM(Title)))) AS TitleLength,

    CASE
        WHEN MIN(EstimatedMinutes) IS NULL THEN 'Not set'
        WHEN MIN(EstimatedMinutes) <= 15 THEN 'Quick'
        WHEN MIN(EstimatedMinutes) <= 45 THEN 'Standard'
        ELSE 'Long'
    END AS DurationCategory

FROM [content].[Lessons]
WHERE IsPublished = 1
  AND LEN(TRIM(Title)) > 40

GROUP BY UPPER(TRIM(Title))

ORDER BY TitleLength DESC,
         LessonTitle ASC;


-- 5.24 Overview of overdue invoices by month, currency and payment state
SELECT TOP (12)
    CONVERT(CHAR(7), DueAtUtc, 126) AS DueMonth,
    CurrencyCode,

    CASE
        WHEN PaidAmount = 0 THEN 'Not paid'
        ELSE 'Partially paid'
    END AS PaymentState,

    COUNT(*) AS InvoiceCount,
    SUM(TotalAmount - PaidAmount) AS TotalOutstanding

FROM [finance].[Invoices]
WHERE DueAtUtc < SYSUTCDATETIME()
  AND PaidAmount < TotalAmount

GROUP BY
    CONVERT(CHAR(7), DueAtUtc, 126),
    CurrencyCode,
    CASE
        WHEN PaidAmount = 0 THEN 'Not paid'
        ELSE 'Partially paid'
    END

ORDER BY
    DueMonth DESC,
    CurrencyCode ASC,
    PaymentState ASC;
GO
