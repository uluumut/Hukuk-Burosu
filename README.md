# ⚖️ Hukuk Bürosu Yönetim Sistemi

> Kocaeli Üniversitesi — Bilişim Sistemleri Mühendisliği  
> Veritabanı Yönetim Sistemleri | 2025–2026 Bahar Dönemi Projesi

---

## 📋 Problem Tanımı

Hukuk bürolarında müvekkil, dava, duruşma, belge ve fatura bilgilerinin kağıt ortamında ya da dağınık elektronik tablolarda tutulması; veri kaybına, takip güçlüğüne ve iş süreçlerinin yavaşlamasına yol açmaktadır.

Bu proje; avukat, müvekkil, dava, duruşma, belge, fatura ve adliye bilgilerini merkezi bir veritabanında yöneten, web tabanlı bir **Hukuk Bürosu Yönetim Sistemi** geliştirmeyi amaçlamaktadır. Sistem sayesinde:

- Açık davalar ve yaklaşan duruşmalar anlık olarak takip edilebilir.
- Müvekkil bazında borç ve ödeme durumu görüntülenebilir.
- Avukat performansı (aktif dava sayısı, toplam fatura tutarı) izlenebilir.
- Dava kapandığında bekleyen duruşmalar otomatik olarak iptal edilir (Trigger).
- Yeni dava açma işlemi iş kuralları kontrolüyle gerçekleştirilir (Stored Procedure).

---

## 🗃️ Veritabanı Diyagramı (ER)

```
ADLIYE ──────┬──── DAVA ────┬──── DURUSMA
             │              ├──── BELGE
AVUKAT ──────┤              └──── FATURA
             │
MUVEKKIL ─────┘
```

### Tablolar ve İlişkiler

| Tablo | Açıklama | İlişkiler |
|---|---|---|
| `ADLIYE` | Adliye bilgileri | DAVA, DURUSMA ile 1-N |
| `AVUKAT` | Avukat bilgileri | DAVA, BELGE ile 1-N |
| `MUVEKKIL` | Müvekkil bilgileri | DAVA, FATURA ile 1-N |
| `DAVA` | Dava kayıtları (merkez) | DURUSMA, BELGE, FATURA ile 1-N |
| `DURUSMA` | Duruşma takibi | DAVA, ADLIYE ile N-1 |
| `BELGE` | Dava belgeleri | DAVA, AVUKAT ile N-1 |
| `FATURA` | Fatura ve ödeme takibi | DAVA, MUVEKKIL ile N-1 |

### Kısıtlayıcılar (Constraints)

- **Primary Key:** Tüm tablolarda `IDENTITY` ile otomatik artan PK
- **Foreign Key:** Tüm ilişkiler FK ile tanımlanmış
- **Unique:** `tc_kimlik`, `baro_sicil_no`, `email`, `dava_no`
- **Check:** `tc_kimlik` (11 haneli sayı), `dava_turu`, `durum`, `odeme_durumu`, `tutar > 0`, tarih tutarlılıkları
- **Default:** `kayit_tarihi`, `acilis_tarihi`, `aktif`, `durum`, `muvekkil_tipi`

---

## 🗄️ Veritabanı Nesneleri

### Index (8 adet)
| Index | Tablo | Amaç |
|---|---|---|
| `IDX_dava_no` | DAVA | Dava numarasına göre hızlı arama |
| `IDX_dava_durum` | DAVA | Duruma göre filtreleme |
| `IDX_dava_musteri` | DAVA | Müvekkilye göre dava listeleme |
| `IDX_dava_avukat` | DAVA | Avukata göre dava listeleme |
| `IDX_durusma_tarih` | DURUSMA | Tarihe göre sıralama |
| `IDX_fatura_odeme` | FATURA | Ödeme durumuna göre filtreleme |
| `IDX_fatura_musteri` | FATURA | Müvekkilye göre fatura listeleme |
| `IDX_avukat_aktif` | AVUKAT | Aktif avukat sorguları |

