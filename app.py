# Library Management System - web frontend (Streamlit + Oracle)
import datetime
import oracledb
import pandas as pd
import streamlit as st

SAMPLE_DATE = datetime.date(2026, 12, 27)

st.set_page_config(page_title="GIT Library", page_icon="📚", layout="wide")

# ---------- Styling ----------
st.markdown("""
<style>
.banner {background: linear-gradient(90deg, #1e3a8a, #2563eb); color: white;
         padding: 22px 28px; border-radius: 14px; margin-bottom: 20px;}
.banner h1 {color: white; margin: 0; padding: 0; font-size: 1.9rem;}
.banner p {margin: 4px 0 0 0; opacity: 0.85;}
</style>
<div class="banner">
  <h1>📚 College Library Management System</h1>
  <p>Books, members, issues and returns</p>
</div>
""", unsafe_allow_html=True)

# ---------- Sidebar ----------
with st.sidebar:
    st.header("Menu")
    page = st.radio("Go to", ["📊 Dashboard", "📖 Books", "👥 Members",
                              "🔄 Issue / Return", "⏰ Overdue"],
                    label_visibility="collapsed")
    with st.expander("🔌 Database connection", expanded=True):
        user = st.text_input("Username")
        password = st.text_input("Password", type="password")
        dsn = st.text_input("Connect string",
                            "tcps://db.freesql.com:2484/26ai_un3c1")

if not (user and password and dsn):
    st.info("Enter your database username and password in the sidebar.")
    st.stop()

try:
    conn = oracledb.connect(user=user, password=password, dsn=dsn)
except oracledb.Error as e:
    st.error(f"Could not connect: {e}")
    st.stop()


# ---------- Helper functions ----------
def query(sql, **params):
    """Run a SELECT and return the result as a table."""
    with conn.cursor() as cur:
        cur.execute(sql, params)
        columns = [c[0] for c in cur.description]
        return pd.DataFrame(cur.fetchall(), columns=columns)


def show(df, empty_message="No records found."):
    if df.empty:
        st.info(empty_message)
        return
    dates = {c: st.column_config.DateColumn(c, format="DD MMM YYYY")
             for c in df.columns if "Date" in c}
    st.dataframe(df, hide_index=True, width="stretch", column_config=dates)


def overdue(as_on):
    return query("""SELECT m.MemberName AS "Member", b.BookTitle AS "Book",
                           i.DueDate AS "Due Date",
                           TRUNC(:as_on) - i.DueDate AS "Days Overdue"
                    FROM Issue i
                    JOIN Member m ON m.MemberID = i.MemberID
                    JOIN Book b ON b.BookID = i.BookID
                    WHERE i.ReturnDate IS NULL AND i.DueDate < :as_on
                    ORDER BY 4 DESC""", as_on=as_on)


def book_totals():
    return query("""SELECT COUNT(*) AS titles,
                           NVL(SUM(TotalCopies), 0) AS copies,
                           NVL(SUM(AvailableCopies), 0) AS available
                    FROM Book""").iloc[0]


# ---------- Pages ----------
if page == "📊 Dashboard":
    totals = book_totals()
    members = query("SELECT COUNT(*) AS n FROM Member").N[0]
    late = overdue(SAMPLE_DATE)

    cards = [("Book titles", totals.TITLES), ("Total books", totals.COPIES),
             ("Available", totals.AVAILABLE),
             ("Issued", totals.COPIES - totals.AVAILABLE),
             ("Members", members), ("Overdue", len(late))]
    for column, (label, value) in zip(st.columns(6), cards):
        column.metric(label, int(value), border=True)

    left, right = st.columns(2)
    with left:
        st.subheader("Books by category")
        data = query("""SELECT Category AS "Category", SUM(TotalCopies) AS "Books"
                        FROM Book GROUP BY Category""")
        st.bar_chart(data, x="Category", y="Books", horizontal=True)
    with right:
        st.subheader("Overdue books")
        show(late, "No overdue books.")

    st.subheader("Recent issues")
    show(query("""SELECT m.MemberName AS "Member", b.BookTitle AS "Book",
                         i.IssueDate AS "Issue Date", i.DueDate AS "Due Date",
                         CASE WHEN i.ReturnDate IS NULL THEN 'Issued'
                              ELSE 'Returned' END AS "Status"
                  FROM Issue i
                  JOIN Member m ON m.MemberID = i.MemberID
                  JOIN Book b ON b.BookID = i.BookID
                  ORDER BY i.IssueDate DESC
                  FETCH FIRST 5 ROWS ONLY"""))



