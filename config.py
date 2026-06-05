import os

# ============================================================
# Veritabanı Bağlantı Ayarları
# DB_TYPE değişkenini değiştirerek veritabanı seçimi yapılır:
#   "postgresql" → Fedora / Linux geliştirme ortamı
#   "mssql"      → Okul bilgisayarı (SQL Server)
# ============================================================

DB_TYPE = os.environ.get("DB_TYPE", "postgresql")  # "postgresql" veya "mssql"

# PostgreSQL ayarları (Fedora'da geliştirme)
POSTGRESQL = {
    "host":     os.environ.get("PG_HOST",     "localhost"),
    "port":     os.environ.get("PG_PORT",     "5432"),
    "database": os.environ.get("PG_DATABASE", "hukuk_burosu"),
    "user":     os.environ.get("PG_USER",     "postgres"),
    "password": os.environ.get("PG_PASSWORD", "postgres"),
}

# MSSQL ayarları (Okul bilgisayarı)
MSSQL = {
    "server":   os.environ.get("MSSQL_SERVER",   "localhost"),
    "database": os.environ.get("MSSQL_DATABASE", "HukukBurosu"),
    "driver":   os.environ.get("MSSQL_DRIVER",   "ODBC Driver 17 for SQL Server"),
    # Windows Authentication kullanılır (okul bilgisayarında şifre gerekmez)
    "trusted":  os.environ.get("MSSQL_TRUSTED",  "yes"),
}

SECRET_KEY = os.environ.get("SECRET_KEY", "hukuk-burosu-gizli-anahtar-2024")
