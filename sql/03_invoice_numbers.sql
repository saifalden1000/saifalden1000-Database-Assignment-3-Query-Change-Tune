
USE [LmsTrainingLab];
GO

-- 3.1 Create a sequence for invoice numbering

IF OBJECT_ID(N'finance.InvoiceNumberSequence', N'SO') IS NULL
BEGIN
    EXEC(N'
        CREATE SEQUENCE [finance].[InvoiceNumberSequence]
        AS INT
        START WITH 1
        INCREMENT BY 1
        MINVALUE 1
        MAXVALUE 999999
        NO CYCLE
        NO CACHE;
    ');
END;
GO

-- Automatically generate the invoice number when it is not supplied

IF NOT EXISTS (
    SELECT 1
    FROM sys.default_constraints
    WHERE name = N'DF_Invoices_InvoiceNumber'
)
BEGIN
    ALTER TABLE [finance].[Invoices]
    ADD CONSTRAINT [DF_Invoices_InvoiceNumber]
    DEFAULT (
        'LAB-INV-2026-' +
        RIGHT(
            '000000' +
            CONVERT(varchar(6),
                NEXT VALUE FOR [finance].[InvoiceNumberSequence]
            ),
            6
        )
    )
    FOR [InvoiceNumber];
END;
GO


-- 3.2 Create a new invoice for an existing student

DECLARE @StudentId BIGINT;
DECLARE @TermId INT;
DECLARE @IssuedAtUtc DATETIME2(0) = SYSUTCDATETIME();

SELECT TOP (1)
    @StudentId = Id
FROM [identity].[StudentProfiles]
ORDER BY Id;

SELECT TOP (1)
    @TermId = Id
FROM [delivery].[AcademicTerms]
ORDER BY
    CASE
        WHEN CONVERT(date, @IssuedAtUtc) BETWEEN StartDate AND EndDate
            THEN 0
        ELSE 1
    END,
    StartDate DESC,
    Id DESC;

IF @StudentId IS NULL
    THROW 50001, 'No existing student was found.', 1;

IF @TermId IS NULL
    THROW 50002, 'No academic term was found.', 1;

INSERT INTO [finance].[Invoices]
(
    StudentId,
    TermId,
    CurrencyCode,
    IssuedAtUtc,
    DueAtUtc,
    TotalAmount,
    PaidAmount,
    CreatedAtUtc,
    Status
)
VALUES
(
    @StudentId,
    @TermId,
    'EGP',
    @IssuedAtUtc,
    DATEADD(DAY, 30, @IssuedAtUtc),
    4500,
    0,
    @IssuedAtUtc,
    1
);

SELECT TOP (1)
    Id,
    InvoiceNumber,
    StudentId,
    TermId,
    CurrencyCode,
    TotalAmount,
    PaidAmount,
    IssuedAtUtc,
    DueAtUtc
FROM [finance].[Invoices]
WHERE StudentId = @StudentId
  AND TermId = @TermId
  AND TotalAmount = 4500
  AND PaidAmount = 0
ORDER BY Id DESC;


-- 3.3 Demonstrate sequence behavior after ROLLBACK

DECLARE @CancelledNumber INT;
DECLARE @NextNumber INT;

BEGIN TRANSACTION;

SELECT @CancelledNumber =
    NEXT VALUE FOR [finance].[InvoiceNumberSequence];

ROLLBACK TRANSACTION;

SELECT @NextNumber =
    NEXT VALUE FOR [finance].[InvoiceNumberSequence];

SELECT
    'LAB-INV-2026-' +
        RIGHT('000000' + CONVERT(varchar(6), @CancelledNumber), 6)
        AS NumberTakenInsideCancelledTransaction,

    'LAB-INV-2026-' +
        RIGHT('000000' + CONVERT(varchar(6), @NextNumber), 6)
        AS NextNumberAfterRollback;
