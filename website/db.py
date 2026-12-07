"""الاتصال بـ SQL Server. كل الصفحات بتستخدم الدوال اللي هنا بدل ما تتصل بنفسها."""
import pyodbc

# نفس إعدادات data_loading.py (واللي اشتغلت عندك)
CONN_STR = (
    "DRIVER={ODBC Driver 17 for SQL Server};"
    "SERVER=localhost;"
    "DATABASE=uni;"
    "Trusted_Connection=yes;"
)


def get_connection():
    return pyodbc.connect(CONN_STR)


def query(sql, params=()):
    """بينفذ SELECT ويرجّع قايمة صفوف، كل صف dict: {'first_name': 'Mona', ...}"""
    conn = get_connection()
    try:
        cur = conn.cursor()
        cur.execute(sql, params)
        columns = [c[0] for c in cur.description]
        return [dict(zip(columns, row)) for row in cur.fetchall()]
    finally:
        conn.close()


def scalar(sql, params=()):
    """بينفذ استعلام بيرجّع قيمة واحدة (زي COUNT)"""
    conn = get_connection()
    try:
        cur = conn.cursor()
        cur.execute(sql, params)
        return cur.fetchone()[0]
    finally:
        conn.close()