elif page == "📖 Books":

    # ---------- Book Summary ----------
    totals = book_totals()

    a, b, c = st.columns(3)

    a.metric("Book Titles", int(totals.TITLES), border=True)
    b.metric("Total Books", int(totals.COPIES), border=True)
    c.metric("Available Copies", int(totals.AVAILABLE), border=True)

    st.divider()

    # ---------- Search Books ----------
    st.subheader("🔍 Search Books")

    field = st.radio(
        "Search by",
        ["Title", "Author"],
        horizontal=True
    )

    search_text = st.text_input(
        "Enter book title or author name",
        placeholder="Leave empty to see all books"
    )

    column = "BookTitle" if field == "Title" else "AuthorName"

    book_results = query(f"""
        SELECT BookID AS "Book ID",
               BookTitle AS "Book Title",
               AuthorName AS "Author",
               Category AS "Category",
               TotalCopies AS "Total Copies",
               AvailableCopies AS "Available Copies"
        FROM Book
        WHERE UPPER({column}) LIKE UPPER(:word)
        ORDER BY BookID
    """, word=f"%{search_text}%")

    show(book_results, "No matching books found.")

    st.divider()

    # ---------- Borrowing Details ----------
    st.subheader("📚 Who borrowed this book?")

    all_books = query("""
        SELECT BookID, BookTitle
        FROM Book
        ORDER BY BookID
    """)

    book_names = dict(
        zip(all_books["BOOKID"], all_books["BOOKTITLE"])
    )

    if book_names:

        selected_book = st.selectbox(
            "Select a book",
            list(book_names.keys()),
            format_func=lambda i:
                f"{i} - {book_names[i]}"
        )

        # Get borrowing history for the selected book
        borrowing = query("""
            SELECT
                m.MemberID AS "Member ID",
                m.MemberName AS "Member Name",

                i.IssueDate AS "Issue Date",
                i.DueDate AS "Due Date",

                NVL(
                    TO_CHAR(i.ReturnDate, 'DD Mon YYYY'),
                    'Not Returned Yet'
                ) AS "Actual Return",

                CASE
                    WHEN i.ReturnDate IS NOT NULL
                        THEN 'Returned'

                    WHEN TRUNC(:as_on) > TRUNC(i.DueDate)
                        THEN 'Overdue'

                    ELSE 'Currently Issued'
                END AS "Status",

                CASE
                    WHEN i.ReturnDate IS NOT NULL
                        THEN 'Returned on ' ||
                             TO_CHAR(i.ReturnDate, 'DD Mon YYYY')

                    WHEN TRUNC(:as_on) > TRUNC(i.DueDate)
                        THEN 'Overdue by ' ||
                             (TRUNC(:as_on) - TRUNC(i.DueDate)) ||
                             ' days'

                    ELSE 'To be returned on ' ||
                         TO_CHAR(i.DueDate, 'DD Mon YYYY')
                END AS "Overdue / Return Reminder"

            FROM Issue i
            JOIN Member m
                ON m.MemberID = i.MemberID

            WHERE i.BookID = :book_id

            ORDER BY i.IssueDate DESC
        """,
        book_id=int(selected_book),
        as_on=SAMPLE_DATE)

        # ---------- Current Borrowers ----------
        st.subheader("👤 Current Borrower(s)")

        current = borrowing[
            borrowing["Status"].isin(
                ["Currently Issued", "Overdue"]
            )
        ]

        show(
            current,
            "This book is not currently issued to anyone."
        )

        # ---------- Complete History ----------
        st.subheader("📋 Complete Borrowing History")

        show(
            borrowing,
            "This book has never been issued."
        )

    else:
        st.info("No books available in the database.")


elif page == "👥 Members":
    everyone = query("""SELECT MemberID AS "ID", MemberName AS "Name",
                               MemberType AS "Type", Email AS "Email",
                               count_issued(MemberID) AS "Books Held"
                        FROM Member ORDER BY MemberID""")
    a, b, c = st.columns(3)
    a.metric("All members", len(everyone), border=True)
    b.metric("Students", int((everyone["Type"] == "Student").sum()), border=True)
    c.metric("Faculty", int((everyone["Type"] == "Faculty").sum()), border=True)
    show(everyone)

    st.subheader("Books held by a member")
    names = dict(zip(everyone["ID"], everyone["Name"]))
    if names:
        member_id = st.selectbox("Member", list(names),
                                 format_func=lambda i: f"{i} - {names[i]}")
        show(query("""SELECT b.BookTitle AS "Book", i.IssueDate AS "Issue Date",
                             i.DueDate AS "Due Date"
                      FROM Issue i JOIN Book b ON b.BookID = i.BookID
                      WHERE i.MemberID = :member AND i.ReturnDate IS NULL
                      ORDER BY i.IssueDate""", member=int(member_id)),
             "This member has no books.")

elif page == "🔄 Issue / Return":
    members = query("SELECT MemberID, MemberName FROM Member ORDER BY MemberID")
    books = query("SELECT BookID, BookTitle FROM Book ORDER BY BookID")
    names = dict(zip(members.MEMBERID, members.MEMBERNAME))
    titles = dict(zip(books.BOOKID, books.BOOKTITLE))

    action = st.radio("Action", ["Issue", "Return"], horizontal=True)
    member_id = st.selectbox("Member", list(names),
                             format_func=lambda i: f"{i} - {names[i]}")
    book_id = st.selectbox("Book", list(titles),
                           format_func=lambda i: f"{i} - {titles[i]}")
    on_date = st.date_input("Date", SAMPLE_DATE)
    due_date = on_date + datetime.timedelta(days=14)
    if action == "Issue":
        st.info(f"Due date (14 days): {due_date:%d %b %Y}")

    if st.button(f"{action} book", type="primary"):
        try:
            with conn.cursor() as cur:
                cur.callproc("manage_book", [action.upper(), int(member_id),
                                             int(book_id), on_date])
            conn.commit()
            if action == "Issue":
                st.success(f"Book issued. Return by {due_date:%d %b %Y}.")
            else:
                st.success("Book returned.")
        except oracledb.Error as e:
            conn.rollback()
            st.error(str(e).split("\n")[0])

else:
    as_on = st.date_input("Overdue as on", SAMPLE_DATE)
    late = overdue(as_on)
    st.metric("Overdue books", len(late), border=True)
    show(late, "No overdue books.")

conn.close()