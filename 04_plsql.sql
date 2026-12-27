-- 04_plsql.sql : function, procedure and test cases
SET SERVEROUTPUT ON;

-- Function: number of books a member currently holds
CREATE OR REPLACE FUNCTION count_issued (p_member_id IN NUMBER)
RETURN NUMBER
IS
    v_count NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_count
    FROM Issue
    WHERE MemberID = p_member_id AND ReturnDate IS NULL;
    RETURN v_count;
END;
/

-- Procedure: issue or return a book
CREATE OR REPLACE PROCEDURE manage_book (
    p_action    IN VARCHAR2,   -- 'ISSUE' or 'RETURN'
    p_member_id IN NUMBER,
    p_book_id   IN NUMBER,
    p_date      IN DATE
)
IS
    v_member    NUMBER;
    v_available NUMBER;
    v_same      NUMBER;
BEGIN
    -- Check that member and book exist, and lock their rows
    SELECT MemberID INTO v_member
    FROM Member WHERE MemberID = p_member_id FOR UPDATE;
    SELECT AvailableCopies INTO v_available
    FROM Book WHERE BookID = p_book_id FOR UPDATE;
    IF UPPER(p_action) = 'ISSUE' THEN
        SELECT COUNT(*) INTO v_same
        FROM Issue
        WHERE MemberID = p_member_id AND BookID = p_book_id AND ReturnDate IS NULL;
        IF count_issued(p_member_id) >= 3 THEN
            RAISE_APPLICATION_ERROR(-20001, 'Limit of 3 books reached');
        ELSIF v_same > 0 THEN
            RAISE_APPLICATION_ERROR(-20002, 'Member already has this book');
        ELSIF v_available = 0 THEN
            RAISE_APPLICATION_ERROR(-20003, 'No copies available');
        END IF;
        INSERT INTO Issue (BookID, MemberID, IssueDate, DueDate)
        VALUES (p_book_id, p_member_id, p_date, p_date + 14);
        UPDATE Book SET AvailableCopies = AvailableCopies - 1
        WHERE BookID = p_book_id;
        DBMS_OUTPUT.PUT_LINE('Book issued. Due on ' || TO_CHAR(p_date + 14, 'DD-Mon-YYYY'));
    ELSIF UPPER(p_action) = 'RETURN' THEN
        UPDATE Issue SET ReturnDate = p_date
        WHERE MemberID = p_member_id AND BookID = p_book_id AND ReturnDate IS NULL;
        IF SQL%ROWCOUNT = 0 THEN
            RAISE_APPLICATION_ERROR(-20004, 'This book is not issued to this member');
        END IF;
        UPDATE Book SET AvailableCopies = AvailableCopies + 1
        WHERE BookID = p_book_id;
        DBMS_OUTPUT.PUT_LINE('Book returned');
    ELSE
        RAISE_APPLICATION_ERROR(-20005, 'Action must be ISSUE or RETURN');
    END IF;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20006, 'Member or book not found');
END;
/

-- Test 1: successful issue (member 205, book 102)
BEGIN
    manage_book('ISSUE', 205, 102, DATE '2026-12-27');
    DBMS_OUTPUT.PUT_LINE('Member 205 now holds ' || count_issued(205));
END;
/

-- Test 2: limit reached (member 201 has 3 books)
BEGIN
    manage_book('ISSUE', 201, 102, DATE '2026-12-27');
EXCEPTION WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE(SQLERRM);
END;
/

-- Test 3: no copies of book 107
BEGIN
    manage_book('ISSUE', 204, 107, DATE '2026-12-27');
EXCEPTION WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE(SQLERRM);
END;
/

-- Test 4: successful return (member 201, book 101)
BEGIN
    manage_book('RETURN', 201, 101, DATE '2026-12-27');
    DBMS_OUTPUT.PUT_LINE('Member 201 now holds ' || count_issued(201));
END;
/

-- Test 5: returning a book the member does not have
BEGIN
    manage_book('RETURN', 201, 108, DATE '2026-12-27');
EXCEPTION WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE(SQLERRM);
END;
/

-- Test 6: unknown member
BEGIN
    manage_book('ISSUE', 999, 101, DATE '2026-12-27');
EXCEPTION WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE(SQLERRM);
END;
/

-- Undo the test changes so the demo can be repeated
ROLLBACK;