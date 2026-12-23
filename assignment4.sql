USE LmsTrainingLab;
GO

-- ============================================================================
-- Task 01 - The Course Store
-- ============================================================================
SELECT
    c.Code AS Code,
    UPPER(c.Title) AS Course,
    d.Name AS Department,
    CAST(c.CreditHours AS int) AS CreditHours,
    CAST(c.Price AS decimal(18, 2)) AS Price
FROM academic.Courses AS c
INNER JOIN academic.Departments AS d
    ON d.Id = c.DepartmentId
WHERE c.IsActive = 1
ORDER BY
    c.Price DESC,
    c.Code ASC;
GO

-- ============================================================================
-- Task 02 - Every Department, Even the Empty Ones
-- ============================================================================
SELECT
    d.Code AS DeptCode,
    d.Name AS Department,
    c.Code AS CourseCode,
    COALESCE(c.Title, N'No Courses Available') AS Course
FROM academic.Departments AS d
LEFT JOIN academic.Courses AS c
    ON c.DepartmentId = d.Id
WHERE d.IsDeleted = 0
ORDER BY
    d.Name ASC,
    c.Title ASC;
GO

-- ============================================================================
-- Task 03 - The Student Directory
-- ============================================================================
SELECT
    sp.StudentNumber AS StudentNo,
    CONCAT(u.FirstName, N' ', u.LastName) AS FullName,
    u.Email AS Email,
    COALESCE(NULLIF(LTRIM(RTRIM(u.PhoneNumber)), N''), N'Not Provided') AS Phone,
    sp.AdmissionDate AS Admitted,
    DATEDIFF(DAY, sp.AdmissionDate, CAST(SYSUTCDATETIME() AS date)) AS DaysSinceAdmission,
    sp.CurrentGpa AS GPA
FROM identity.StudentProfiles AS sp
INNER JOIN identity.Users AS u
    ON u.Id = sp.UserId
WHERE u.IsDeleted = 0
ORDER BY
    sp.AdmissionDate DESC,
    sp.StudentNumber ASC;
GO

-- ============================================================================
-- Task 04 - The Content Backlog
-- ============================================================================
SELECT
    c.Code AS Code,
    c.Title AS Course,
    CAST(c.CreditHours AS int) AS CreditHours,
    CAST(c.Price AS decimal(18, 2)) AS Price
FROM academic.Courses AS c
WHERE c.IsActive = 1
  AND NOT EXISTS (
      SELECT 1
      FROM content.CourseModules AS m
      WHERE m.CourseId = c.Id
  )
ORDER BY
    c.CreditHours DESC,
    c.Title ASC;
GO

-- ============================================================================
-- Task 05 - The Collections Board
-- ============================================================================
SELECT
    sp.StudentNumber AS StudentNo,
    i.InvoiceNumber AS Invoice,
    CAST(i.TotalAmount AS decimal(18, 2)) AS Total,
    CAST(i.PaidAmount AS decimal(18, 2)) AS Paid,
    CAST(i.TotalAmount - i.PaidAmount AS decimal(18, 2)) AS Remaining,
    i.DueAtUtc AS DueUtc,
    DATEDIFF(DAY, CAST(SYSUTCDATETIME() AS date), CAST(i.DueAtUtc AS date)) AS DaysUntilDue
FROM finance.Invoices AS i
INNER JOIN identity.StudentProfiles AS sp
    ON sp.Id = i.StudentId
WHERE (i.TotalAmount - i.PaidAmount) > 0
ORDER BY
    (i.TotalAmount - i.PaidAmount) DESC,
    i.InvoiceNumber ASC;
GO

-- ============================================================================
-- Task 06 - Big Payments Only
-- ============================================================================
SELECT
    i.InvoiceNumber AS Invoice,
    CAST(i.TotalAmount AS decimal(18, 2)) AS InvoiceTotal,
    CAST(COALESCE(p.Amount, 0) AS decimal(18, 2)) AS Payment,
    p.PaidAtUtc AS PaidAtUtc,
    CASE
        WHEN p.Id IS NOT NULL THEN N'Payment Recorded'
        ELSE N'No Qualifying Payment'
    END AS Status
FROM finance.Invoices AS i
LEFT JOIN finance.Payments AS p
    ON p.InvoiceId = i.Id
   AND p.Amount >= 500
