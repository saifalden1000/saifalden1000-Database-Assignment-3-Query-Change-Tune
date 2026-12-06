## Task 6 — Reading the Plan

### Expected execution plan

I expect SQL Server to

1. Scan or seek the Invoices table to find invoices that are overdue and not fully paid.
2. Calculate the Remaining amount and Urgency values.
3. Join the matching invoices with StudentProfiles using StudentId.
4. Sort the results by Remaining amount in descending order.
5. Return only the first 15 rows using TOP.

I expect operators such as a Clustered Index Scan or Seek,
Nested Loops or Hash Match, Compute Scalar, Top, and Sort.

These are predictions. The actual execution plan will determine
which operators SQL Server really uses.

### Actual execution statistics

The query returned 15 rows.

| Measurement                   | Result |
| ----------------------------- | -----: |
| Invoices logical reads        | 11,007 |
| StudentProfiles logical reads |    286 |
| Total logical reads           | 11,293 |
| Physical reads                |      0 |
| CPU time                      | 468 ms |
| Elapsed time                  | 149 ms |

The Invoices table accounted for most of the logical reads.

No physical reads were reported, meaning the required pages were available in memory during this execution.

The Worktable reported 229 read-ahead reads. This needs to be investigated using the actual execution plan.

CPU time was greater than elapsed time, which can occur when SQL Server executes parts of a query in parallel.

### Actual execution plan analysis

The actual execution plan contained the following operators:

1. Clustered Index Scan on Invoices:
   SQL Server scanned the clustered index to evaluate the overdue and unpaid invoice conditions. It processed 401,623 actual rows compared with 205,320 estimated rows. Its estimated cost was 75%.

2. Compute Scalar:
   Evaluates calculated expressions, including the remaining invoice amount and urgency.

3. Sort:
   Orders the qualifying invoices by remaining amount in descending order. It processed 96 actual rows compared with 15 estimated rows. Its estimated cost was 24%.

4. Nested Loops (Inner Join):
   Matches invoices with StudentProfiles using StudentId. It produced 95 actual rows compared with 15 estimated rows.

5. Clustered Index Seek on StudentProfiles:
   Uses the clustered primary key to find the matching student records. It processed 95 actual rows compared with 16 estimated rows.

6. Parallelism (Gather Streams):
   Combines rows from parallel execution workers into a single stream.

7. Top:
   Returns only the first 15 rows.

8. Compute Scalar:
   Completes calculated expressions required for the output.

The optimizer underestimated the number of rows processed by the Sort and Nested Loops operators. The largest estimated cost was the Invoices Clustered Index Scan.

The execution statistics showed 11,293 logical reads, 468 ms CPU time, and 149 ms elapsed time.

The actual execution plan confirmed that the query scans a large number of invoice records before returning only 15 results.

The Clustered Index Seek on [identity].[StudentProfiles] uses
the clustered index to retrieve matching student records.

It returned 95 actual rows, while SQL Server estimated
approximately 16 rows. The operator executed 96 times,
because it was used repeatedly by the Nested Loops join.

Its estimated operator cost was 1% of the total plan.

### 7.1 — March 2026 registrations

Problem:
YEAR() and MONTH() were applied to CreatedAtUtc,
making the predicate non-SARGable.

Before:
SQL Server used an Index Scan on IX_Users_CreatedAtUtc.

After:
The date-range condition allowed SQL Server to use
an Index Seek on IX_Users_CreatedAtUtc.

Both queries returned 6,928 rows.

Conclusion:
Using a date range instead of applying functions
to the indexed column allowed SQL Server to seek
into the index more efficiently..

### 7.2 — Payments of the Last 30 Days

Problem:
DATEDIFF() was applied to PaidAtUtc, preventing
an efficient index seek.

Before:

- Logical reads: 1,871
- CPU time: 47 ms
- Elapsed time: 137 ms
- Rows returned: 20,018

After:

- Logical reads: 96
- CPU time: 15 ms
- Elapsed time: 71 ms
- Rows returned: 20,018

Solution:
Replaced DATEDIFF() with a date boundary calculated
using DATEADD() and compared PaidAtUtc directly.

The optimized query reduced logical reads by
approximately 94.9%, while returning the same rows.

## Task 8 — When the Estimate Is Wrong

### What happened?

The stored procedure was compiled using the RARE parameter,
which returned only 10 rows. SQL Server cached the execution
plan using this estimate.

When the procedure was executed with HOT, it returned
30,000 rows, but SQL Server reused the cached plan.

### Why did it happen?

The optimizer estimated 10 rows but the actual Sort
operator processed 30,000 rows.

