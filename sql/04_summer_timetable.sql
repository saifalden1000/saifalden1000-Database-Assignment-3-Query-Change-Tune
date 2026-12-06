
USE [LmsTrainingLab];
GO

SET XACT_ABORT ON;

BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @TargetTermId INT;
    DECLARE @SourceTermId INT;

    -- Find Summer 2027
    SELECT @TargetTermId = Id
    FROM [delivery].[AcademicTerms]
    WHERE AcademicYear = 2027
      AND TermCode = 'SUMMER-2027';

    IF @TargetTermId IS NULL
        THROW 50001, 'Summer 2027 term was not found. Complete Task 2 first.', 1;

    -- Find the most recent term before Summer 2027
    SELECT TOP (1)
        @SourceTermId = Id
    FROM [delivery].[AcademicTerms]
    WHERE Id <> @TargetTermId
    ORDER BY EndDate DESC, StartDate DESC, Id DESC;

    IF @SourceTermId IS NULL
        THROW 50002, 'No previous academic term was found.', 1;

    -- Copy all sections in one INSERT statement
    INSERT INTO [delivery].[Sections]
    (
        CourseId,
        TermId,
        SectionCode,
        Capacity,
        Location,
        CreatedAtUtc,
        DeliveryMode,
        Status
    )
    SELECT
        s.CourseId,
        @TargetTermId,
        s.SectionCode,
        s.Capacity,
        s.Location,
        SYSUTCDATETIME(),
        s.DeliveryMode,
        s.Status
    FROM [delivery].[Sections] AS s
    WHERE s.TermId = @SourceTermId
      AND NOT EXISTS
      (
          SELECT 1
          FROM [delivery].[Sections] AS existing
          WHERE existing.TermId = @TargetTermId
            AND existing.CourseId = s.CourseId
            AND existing.SectionCode = s.SectionCode
      );

    -- Build a mapping between the original and copied section IDs
    CREATE TABLE #SectionMap
    (
        OldSectionId BIGINT PRIMARY KEY,
        NewSectionId BIGINT NOT NULL UNIQUE
    );

    INSERT INTO #SectionMap (OldSectionId, NewSectionId)
    SELECT
        s.Id,
        (
            SELECT target.Id
            FROM [delivery].[Sections] AS target
            WHERE target.TermId = @TargetTermId
              AND target.CourseId = s.CourseId
              AND target.SectionCode = s.SectionCode
        )
    FROM [delivery].[Sections] AS s
    WHERE s.TermId = @SourceTermId;

    -- Copy meeting slots
    INSERT INTO [delivery].[SectionMeetingSlots]
    (
        SectionId,
        DayCode,
        StartTime,
        EndTime
    )
    SELECT
        (
            SELECT m.NewSectionId
            FROM #SectionMap AS m
            WHERE m.OldSectionId = slots.SectionId
        ),
        slots.DayCode,
        slots.StartTime,
        slots.EndTime
    FROM [delivery].[SectionMeetingSlots] AS slots
    WHERE EXISTS
    (
        SELECT 1
        FROM #SectionMap AS m
        WHERE m.OldSectionId = slots.SectionId
    )
    AND NOT EXISTS
    (
        SELECT 1
        FROM [delivery].[SectionMeetingSlots] AS existing
        WHERE existing.SectionId =
        (
            SELECT m.NewSectionId
            FROM #SectionMap AS m
            WHERE m.OldSectionId = slots.SectionId
        )
          AND existing.DayCode = slots.DayCode
          AND existing.StartTime = slots.StartTime
    );

    -- Copy instructor assignments
    INSERT INTO [delivery].[SectionInstructors]
    (
        SectionId,
        InstructorId,
        IsPrimary,
        AssignedAtUtc
    )
    SELECT
        (
            SELECT m.NewSectionId
            FROM #SectionMap AS m
            WHERE m.OldSectionId = si.SectionId
        ),
        si.InstructorId,
        si.IsPrimary,
        SYSUTCDATETIME()
    FROM [delivery].[SectionInstructors] AS si
    WHERE EXISTS
    (
        SELECT 1
        FROM #SectionMap AS m
        WHERE m.OldSectionId = si.SectionId
    )
    AND NOT EXISTS
    (
        SELECT 1
        FROM [delivery].[SectionInstructors] AS existing
        WHERE existing.SectionId =
        (
            SELECT m.NewSectionId
            FROM #SectionMap AS m
            WHERE m.OldSectionId = si.SectionId
        )
          AND existing.InstructorId = si.InstructorId
    );

    COMMIT TRANSACTION;

    -- Show the copied sections
    SELECT *
    FROM [delivery].[Sections]
    WHERE TermId = @TargetTermId
    ORDER BY CourseId, SectionCode;

    DROP TABLE #SectionMap;

END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;
END CATCH;
GO