ORDER BY
    i.InvoiceNumber ASC,
    p.PaidAtUtc DESC;
GO

-- ============================================================================
-- Task 07 - The Timetable
-- ============================================================================
SELECT
    c.Title AS Course,
    CONCAT(c.Code, '-', s.SectionCode) AS Section,
    t.Name AS Term,
    s.Capacity AS Seats,
    DATEDIFF(DAY, t.StartDate, t.EndDate) AS TermLengthDays
FROM delivery.Sections AS s
INNER JOIN academic.Courses AS c
    ON c.Id = s.CourseId
INNER JOIN delivery.AcademicTerms AS t
    ON t.Id = s.TermId
WHERE c.IsActive = 1
ORDER BY
    t.StartDate DESC,
    CONCAT(c.Code, '-', s.SectionCode) ASC;
GO

-- ============================================================================
-- Task 08 - The Enrollment Register
-- ============================================================================
SELECT
    sp.StudentNumber AS StudentNo,
    CONCAT(u.FirstName, N' ', u.LastName) AS FullName,
    s.SectionCode AS Section,
    e.EnrolledAtUtc AS EnrolledAtUtc,
    e.FinalScore AS FinalScore,
    COALESCE(e.FinalGrade, 'Pending') AS Grade
FROM delivery.Enrollments AS e
INNER JOIN identity.StudentProfiles AS sp
    ON sp.Id = e.StudentId
INNER JOIN identity.Users AS u
    ON u.Id = sp.UserId
INNER JOIN delivery.Sections AS s
    ON s.Id = e.SectionId
ORDER BY
    e.FinalScore DESC,
    sp.StudentNumber ASC;
GO

-- ============================================================================
-- Task 09 - Ready to Launch?
-- ============================================================================
SELECT
    c.Title AS Course,
    m.Title AS Module,
    l.Title AS Lesson,
    COALESCE(l.EstimatedMinutes, 0) AS Minutes,
    CASE
        WHEN m.Id IS NULL THEN N'Module Missing'
        WHEN l.Id IS NULL THEN N'Lesson Missing'
        WHEN l.IsPublished = 1 THEN N'Ready'
        ELSE N'Draft'
    END AS Status
FROM academic.Courses AS c
LEFT JOIN content.CourseModules AS m
    ON m.CourseId = c.Id
LEFT JOIN content.Lessons AS l
    ON l.ModuleId = m.Id
ORDER BY
    c.Title ASC,
    m.SortOrder ASC,
    l.SortOrder ASC;
GO

-- ============================================================================
-- Task 10 - Who Teaches What
-- ============================================================================
SELECT
    ip.EmployeeNumber AS EmployeeNo,
    CONCAT(u.FirstName, N' ', u.LastName) AS Instructor,
    ip.AcademicTitle AS Title,
    c.Title AS Course,
    s.SectionCode AS Section,
    DATEDIFF(MONTH, ip.HireDate, CAST(SYSUTCDATETIME() AS date)) AS MonthsOfService,
    CASE
        WHEN si.IsPrimary = 1 THEN N'Lead Instructor'
        ELSE N'Supporting Instructor'
    END AS Responsibility
FROM delivery.SectionInstructors AS si
INNER JOIN identity.InstructorProfiles AS ip
    ON ip.Id = si.InstructorId
INNER JOIN identity.Users AS u
    ON u.Id = ip.UserId
INNER JOIN delivery.Sections AS s
    ON s.Id = si.SectionId
INNER JOIN academic.Courses AS c
    ON c.Id = s.CourseId
ORDER BY
    ip.HireDate ASC,
    CONCAT(u.FirstName, N' ', u.LastName) ASC;
GO

-- ============================================================================
-- Task 11 - Passed or Failed?
-- ============================================================================
SELECT
    sp.StudentNumber AS StudentNo,
    CONCAT(u.FirstName, N' ', u.LastName) AS Name,
    c.Code AS Code,
    c.Title AS Course,
    s.SectionCode AS Section,
    CAST(c.PassingScore AS decimal(18, 2)) AS PassMark,
    e.FinalScore AS Score,
    CASE
        WHEN e.FinalScore IS NULL THEN NULL
        ELSE CAST(e.FinalScore - c.PassingScore AS decimal(18, 2))
    END AS Difference,
    CASE
        WHEN e.FinalScore IS NULL THEN N'Pending'
        WHEN e.FinalScore >= c.PassingScore THEN N'Passed'
        ELSE N'Failed'
    END AS Result