### View (4 adet)
| View | Açıklama |
|---|---|
| `VW_AktifDavalar` | Devam eden davaların müvekkil, avukat ve adliye bilgileriyle birleşik görünümü |
| `VW_YaklasanDurusmalar` | Bugün ve sonrasındaki duruşmalar |
| `VW_AvukatPerformans` | Avukat bazında dava sayısı ve fatura toplamı |
| `VW_OdenmemisFaturalar` | Ödenmemiş faturalar ve gecikme gün sayısı |

### Trigger (3 adet)
| Trigger | Tablo | Açıklama |
|---|---|---|
| `TRG_DavaKapaninca` | DAVA | Dava tamamlandığında/iptal edildiğinde bekleyen duruşmaları otomatik iptal eder |
| `TRG_DavaSilmeKontrol` | DAVA | Bekleyen duruşması olan dava silinmeye çalışılırsa engeller |
| `TRG_FaturaEkleme` | FATURA | Son ödeme tarihi fatura tarihinden önce olan fatura girişini engeller |

### Stored Procedure (4 adet)
| Procedure | Açıklama |
|---|---|
| `SP_YeniDavaAc` | Avukat aktiflik ve dava no benzersizlik kontrolü yaparak yeni dava açar |
| `SP_AvukatDavalari` | Belirtilen avukate ait tüm davaları listeler |
| `SP_MusteriBorcOzeti` | Müvekkilnin toplam, ödenen ve kalan borç özetini döndürür |
| `SP_TarihAraligiDurusmalar` | Belirtilen tarih aralığındaki duruşmaları listeler |

---

## 🛠️ Geliştirme Ortamı

| Bileşen | Versiyon |
|---|---|
| İşletim Sistemi | Fedora Linux (KDE) / Windows 10 |
| Python | 3.11+ |
| Flask | 3.0.3 |
| Veritabanı (Geliştirme) | PostgreSQL 16 |
| Veritabanı (Sunum) | Microsoft SQL Server (T-SQL) |
| Frontend | Bootstrap 5.3 + Bootstrap Icons |
| IDE | VS Code |

---

## 🏗️ Yazılım Mimarisi

```
hukuk_burosu/
├── app.py              # Flask uygulama — tüm route tanımları
├── db.py               # Veritabanı bağlantı katmanı (PostgreSQL / MSSQL)
├── config.py           # Ortam ayarları (DB_TYPE, bağlantı parametreleri)
├── requirements.txt    # Python bağımlılıkları
├── db/
│   └── hukuk_burosu.sql   # Veritabanı betikleri (DDL + DML)
├── templates/
│   ├── base.html          # Ana şablon (navbar, flash mesajları)
│   ├── index.html         # Dashboard
│   ├── davalar.html       # Dava listesi + filtre
│   ├── dava_detay.html    # Dava detay (duruşma, belge, fatura)
│   ├── dava_ekle.html     # Yeni dava formu
│   ├── muvekkiller.html    # Müvekkil listesi
│   ├── muvekkil_detay.html # Müvekkil profili + borç özeti
│   ├── muvekkil_ekle.html  # Yeni müvekkil formu
│   ├── avukatlar.html     # Avukat performans tablosu
│   ├── avukat_ekle.html   # Yeni avukat formu
│   ├── durusmalar.html    # Yaklaşan duruşmalar
│   ├── durusma_ekle.html  # Yeni duruşma formu
│   ├── faturalar.html     # Ödenmemiş faturalar
│   ├── fatura_ekle.html   # Yeni fatura formu
│   └── adliyeler.html     # Adliye listesi
└── static/
    └── css/style.css      # Özel stiller
```

**Mimari Katmanlar:**

```
[ Tarayıcı / Bootstrap 5 ]
        ↕ HTTP
[ Flask Route Katmanı — app.py ]
        ↕ Fonksiyon çağrısı
[ Veritabanı Katmanı — db.py ]
        ↕ SQL / pyodbc / psycopg2
[ Veritabanı — MSSQL / PostgreSQL ]
```

---

## 🔄 Akış Şeması

