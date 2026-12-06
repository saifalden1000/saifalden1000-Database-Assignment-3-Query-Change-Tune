
USE [LmsTrainingLab];
GO

DECLARE @NowUtc datetime2(0) = SYSUTCDATETIME();

-- 1.1
IF OBJECT_ID('tempdb..#FinanceMeeting') IS NOT NULL
    DROP TABLE #FinanceMeeting;

SELECT
    i.InvoiceNumber,
    (
        SELECT CONCAT(u.FirstName, N' ', u.LastName)
        FROM [identity].Users AS u
        WHERE u.Id = (
            SELECT sp.UserId
            FROM [identity].StudentProfiles AS sp
            WHERE sp.Id = i.StudentId
        )
    ) AS StudentName,
    i.TotalAmount AS InvoiceAmount,
    i.PaidAmount AS AmountPaid,
    i.TotalAmount - i.PaidAmount AS RemainingAmount,
    DATEDIFF(DAY, i.DueAtUtc, @NowUtc) AS DaysLate,

    -- 1.2
    CASE
        WHEN DATEADD(MONTH, 2, i.DueAtUtc) < @NowUtc
             OR i.TotalAmount - i.PaidAmount > 10000
            THEN 'Urgent'
        WHEN DATEADD(MONTH, 1, i.DueAtUtc) < @NowUtc
            THEN 'Medium'
        ELSE 'Low'
    END AS Priority

INTO #FinanceMeeting
FROM finance.Invoices AS i
WHERE i.DueAtUtc < @NowUtc
  AND i.PaidAmount < i.TotalAmount;


-- 1.3
SELECT
    InvoiceNumber,
    StudentName,
    InvoiceAmount,
    AmountPaid,
    RemainingAmount,
    DaysLate,
    Priority
FROM #FinanceMeeting
ORDER BY
    CASE Priority
        WHEN 'Urgent' THEN 1
        WHEN 'Medium' THEN 2
        ELSE 3
    END,
    RemainingAmount DESC,
    InvoiceNumber ASC;