The Sort received only 1,024 KB of memory, which was
not sufficient to complete the operation in memory.

### Sort Spill warning

- Estimated rows: 10
- Actual rows: 30,000
- Spill level: 2
- Spilled threads: 1
- Pages written to tempdb: 9,660
- Pages read from tempdb: 9,660
- Granted memory: 1,024 KB
- Used memory: 1,024 KB

Spill level 2 means multiple passes over the data
were required to complete the sort.

### Why is it slow?

Writing and reading temporary data through tempdb
introduces additional I/O operations compared with
sorting entirely in memory.

### How the problem was fixed

Updated the table statistics using FULLSCAN so SQL Server
could obtain accurate row estimates.

Created a composite index on (Category, SortKey DESC)
including Payload.

Added OPTION (RECOMPILE) so the procedure compiles using
the current parameter value.

The new execution plan uses an Index Seek and does not
contain a Sort operator.

Therefore, the Sort Spill warning is gone.

### Conclusion

Accurate statistics help SQL Server estimate row counts.
A suitable index can also eliminate unnecessary sorting,
reducing memory requirements and avoiding tempdb spills.

## Task 9 — One of Each

### 9.1 DISTINCT on an unindexed column

Query:
SELECT DISTINCT UnindexedValue
FROM [dbo].[Task8SortSpillLab];

Execution plan:

- Clustered Index Scan: reads 30,010 rows because
  UnindexedValue does not have an index.
- Hash Match (Aggregate): removes duplicates using
  a hash table and returns 100 distinct values.

### Alternative operator: Stream Aggregate

Stream Aggregate is a cheaper alternative when the
input is already ordered by the grouping column.

It processes consecutive equal values and outputs
one row for each distinct value.

An index on UnindexedValue could provide the required
ordering and allow SQL Server to use Stream Aggregate.

### 9.3 DISTINCT on an already unique column

Query:
SELECT DISTINCT Id
FROM [dbo].[Task8SortSpillLab];

Execution plan:

SQL Server used a Nonclustered Index Scan and processed
30,010 rows.

No Hash Match or Stream Aggregate was needed because
Id is already unique as the clustered primary key.

SQL Server selected a nonclustered index that also
contains the clustered key Id, avoiding the need
to scan the clustered index.

Conclusion:
Using DISTINCT on an already unique column is
unnecessary because duplicate values cannot exist.

## Task 10 — When to Use Numbers and GUIDs

### Numeric IDs

Numeric IDs such as INT and BIGINT are suitable when
the application uses a central database to generate IDs.

Advantages:

- Smaller storage size than GUIDs.
- Faster comparisons and generally more efficient indexes.
- Easy to read and understand.
- Sequential values work well with clustered indexes.

Disadvantages:

- IDs usually need a central database or sequence to generate them.
- Multiple independent systems can generate conflicting IDs
  unless they coordinate.
- Sequential IDs are predictable and can expose record counts
  or make records easier to enumerate.

### GUIDs

GUIDs (UNIQUEIDENTIFIER) are 128-bit identifiers that can
be generated independently by different applications.

Advantages:

- Very low probability of generating duplicate IDs.
- Can be generated before inserting a record into the database.
- Useful when multiple applications or distributed systems
  create records independently.
- IDs can be exchanged between systems without coordinating
  a central numeric sequence.

Disadvantages:

- Require 16 bytes, compared with 4 bytes for INT
  and 8 bytes for BIGINT.
- Larger indexes require more storage and memory.
- Random GUID values can cause index fragmentation
  when used as clustered index keys.
- Harder to read and communicate manually.

### Conclusion

Use INT or BIGINT when an application has a central database
and needs compact, efficient primary keys.

Use GUIDs when records must be created independently across
multiple applications or distributed systems.

The choice depends on the application's architecture,
storage requirements, indexing needs, and integration model.

## Task 13 — The Nightly Website Sync

Created dbo.WebsiteCourseCatalog as the website's
independent course catalog.

Used one MERGE statement for each synchronization run.

The MERGE:

- Inserts new active courses.
- Updates existing courses when code, title or credit
  hours change.
- Updates IsVisible to 0 when a course becomes inactive.
- Never deletes website catalog records.

OUTPUT $action displays the changes made during each run.

### Testing

First run:
The active courses were synchronized into the website catalog.

Second run:
Renaming one course updated its website title.
Deactivating another course changed its visibility to 0.

Third run:
No rows were returned by OUTPUT, showing that
the website catalog was already synchronized.

Conclusion:
The synchronization is idempotent: running it again
without further source changes does not modify the catalog.
