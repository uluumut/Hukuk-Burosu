import psycopg2
import psycopg2.extras
from config import DB_TYPE, POSTGRESQL, MSSQL

# pyodbc sadece MSSQL kullanılırken import edilir
# Fedora/Linux'ta unixODBC kurulu olmadan pyodbc çalışmaz
if DB_TYPE == "mssql":
    import pyodbc


def get_connection():
    """Seçilen veritabanı tipine göre bağlantı döndürür."""
    if DB_TYPE == "postgresql":
        conn = psycopg2.connect(
            host=POSTGRESQL["host"],
            port=POSTGRESQL["port"],
            database=POSTGRESQL["database"],
            user=POSTGRESQL["user"],
            password=POSTGRESQL["password"],
        )
        return conn
    elif DB_TYPE == "mssql":
        conn_str = (
            f"DRIVER={{{MSSQL['driver']}}};"
            f"SERVER={MSSQL['server']};"
            f"DATABASE={MSSQL['database']};"
            f"Trusted_Connection={MSSQL['trusted']};"
        )
        conn = pyodbc.connect(conn_str)
        return conn
    else:
        raise ValueError(f"Geçersiz DB_TYPE: {DB_TYPE}")


def query(sql, params=None, fetchone=False):
    """SELECT sorgusu çalıştırır, sonuçları dict listesi olarak döndürür."""
    conn = get_connection()
    try:
        if DB_TYPE == "postgresql":
            cur = conn.cursor(cursor_factory=psycopg2.extras.RealDictCursor)
        else:
            cur = conn.cursor()
        cur.execute(sql, params or [])
        if fetchone:
            row = cur.fetchone()
            if row is None:
                return None
            if DB_TYPE == "mssql":
                cols = [c[0] for c in cur.description]
                return dict(zip(cols, row))
            return dict(row)
        rows = cur.fetchall()
        if DB_TYPE == "mssql":
            cols = [c[0] for c in cur.description]
            return [dict(zip(cols, r)) for r in rows]
        return [dict(r) for r in rows]
    finally:
        conn.close()


def execute(sql, params=None):
    """INSERT / UPDATE / DELETE çalıştırır."""
    conn = get_connection()
    try:
        cur = conn.cursor()
        cur.execute(sql, params or [])
        conn.commit()
    finally:
        conn.close()


def call_procedure(proc_name, params=None):
    """Stored Procedure çağırır."""
    conn = get_connection()
    try:
        cur = conn.cursor()
        if DB_TYPE == "mssql":
            placeholders = ", ".join(["?" for _ in (params or [])])
            cur.execute(f"EXEC {proc_name} {placeholders}", params or [])
        else:
            # PostgreSQL'de CALL veya SELECT
            placeholders = ", ".join(["%s" for _ in (params or [])])
            cur.execute(f"CALL {proc_name}({placeholders})", params or [])
        conn.commit()
    finally:
        conn.close()