```
Kullanıcı → Tarayıcı
    │
    ├─ Dashboard     → İstatistikler + Yaklaşan Duruşmalar
    │
    ├─ Davalar       → Listele / Filtrele
    │   ├─ Yeni Dava → SP_YeniDavaAc (kontrol + kayıt)
    │   └─ Detay     → Duruşma / Belge / Fatura
    │       └─ Kapat → TRG_DavaKapaninca (duruşmalar iptal)
    │
    ├─ Müvekkiller    → Listele / Ara / Ekle
    │   └─ Detay     → SP_MusteriBorcOzeti
    │
    ├─ Avukatlar     → VW_AvukatPerformans
    │
    ├─ Duruşmalar    → VW_YaklasanDurusmalar / Ekle
    │
    ├─ Faturalar     → VW_OdenmemisFaturalar / Ekle / Ödendi işaretle
    │
    └─ Adliyeler     → Listele
```

---

## 🚀 Kurulum ve Çalıştırma

### Fedora / Linux (PostgreSQL)

```bash
# 1. Repoyu klonla
git clone https://github.com/uluumut/hukuk-burosu.git
cd hukuk-burosu

# 2. Sanal ortam oluştur
python -m venv venv
source venv/bin/activate

# 3. Bağımlılıkları kur
pip install -r requirements.txt

# 4. PostgreSQL veritabanını oluştur
createdb hukuk_burosu
psql hukuk_burosu < db/hukuk_burosu.sql

# 5. Uygulamayı başlat
python app.py
# → http://localhost:5000
```

### Windows (MSSQL)

```
1. SQL Server Management Studio (SSMS) aç
2. db/hukuk_burosu.sql dosyasını aç ve çalıştır
3. config.py içinde DB_TYPE = "mssql" olduğunu kontrol et
4. Komut satırından:
   pip install -r requirements.txt
   python app.py
5. Tarayıcıda http://localhost:5000 aç
```

---

## 🖥️ Arayüz Görselleri

> *(Ekran görüntüleri sunum öncesi buraya eklenecektir.)*

| Sayfa | Açıklama |
|---|---|
| Dashboard | İstatistik kartları + yaklaşan duruşmalar tablosu |
| Davalar | Filtrelenebilir dava listesi, durum badge'leri |
| Dava Detay | Duruşma, belge ve fatura sekmeleri |
| Müvekkil Detay | Borç özeti + dava geçmişi |
| Avukatlar | Performans tablosu (dava sayısı, fatura toplamı) |
| Faturalar | Gecikme günü vurgulu ödenmemiş fatura listesi |

---

## 🔍 Yapılan Araştırmalar

- **Flask Dokümantasyonu** — Route tanımları, Jinja2 şablon motoru, flash mesajları
- **pyodbc Dokümantasyonu** — MSSQL bağlantısı, parametreli sorgular
- **psycopg2 Dokümantasyonu** — PostgreSQL bağlantısı, `RealDictCursor` kullanımı
- **T-SQL Referansı** — `IDENTITY`, `RAISERROR`, `INSTEAD OF` trigger, `ISNULL`, `GETDATE()`
- **Bootstrap 5 Dokümantasyonu** — Grid sistemi, kart bileşenleri, badge, form elemanları
- **5. Normal Form (5NF)** — Tablo tasarımında veri tekrarını önleme, bağımlılık analizi

---

## 📚 Referanslar

1. Flask Web Framework — https://flask.palletsprojects.com
2. psycopg2 Dokümantasyonu — https://www.psycopg.org/docs/
3. pyodbc Wiki — https://github.com/mkleehammer/pyodbc/wiki
4. Microsoft T-SQL Referansı — https://learn.microsoft.com/tr-tr/sql/t-sql/
5. Bootstrap 5 — https://getbootstrap.com/docs/5.3/
6. PostgreSQL Dokümantasyonu — https://www.postgresql.org/docs/
7. Veritabanı Normalizasyonu (1NF–5NF) — https://learn.microsoft.com/tr-tr/office/troubleshoot/access/database-normalization-description
