-- 03_queries.sql : search, issued books and overdue books

-- Q1: Search books by title (ignores upper/lower case)
SELECT BookID, BookTitle, AuthorName, AvailableCopies
FROM Book
WHERE UPPER(BookTitle) LIKE UPPER('%database%')
ORDER BY BookID;

-- Q2: Search books by author
SELECT BookID, BookTitle, AuthorName, AvailableCopies
FROM Book
WHERE UPPER(AuthorName) LIKE UPPER('%tanenbaum%')
ORDER BY BookID;

-- Q3: Books currently issued to member 201
SELECT m.MemberName, b.BookTitle, i.IssueDate, i.DueDate
FROM Issue i
JOIN Member m ON m.MemberID = i.MemberID
JOIN Book b   ON b.BookID = i.BookID
WHERE i.MemberID = 201
  AND i.ReturnDate IS NULL
ORDER BY i.IssueDate;

-- Q4: Overdue books as on the sample date 27-Dec-2026
SELECT m.MemberName, b.BookTitle, i.DueDate,
       DATE '2026-12-27' - i.DueDate AS DaysOverdue
FROM Issue i
JOIN Member m ON m.MemberID = i.MemberID
JOIN Book b   ON b.BookID = i.BookID
WHERE i.ReturnDate IS NULL
  AND i.DueDate < DATE '2026-12-27'
ORDER BY DaysOverdue DESC;