FROM delivery.Enrollments AS e
INNER JOIN identity.StudentProfiles AS sp
    ON sp.Id = e.StudentId
INNER JOIN identity.Users AS u
    ON u.Id = sp.UserId
INNER JOIN delivery.Sections AS s
    ON s.Id = e.SectionId
INNER JOIN academic.Courses AS c
    ON c.Id = s.CourseId
ORDER BY
    c.Title ASC,
    e.FinalScore DESC;
GO

-- ============================================================================
-- Task 12 - Sections Filling Up
-- ============================================================================
SELECT
    c.Title AS Course,
    s.SectionCode AS Section,
    s.Capacity AS Capacity,
    COUNT(e.Id) AS SeatsTaken,
    s.Capacity - COUNT(e.Id) AS SeatsLeft,
    CAST(
        COUNT(e.Id) * 100.0 / NULLIF(s.Capacity, 0)
        AS decimal(10, 2)
    ) AS OccupancyPct
FROM delivery.Sections AS s
INNER JOIN academic.Courses AS c
    ON c.Id = s.CourseId
INNER JOIN delivery.Enrollments AS e
    ON e.SectionId = s.Id
INNER JOIN ref.EnrollmentStatuses AS es
    ON es.Id = e.EnrollmentStatusId
WHERE c.IsActive = 1
  AND es.CountsTowardCapacity = 1
GROUP BY
    s.Id,
    c.Title,
    s.SectionCode,
    s.Capacity
HAVING COUNT(e.Id) >= 20
ORDER BY
    OccupancyPct DESC,
    s.SectionCode ASC;
GO

-- ============================================================================
-- Task 13 - The Honor Roll of Courses
-- ============================================================================
SELECT
    c.Code AS Code,
    c.Title AS Course,
    COUNT(e.Id) AS Graded,
    CAST(MAX(e.FinalScore) AS decimal(10, 2)) AS Highest,
    CAST(MIN(e.FinalScore) AS decimal(10, 2)) AS Lowest,
    CAST(AVG(e.FinalScore) AS decimal(10, 2)) AS Average,
    SUM(CASE WHEN e.FinalScore >= c.PassingScore THEN 1 ELSE 0 END) AS Passed,
    SUM(CASE WHEN e.FinalScore <  c.PassingScore THEN 1 ELSE 0 END) AS Failed
FROM academic.Courses AS c
INNER JOIN delivery.Sections AS s
    ON s.CourseId = c.Id
INNER JOIN delivery.Enrollments AS e
    ON e.SectionId = s.Id
WHERE c.IsActive = 1
  AND e.FinalScore IS NOT NULL
GROUP BY
    c.Id,
    c.Code,
    c.Title,
    c.PassingScore
HAVING COUNT(e.Id) >= 10
   AND AVG(e.FinalScore) >= 85
ORDER BY
    AVG(e.FinalScore) DESC,
    c.Code ASC;
GO

-- ============================================================================
-- Task 14 - The Monthly Dashboard
-- ============================================================================
SELECT
    YEAR(e.EnrolledAtUtc) AS [Year],
    MONTH(e.EnrolledAtUtc) AS MonthNumber,
    DATENAME(MONTH, e.EnrolledAtUtc) AS [Month],
    COUNT(e.Id) AS Enrollments,
    COUNT(DISTINCT e.StudentId) AS Students,
    COUNT(DISTINCT s.CourseId) AS Courses
FROM delivery.Enrollments AS e
INNER JOIN delivery.Sections AS s
    ON s.Id = e.SectionId
WHERE YEAR(e.EnrolledAtUtc) = YEAR(SYSUTCDATETIME())
GROUP BY
    YEAR(e.EnrolledAtUtc),
    MONTH(e.EnrolledAtUtc),
    DATENAME(MONTH, e.EnrolledAtUtc)
HAVING COUNT(e.Id) >= 20
ORDER BY
    YEAR(e.EnrolledAtUtc) ASC,
    MONTH(e.EnrolledAtUtc) ASC;
GO

-- ============================================================================
-- Task 15 - The Premium Shelf
-- ============================================================================
SELECT
    c.Code AS Code,
    c.Title AS Course,
    CAST(c.Price AS decimal(18, 2)) AS Price
