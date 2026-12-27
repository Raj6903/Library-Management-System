-- 05_index.sql : search with and without an index on BookTitle
SET TIMING ON;

-- Separate test table with 100,000 generated books
DROP TABLE IF EXISTS BookSearchTest;

CREATE TABLE BookSearchTest AS
SELECT LEVEL AS BookID,
       'Test Book ' || LEVEL AS BookTitle,
       'Author ' || MOD(LEVEL, 500) AS AuthorName
FROM dual
CONNECT BY LEVEL <= 100000;

BEGIN
    DBMS_STATS.GATHER_TABLE_STATS(USER, 'BOOKSEARCHTEST');
END;
/

-- A. WITHOUT index
SELECT * FROM BookSearchTest WHERE BookTitle = 'Test Book 75000';

EXPLAIN PLAN FOR
SELECT * FROM BookSearchTest WHERE BookTitle = 'Test Book 75000';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Create the index
CREATE INDEX idx_test_title ON BookSearchTest (BookTitle);

-- B. WITH index
SELECT * FROM BookSearchTest WHERE BookTitle = 'Test Book 75000';

EXPLAIN PLAN FOR
SELECT * FROM BookSearchTest WHERE BookTitle = 'Test Book 75000';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- C. Wildcard at the start: the index cannot jump to the match
EXPLAIN PLAN FOR
SELECT * FROM BookSearchTest WHERE BookTitle LIKE '%75000';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- The same index on the library's Book table
CREATE INDEX IF NOT EXISTS idx_book_title ON Book (BookTitle);