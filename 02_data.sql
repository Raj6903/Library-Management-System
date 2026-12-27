-- 02_data.sql : sample data. ALWAYS run 01_tables.sql just before this file.

INSERT INTO Book VALUES (101, 'Database System Concepts', 'Abraham Silberschatz', 'Database', 5, 4);
INSERT INTO Book VALUES (102, 'Fundamentals of Database Systems', 'Ramez Elmasri', 'Database', 4, 4);
INSERT INTO Book VALUES (103, 'Introduction to Algorithms', 'Thomas H. Cormen', 'Algorithms', 3, 2);
INSERT INTO Book VALUES (104, 'Operating System Concepts', 'Abraham Silberschatz', 'Operating Systems', 4, 3);
INSERT INTO Book VALUES (105, 'Computer Networks', 'Andrew S. Tanenbaum', 'Networking', 2, 1);
INSERT INTO Book VALUES (106, 'Modern Operating Systems', 'Andrew S. Tanenbaum', 'Operating Systems', 3, 2);
INSERT INTO Book VALUES (107, 'Artificial Intelligence: A Modern Approach', 'Stuart Russell', 'AI', 1, 0);
INSERT INTO Book VALUES (108, 'Clean Code', 'Robert C. Martin', 'Software Engineering', 2, 2);

INSERT INTO Member VALUES (201, 'Asha Patil', 'Student', 'asha@example.com');
INSERT INTO Member VALUES (202, 'Rahul Kulkarni', 'Student', 'rahul@example.com');
INSERT INTO Member VALUES (203, 'Sneha Desai', 'Student', 'sneha@example.com');
INSERT INTO Member VALUES (204, 'Kiran Joshi', 'Faculty', 'kiran@example.com');
INSERT INTO Member VALUES (205, 'Imran Shaikh', 'Student', 'imran@example.com');

-- IssueID and DueDate are filled automatically
INSERT INTO Issue (BookID, MemberID, IssueDate, ReturnDate)
VALUES (101, 201, DATE '2026-12-01', NULL);
INSERT INTO Issue (BookID, MemberID, IssueDate, ReturnDate)
VALUES (103, 201, DATE '2026-12-20', NULL);
INSERT INTO Issue (BookID, MemberID, IssueDate, ReturnDate)
VALUES (105, 201, DATE '2026-12-22', NULL);
INSERT INTO Issue (BookID, MemberID, IssueDate, ReturnDate)
VALUES (102, 202, DATE '2026-11-25', DATE '2026-12-05');
INSERT INTO Issue (BookID, MemberID, IssueDate, ReturnDate)
VALUES (107, 202, DATE '2026-12-05', NULL);
INSERT INTO Issue (BookID, MemberID, IssueDate, ReturnDate)
VALUES (104, 203, DATE '2026-12-18', NULL);
INSERT INTO Issue (BookID, MemberID, IssueDate, ReturnDate)
VALUES (101, 203, DATE '2026-11-10', DATE '2026-11-30');
INSERT INTO Issue (BookID, MemberID, IssueDate, ReturnDate)
VALUES (106, 204, DATE '2026-12-07', NULL);
INSERT INTO Issue (BookID, MemberID, IssueDate, ReturnDate)
VALUES (108, 205, DATE '2026-12-01', DATE '2026-12-14');

COMMIT;

SELECT * FROM Book ORDER BY BookID;
SELECT * FROM Member ORDER BY MemberID;
SELECT * FROM Issue ORDER BY IssueID;