FROM academic.Courses AS c
WHERE c.IsActive = 1
  AND c.Price > (
      SELECT AVG(c2.Price)
      FROM academic.Courses AS c2
      WHERE c2.IsActive = 1
  )
ORDER BY
    c.Price DESC,
    c.Code ASC;
GO

-- ============================================================================
-- Task 16 - The Two Heaviest Levels
-- ============================================================================
SELECT
    c.Code AS Code,
    c.Title AS Course,
    CAST(c.CreditHours AS int) AS CreditHours,
    CAST(c.Price AS decimal(18, 2)) AS Price
FROM academic.Courses AS c
WHERE c.IsActive = 1
  AND c.CreditHours IN (
      SELECT DISTINCT TOP (2) c2.CreditHours
      FROM academic.Courses AS c2
      WHERE c2.IsActive = 1
      ORDER BY c2.CreditHours DESC
  )
ORDER BY
    c.CreditHours DESC,
    c.Price DESC,
    c.Code ASC;
GO

-- ============================================================================
-- Task 17 - The Runner-Up Price
-- ============================================================================
SELECT
    c.Code AS Code,
    c.Title AS Course,
    CAST(c.CreditHours AS int) AS CreditHours,
    CAST(c.Price AS decimal(18, 2)) AS Price
FROM academic.Courses AS c
WHERE c.IsActive = 1
  AND c.Price = (
      SELECT MAX(c2.Price)
      FROM academic.Courses AS c2
      WHERE c2.IsActive = 1
        AND c2.Price < (
            SELECT MAX(c3.Price)
            FROM academic.Courses AS c3
            WHERE c3.IsActive = 1
        )
  )
ORDER BY
    c.CreditHours DESC,
    c.Title ASC,
    c.Code ASC;
GO

-- ============================================================================
-- Task 18 - Each Department's Flagship
-- ============================================================================
SELECT
    UPPER(d.Name) AS Department,
    c.Code AS Code,
    c.Title AS Course,
    CAST(c.Price AS decimal(18, 2)) AS Price
FROM academic.Courses AS c
INNER JOIN academic.Departments AS d
    ON d.Id = c.DepartmentId
WHERE c.IsActive = 1
  AND NOT EXISTS (
      SELECT 1
      FROM academic.Courses AS c2
      WHERE c2.DepartmentId = c.DepartmentId
        AND c2.IsActive = 1
        AND c2.Price > c.Price
  )
ORDER BY
    d.Name ASC,
    c.Title ASC,
    c.Code ASC;
GO

-- ============================================================================
-- Task 19 - Fair Department Ranking
-- ============================================================================
SELECT
    d.Name AS Department,
    COUNT(*) AS GradedCourses,
    CAST(AVG(ca.CourseAvg) AS decimal(10, 2)) AS DepartmentAverage
FROM (
    SELECT
        c.DepartmentId,
        c.Id AS CourseId,
        AVG(CAST(e.FinalScore AS decimal(18, 6))) AS CourseAvg
    FROM academic.Courses AS c
    INNER JOIN delivery.Sections AS s
        ON s.CourseId = c.Id
    INNER JOIN delivery.Enrollments AS e
        ON e.SectionId = s.Id
    WHERE e.FinalScore IS NOT NULL
    GROUP BY
        c.DepartmentId,
        c.Id
) AS ca
INNER JOIN academic.Departments AS d
    ON d.Id = ca.DepartmentId
GROUP BY
    d.Id,
    d.Name
ORDER BY
    AVG(ca.CourseAvg) DESC,
    d.Name ASC;
GO

-- ============================================================================
-- Task 20 - Two Developers, One Report

-- ============================================================================
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

-- Developer A
SELECT DISTINCT
    s.Id,
    s.StudentNumber
FROM identity.StudentProfiles AS s
INNER JOIN delivery.Enrollments AS e
    ON e.StudentId = s.Id
ORDER BY s.StudentNumber, s.Id;

-- Developer B
SELECT
    s.Id,
    s.StudentNumber
FROM identity.StudentProfiles AS s
WHERE EXISTS (
    SELECT 1
    FROM delivery.Enrollments AS e
    WHERE e.StudentId = s.Id
)
ORDER BY s.StudentNumber, s.Id;
GO

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO