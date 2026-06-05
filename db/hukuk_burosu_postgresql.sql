-- ============================================================
-- HUKUK BÜROSU YÖNETİM SİSTEMİ
-- PostgreSQL Uyumlu SQL Betiği
-- ============================================================

-- Varsa eski tabloları temizle
DROP TABLE IF EXISTS FATURA CASCADE;
DROP TABLE IF EXISTS BELGE CASCADE;
DROP TABLE IF EXISTS DURUSMA CASCADE;
DROP TABLE IF EXISTS DAVA CASCADE;
DROP TABLE IF EXISTS MUVEKKIL CASCADE;
DROP TABLE IF EXISTS AVUKAT CASCADE;
DROP TABLE IF EXISTS ADLIYE CASCADE;

-- ============================================================
-- 1. TABLOLAR
-- ============================================================

CREATE TABLE ADLIYE (
    adliye_id  SERIAL PRIMARY KEY,
    ad         VARCHAR(150) NOT NULL,
    il         VARCHAR(80)  NOT NULL,
    ilce       VARCHAR(80)  NOT NULL,
    adres      TEXT         NOT NULL,
    telefon    VARCHAR(20),
    tur        VARCHAR(60)  NOT NULL CHECK (tur IN (
        'Asliye Hukuk','Asliye Ceza','Ağır Ceza',
        'İdare','Aile','İş','İcra','Sulh Hukuk','Sulh Ceza'
    ))
);

CREATE TABLE AVUKAT (
    avukat_id          SERIAL PRIMARY KEY,
    tc_kimlik          CHAR(11)     NOT NULL UNIQUE CHECK (tc_kimlik ~ '^\d{11}$'),
    ad                 VARCHAR(80)  NOT NULL,
    soyad              VARCHAR(80)  NOT NULL,
    baro_sicil_no      VARCHAR(30)  NOT NULL UNIQUE,
    telefon            VARCHAR(20),
    email              VARCHAR(150) NOT NULL UNIQUE,
    ise_baslama_tarihi DATE         NOT NULL DEFAULT CURRENT_DATE,
    uzmanlik_alani     VARCHAR(100) NOT NULL,
    aktif              BOOLEAN      NOT NULL DEFAULT TRUE
);

CREATE TABLE MUVEKKIL (
    muvekkil_id   SERIAL PRIMARY KEY,
    tc_kimlik    CHAR(11)     NOT NULL UNIQUE CHECK (tc_kimlik ~ '^\d{11}$'),
    ad           VARCHAR(80)  NOT NULL,
    soyad        VARCHAR(80)  NOT NULL,
    telefon      VARCHAR(20),
    email        VARCHAR(150),
    adres        TEXT,
    kayit_tarihi DATE         NOT NULL DEFAULT CURRENT_DATE,
    muvekkil_tipi VARCHAR(20)  NOT NULL DEFAULT 'Bireysel'
        CHECK (muvekkil_tipi IN ('Bireysel','Kurumsal'))
);

CREATE TABLE DAVA (
    dava_id           SERIAL PRIMARY KEY,
    dava_no           VARCHAR(50)  NOT NULL UNIQUE,
    muvekkil_id        INT          NOT NULL REFERENCES MUVEKKIL(muvekkil_id),
    sorumlu_avukat_id INT          NOT NULL REFERENCES AVUKAT(avukat_id),
    adliye_id         INT          NOT NULL REFERENCES ADLIYE(adliye_id),
    dava_turu         VARCHAR(80)  NOT NULL CHECK (dava_turu IN (
        'Ceza','Hukuk','İdare','Aile','İş','İcra','Ticaret'
    )),
    mahkeme_dairesi   VARCHAR(100) NOT NULL,
    acilis_tarihi     DATE         NOT NULL DEFAULT CURRENT_DATE,
    kapanus_tarihi    DATE,
    durum             VARCHAR(30)  NOT NULL DEFAULT 'Devam Ediyor'
        CHECK (durum IN ('Devam Ediyor','Tamamlandı','Askıya Alındı','İptal')),
    aciklama          TEXT,
    CHECK (kapanus_tarihi IS NULL OR kapanus_tarihi >= acilis_tarihi)
);

CREATE TABLE DURUSMA (
    durusma_id     SERIAL PRIMARY KEY,
    dava_id        INT         NOT NULL REFERENCES DAVA(dava_id),
    adliye_id      INT         NOT NULL REFERENCES ADLIYE(adliye_id),
    durusma_tarihi DATE        NOT NULL,
    durusma_saati  TIME        NOT NULL,
    salon_no       VARCHAR(20) NOT NULL,
    sonuc          VARCHAR(50) NOT NULL DEFAULT 'Bekleniyor'
        CHECK (sonuc IN ('Bekleniyor','Tamamlandı','Ertelendi','İptal')),
    notlar         TEXT
);

CREATE TABLE BELGE (
    belge_id           SERIAL PRIMARY KEY,
    dava_id            INT          NOT NULL REFERENCES DAVA(dava_id),
    yukleyen_avukat_id INT          NOT NULL REFERENCES AVUKAT(avukat_id),
    belge_adi          VARCHAR(200) NOT NULL,
    belge_turu         VARCHAR(60)  NOT NULL CHECK (belge_turu IN (
        'Dilekçe','Sözleşme','Karar','Tutanak','Delil','Vekaletname','Rapor','Diğer'
    )),
    yuklenme_tarihi    DATE         NOT NULL DEFAULT CURRENT_DATE,
    dosya_yolu         VARCHAR(500) NOT NULL
);

CREATE TABLE FATURA (
    fatura_id        SERIAL PRIMARY KEY,
    dava_id          INT           NOT NULL REFERENCES DAVA(dava_id),
    muvekkil_id       INT           NOT NULL REFERENCES MUVEKKIL(muvekkil_id),
    tutar            DECIMAL(12,2) NOT NULL CHECK (tutar > 0),
    fatura_tarihi    DATE          NOT NULL DEFAULT CURRENT_DATE,
    son_odeme_tarihi DATE          NOT NULL,
    odeme_durumu     VARCHAR(20)   NOT NULL DEFAULT 'Ödenmedi'
        CHECK (odeme_durumu IN ('Ödendi','Ödenmedi','Kısmi Ödeme')),
    aciklama         VARCHAR(300),
    CHECK (son_odeme_tarihi >= fatura_tarihi)
);

-- ============================================================
-- 2. INDEX
-- ============================================================

CREATE INDEX IDX_dava_no       ON DAVA(dava_no);
CREATE INDEX IDX_dava_durum    ON DAVA(durum);
CREATE INDEX IDX_dava_muvekkil  ON DAVA(muvekkil_id);
CREATE INDEX IDX_dava_avukat   ON DAVA(sorumlu_avukat_id);
CREATE INDEX IDX_durusma_tarih ON DURUSMA(durusma_tarihi);
CREATE INDEX IDX_fatura_odeme  ON FATURA(odeme_durumu);
CREATE INDEX IDX_fatura_muvekkil ON FATURA(muvekkil_id);
CREATE INDEX IDX_avukat_aktif  ON AVUKAT(aktif);

-- ============================================================
-- 3. VIEW
-- ============================================================

CREATE VIEW VW_AktifDavalar AS
    SELECT
        d.dava_id,
        d.dava_no,
        d.dava_turu,
        d.mahkeme_dairesi,
        d.acilis_tarihi,
        d.durum,
        m.ad || ' ' || m.soyad   AS muvekkil_adi,
        m.telefon                 AS muvekkil_telefon,
        a.ad || ' ' || a.soyad   AS avukat_adi,
        a.uzmanlik_alani,
        ad.ad                     AS adliye_adi,
        ad.il                     AS adliye_il
    FROM DAVA d
    JOIN MUVEKKIL m  ON d.muvekkil_id        = m.muvekkil_id
    JOIN AVUKAT  a  ON d.sorumlu_avukat_id = a.avukat_id
    JOIN ADLIYE  ad ON d.adliye_id         = ad.adliye_id
    WHERE d.durum = 'Devam Ediyor';

CREATE VIEW VW_YaklasanDurusmalar AS
    SELECT
        du.durusma_id,
        du.durusma_tarihi,
        du.durusma_saati,
        du.salon_no,
        du.sonuc,
        d.dava_id,
        d.dava_no,
        d.dava_turu,
        m.ad || ' ' || m.soyad  AS muvekkil_adi,
        a.ad || ' ' || a.soyad  AS avukat_adi,
        ad.ad                    AS adliye_adi,
        ad.il                    AS adliye_il
    FROM DURUSMA du
    JOIN DAVA    d  ON du.dava_id  = d.dava_id
    JOIN MUVEKKIL m  ON d.muvekkil_id = m.muvekkil_id
    JOIN AVUKAT  a  ON d.sorumlu_avukat_id = a.avukat_id
    JOIN ADLIYE  ad ON du.adliye_id = ad.adliye_id
    WHERE du.durusma_tarihi >= CURRENT_DATE;

CREATE VIEW VW_AvukatPerformans AS
    SELECT
        a.avukat_id,
        a.ad || ' ' || a.soyad   AS avukat_adi,
        a.uzmanlik_alani,
        COUNT(DISTINCT d.dava_id) AS toplam_dava,
        SUM(CASE WHEN d.durum = 'Devam Ediyor' THEN 1 ELSE 0 END) AS aktif_dava,
        SUM(CASE WHEN d.durum = 'Tamamlandı'   THEN 1 ELSE 0 END) AS tamamlanan_dava,
        COALESCE(SUM(f.tutar), 0) AS toplam_fatura_tutari
    FROM AVUKAT a
    LEFT JOIN DAVA    d ON a.avukat_id = d.sorumlu_avukat_id
    LEFT JOIN FATURA  f ON d.dava_id   = f.dava_id
    WHERE a.aktif = TRUE
    GROUP BY a.avukat_id, a.ad, a.soyad, a.uzmanlik_alani;

CREATE VIEW VW_OdenmemisFaturalar AS
    SELECT
        f.fatura_id,
        f.tutar,
        f.fatura_tarihi,
        f.son_odeme_tarihi,
        CURRENT_DATE - f.son_odeme_tarihi AS gecikme_gunu,
        f.odeme_durumu,
        d.dava_no,
        m.ad || ' ' || m.soyad  AS muvekkil_adi,
        m.telefon                AS muvekkil_telefon
    FROM FATURA f
    JOIN DAVA    d ON f.dava_id    = d.dava_id
    JOIN MUVEKKIL m ON f.muvekkil_id = m.muvekkil_id
    WHERE f.odeme_durumu != 'Ödendi';

-- ============================================================
-- 4. TRIGGER
-- ============================================================

-- Trigger 1: Dava kapanınca bekleyen duruşmaları iptal et
CREATE OR REPLACE FUNCTION fn_dava_kapaninca()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.durum IN ('Tamamlandı', 'İptal') AND OLD.durum = 'Devam Ediyor' THEN
        UPDATE DURUSMA
        SET sonuc = 'İptal'
        WHERE dava_id = NEW.dava_id AND sonuc = 'Bekleniyor';
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER TRG_DavaKapaninca
AFTER UPDATE ON DAVA
FOR EACH ROW EXECUTE FUNCTION fn_dava_kapaninca();

-- Trigger 2: Bekleyen duruşması olan davayı silmeyi engelle
CREATE OR REPLACE FUNCTION fn_dava_silme_kontrol()
RETURNS TRIGGER AS $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM DURUSMA
        WHERE dava_id = OLD.dava_id AND sonuc = 'Bekleniyor'
    ) THEN
        RAISE EXCEPTION 'Bekleyen duruşması olan dava silinemez.';
    END IF;
    RETURN OLD;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER TRG_DavaSilmeKontrol
BEFORE DELETE ON DAVA
FOR EACH ROW EXECUTE FUNCTION fn_dava_silme_kontrol();

-- Trigger 3: Yanlış tarihli fatura girişini engelle
CREATE OR REPLACE FUNCTION fn_fatura_ekleme()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.son_odeme_tarihi < NEW.fatura_tarihi THEN
        RAISE EXCEPTION 'Son ödeme tarihi fatura tarihinden önce olamaz.';
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER TRG_FaturaEkleme
BEFORE INSERT ON FATURA
FOR EACH ROW EXECUTE FUNCTION fn_fatura_ekleme();

-- ============================================================
-- 5. STORED PROCEDURE (PostgreSQL'de FUNCTION olarak)
-- ============================================================

CREATE OR REPLACE FUNCTION SP_YeniDavaAc(
    p_dava_no         VARCHAR,
    p_muvekkil_id      INT,
    p_avukat_id       INT,
    p_adliye_id       INT,
    p_dava_turu       VARCHAR,
    p_mahkeme_dairesi VARCHAR,
    p_aciklama        TEXT DEFAULT NULL
) RETURNS VOID AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM AVUKAT WHERE avukat_id = p_avukat_id AND aktif = TRUE) THEN
        RAISE EXCEPTION 'Belirtilen avukat aktif değil.';
    END IF;
    IF EXISTS (SELECT 1 FROM DAVA WHERE dava_no = p_dava_no) THEN
        RAISE EXCEPTION 'Bu dava numarası zaten kayıtlı.';
    END IF;
    INSERT INTO DAVA (dava_no, muvekkil_id, sorumlu_avukat_id, adliye_id,
                      dava_turu, mahkeme_dairesi, acilis_tarihi, durum, aciklama)
    VALUES (p_dava_no, p_muvekkil_id, p_avukat_id, p_adliye_id,
            p_dava_turu, p_mahkeme_dairesi, CURRENT_DATE, 'Devam Ediyor', p_aciklama);
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION SP_AvukatDavalari(p_avukat_id INT)
RETURNS TABLE (
    dava_no          VARCHAR,
    dava_turu        VARCHAR,
    mahkeme_dairesi  VARCHAR,
    acilis_tarihi    DATE,
    durum            VARCHAR,
    muvekkil_adi      TEXT,
    adliye_adi       VARCHAR
) AS $$
BEGIN
    RETURN QUERY
    SELECT d.dava_no, d.dava_turu, d.mahkeme_dairesi, d.acilis_tarihi, d.durum,
           m.ad || ' ' || m.soyad, ad.ad
    FROM DAVA d
    JOIN MUVEKKIL m  ON d.muvekkil_id = m.muvekkil_id
    JOIN ADLIYE  ad ON d.adliye_id  = ad.adliye_id
    WHERE d.sorumlu_avukat_id = p_avukat_id
    ORDER BY d.acilis_tarihi DESC;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION SP_MusteriBorcOzeti(p_muvekkil_id INT)
RETURNS TABLE (
    muvekkil_adi  TEXT,
    toplam       NUMERIC,
    odenen       NUMERIC,
    kalan        NUMERIC
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        m.ad || ' ' || m.soyad,
        COALESCE(SUM(f.tutar), 0),
        COALESCE(SUM(CASE WHEN f.odeme_durumu = 'Ödendi' THEN f.tutar ELSE 0 END), 0),
        COALESCE(SUM(CASE WHEN f.odeme_durumu != 'Ödendi' THEN f.tutar ELSE 0 END), 0)
    FROM MUVEKKIL m
    LEFT JOIN FATURA f ON m.muvekkil_id = f.muvekkil_id
    WHERE m.muvekkil_id = p_muvekkil_id
    GROUP BY m.ad, m.soyad;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION SP_TarihAraligiDurusmalar(p_baslangic DATE, p_bitis DATE)
RETURNS TABLE (
    durusma_id     INT,
    durusma_tarihi DATE,
    durusma_saati  TIME,
    salon_no       VARCHAR,
    sonuc          VARCHAR,
    dava_no        VARCHAR,
    muvekkil_adi    TEXT,
    avukat_adi     TEXT,
    adliye_adi     VARCHAR
) AS $$
BEGIN
    RETURN QUERY
    SELECT du.durusma_id, du.durusma_tarihi, du.durusma_saati, du.salon_no, du.sonuc,
           d.dava_no,
           m.ad || ' ' || m.soyad,
           a.ad || ' ' || a.soyad,
           ad.ad
    FROM DURUSMA du
    JOIN DAVA    d  ON du.dava_id  = d.dava_id
    JOIN MUVEKKIL m  ON d.muvekkil_id = m.muvekkil_id
    JOIN AVUKAT  a  ON d.sorumlu_avukat_id = a.avukat_id
    JOIN ADLIYE  ad ON du.adliye_id = ad.adliye_id
    WHERE du.durusma_tarihi BETWEEN p_baslangic AND p_bitis
    ORDER BY du.durusma_tarihi, du.durusma_saati;
END;
$$ LANGUAGE plpgsql;

-- ============================================================
-- 6. DUMMY DATA
-- ============================================================

INSERT INTO ADLIYE (ad, il, ilce, adres, telefon, tur) VALUES
('Kocaeli Adliyesi',          'Kocaeli',   'İzmit',      'Ömerağa Mah. Adalet Cad. No:1',     '0262 331 10 00', 'Ağır Ceza'),
('İstanbul Anadolu Adliyesi', 'İstanbul',  'Kadıköy',    'Kadıköy Adalet Sarayı',              '0216 418 33 00', 'Asliye Hukuk'),
('İstanbul Çağlayan Adliyesi','İstanbul',  'Şişli',      'Halaskargazi Cad. Şişli',            '0212 251 00 00', 'Ağır Ceza'),
('Ankara Adliyesi',           'Ankara',    'Çankaya',    'Adalet Bakanlığı Yanı Çankaya',      '0312 419 50 00', 'Asliye Ceza'),
('Bursa Adliyesi',            'Bursa',     'Osmangazi',  'Adalet Meydanı Osmangazi',           '0224 270 70 00', 'Asliye Hukuk'),
('Gebze Adliyesi',            'Kocaeli',   'Gebze',      'Güzeller OSB Yanı Gebze',            '0262 641 51 00', 'Asliye Ceza'),
('İzmir Adliyesi',            'İzmir',     'Konak',      'Konak Meydanı İzmir',                '0232 482 10 00', 'Asliye Hukuk'),
('Antalya Adliyesi',          'Antalya',   'Muratpaşa',  'Adalet Cad. No:2 Muratpaşa',        '0242 312 00 00', 'İdare'),
('Sakarya Adliyesi',          'Sakarya',   'Adapazarı',  'Mithatpaşa Mah. Adalet Cad.',       '0264 277 10 00', 'Aile'),
('Eskişehir Adliyesi',        'Eskişehir', 'Odunpazarı', 'Yıldıztepe Mah. Adalet Cad.',       '0222 230 32 00', 'İş');

INSERT INTO AVUKAT (tc_kimlik, ad, soyad, baro_sicil_no, telefon, email, ise_baslama_tarihi, uzmanlik_alani, aktif) VALUES
('12345678901', 'Ahmet',   'Yılmaz',  'KOC-1001', '0532 111 22 33', 'ahmet.yilmaz@hukukburosu.com',  '2018-03-15', 'Ceza Hukuku',    TRUE),
('23456789012', 'Elif',    'Kaya',    'KOC-1002', '0533 222 33 44', 'elif.kaya@hukukburosu.com',      '2019-07-01', 'Aile Hukuku',    TRUE),
('34567890123', 'Mehmet',  'Demir',   'KOC-1003', '0534 333 44 55', 'mehmet.demir@hukukburosu.com',   '2020-01-10', 'İş Hukuku',      TRUE),
('45678901234', 'Zeynep',  'Çelik',   'KOC-1004', '0535 444 55 66', 'zeynep.celik@hukukburosu.com',   '2017-09-20', 'Ticaret Hukuku', TRUE),
('56789012345', 'Can',     'Arslan',  'KOC-1005', '0536 555 66 77', 'can.arslan@hukukburosu.com',     '2021-04-05', 'İdare Hukuku',   TRUE),
('67890123456', 'Selin',   'Koç',     'KOC-1006', '0537 666 77 88', 'selin.koc@hukukburosu.com',      '2016-11-30', 'Ceza Hukuku',    TRUE),
('78901234567', 'Burak',   'Şahin',   'KOC-1007', '0538 777 88 99', 'burak.sahin@hukukburosu.com',    '2022-02-14', 'Aile Hukuku',    TRUE),
('89012345678', 'Ayşe',    'Yıldız',  'KOC-1008', '0539 888 99 00', 'ayse.yildiz@hukukburosu.com',    '2015-06-25', 'İş Hukuku',      FALSE),
('90123456789', 'Emre',    'Güneş',   'KOC-1009', '0530 999 00 11', 'emre.gunes@hukukburosu.com',     '2023-08-01', 'Hukuk Genel',    TRUE),
('01234567890', 'Fatma',   'Aydın',   'KOC-1010', '0531 000 11 22', 'fatma.aydin@hukukburosu.com',    '2014-12-01', 'Ticaret Hukuku', TRUE);

INSERT INTO MUVEKKIL (tc_kimlik, ad, soyad, telefon, email, adres, kayit_tarihi, muvekkil_tipi) VALUES
('11111111111', 'Ali',      'Öztürk',    '0542 100 20 30', 'ali.ozturk@mail.com',      'Kadıköy İstanbul',   '2022-01-10', 'Bireysel'),
('22222222222', 'Meral',    'Şimşek',    '0543 200 30 40', 'meral.simsek@mail.com',    'İzmit Kocaeli',      '2022-03-15', 'Bireysel'),
('33333333333', 'Kadir',    'Polat',     '0544 300 40 50', 'kadir.polat@mail.com',     'Gebze Kocaeli',      '2021-07-22', 'Bireysel'),
('44444444444', 'Hande',    'Doğan',     '0545 400 50 60', 'hande.dogan@mail.com',     'Çankaya Ankara',     '2023-02-05', 'Bireysel'),
('55555555555', 'Okan',     'Kurt',      '0546 500 60 70', 'okan.kurt@mail.com',       'Osmangazi Bursa',    '2020-11-18', 'Bireysel'),
('66666666666', 'Gülay',    'Erdoğan',   '0547 600 70 80', 'gulay.erdogan@mail.com',   'Konak İzmir',        '2021-05-30', 'Bireysel'),
('77777777777', 'Tarık',    'Çakır',     '0548 700 80 90', 'tarik.cakir@mail.com',     'Muratpaşa Antalya',  '2022-09-12', 'Bireysel'),
('88888888888', 'Neslihan', 'Avcı',      '0549 800 90 01', 'neslihan.avci@mail.com',   'Adapazarı Sakarya',  '2023-06-01', 'Bireysel'),
('99999999999', 'ABC',      'Sirket',    '0262 900 01 12', 'info@abcas.com',           'Gebze OSB Kocaeli',  '2019-04-14', 'Kurumsal'),
('10101010101', 'XYZ',      'Limited',   '0216 010 12 23', 'info@xyzltd.com',          'Kadıköy İstanbul',   '2020-08-07', 'Kurumsal');

INSERT INTO DAVA (dava_no, muvekkil_id, sorumlu_avukat_id, adliye_id, dava_turu, mahkeme_dairesi, acilis_tarihi, kapanus_tarihi, durum, aciklama) VALUES
('2024/1001', 1,  1, 1, 'Ceza',    '2. Ağır Ceza Mahkemesi',     '2024-01-15', NULL,         'Devam Ediyor', 'Dolandırıcılık davası'),
('2024/1002', 2,  2, 6, 'Aile',    '1. Aile Mahkemesi',          '2024-02-20', NULL,         'Devam Ediyor', 'Boşanma ve velayet davası'),
('2024/1003', 3,  3, 6, 'İş',      '1. İş Mahkemesi',            '2024-03-10', NULL,         'Devam Ediyor', 'İşçi kıdem tazminatı'),
('2024/1004', 4,  4, 4, 'Ticaret', '3. Asliye Ticaret Mahkemesi','2024-04-05', '2024-10-20', 'Tamamlandı',  'Sözleşme ihlali'),
('2024/1005', 5,  5, 5, 'İdare',   '1. İdare Mahkemesi',         '2024-05-18', NULL,         'Devam Ediyor', 'Ruhsat iptali itirazı'),
('2024/1006', 6,  6, 7, 'Hukuk',   '2. Asliye Hukuk Mahkemesi',  '2024-06-01', NULL,         'Devam Ediyor', 'Alacak davası'),
('2024/1007', 7,  1, 1, 'Ceza',    '1. Ağır Ceza Mahkemesi',     '2024-07-14', NULL,         'Devam Ediyor', 'Kaçakçılık davası'),
('2024/1008', 8,  2, 9, 'Aile',    '2. Aile Mahkemesi',          '2024-08-22', NULL,         'Devam Ediyor', 'Nafaka davası'),
('2024/1009', 9,  4, 2, 'Ticaret', '1. Asliye Ticaret Mahkemesi','2024-09-03', NULL,         'Devam Ediyor', 'Haksız rekabet'),
('2024/1010', 10, 10,2, 'Hukuk',   '3. Asliye Hukuk Mahkemesi',  '2024-10-10', NULL,         'Devam Ediyor', 'Kira alacağı'),
('2023/0501', 1,  6, 3, 'Ceza',    '4. Ağır Ceza Mahkemesi',     '2023-05-01', '2023-12-31', 'Tamamlandı',  'Eski dava'),
('2024/1011', 3,  9, 6, 'İş',      '2. İş Mahkemesi',            '2024-11-01', NULL,         'Devam Ediyor', 'Mobbing iddiası');

INSERT INTO DURUSMA (dava_id, adliye_id, durusma_tarihi, durusma_saati, salon_no, sonuc, notlar) VALUES
(1,  1, '2026-06-15', '09:00', 'A-101', 'Bekleniyor', 'İlk duruşma'),
(1,  1, '2025-03-10', '10:30', 'A-101', 'Tamamlandı', 'Deliller sunuldu'),
(2,  6, '2026-06-20', '11:00', 'B-205', 'Bekleniyor', 'Uzlaşma görüşmesi'),
(3,  6, '2026-07-05', '09:30', 'C-310', 'Bekleniyor', 'Bilirkişi raporu bekleniyor'),
(4,  4, '2024-09-15', '14:00', 'D-401', 'Tamamlandı', 'Karar verildi'),
(5,  5, '2026-06-25', '10:00', 'E-502', 'Bekleniyor', 'Savunma hazırlandı'),
(6,  7, '2026-07-10', '13:30', 'F-601', 'Bekleniyor', 'Tanıklar çağırıldı'),
(7,  1, '2025-11-20', '09:00', 'A-103', 'Tamamlandı', 'Duruşma tamamlandı'),
(7,  1, '2026-06-18', '10:00', 'A-103', 'Bekleniyor', 'Karar duruşması'),
(8,  9, '2026-06-30', '11:30', 'G-701', 'Bekleniyor', 'İlk duruşma'),
(9,  2, '2026-07-15', '14:00', 'H-801', 'Bekleniyor', 'Delil incelemesi'),
(10, 2, '2026-08-01', '09:00', 'H-802', 'Bekleniyor', 'Taraflar dinlenecek');

INSERT INTO BELGE (dava_id, yukleyen_avukat_id, belge_adi, belge_turu, yuklenme_tarihi, dosya_yolu) VALUES
(1,  1, 'İddianame 2024-1001',     'Dilekçe',    '2024-01-16', '/belgeler/2024/1001/iddianame.pdf'),
(1,  1, 'Delil Listesi',           'Delil',       '2024-02-01', '/belgeler/2024/1001/deliller.pdf'),
(2,  2, 'Boşanma Dilekçesi',       'Dilekçe',    '2024-02-21', '/belgeler/2024/1002/bosanma.pdf'),
(2,  2, 'Velayet Sözleşmesi',      'Sözleşme',   '2024-03-05', '/belgeler/2024/1002/velayet.pdf'),
(3,  3, 'İşçi Özlük Dosyası',      'Rapor',       '2024-03-11', '/belgeler/2024/1003/ozluk.pdf'),
(4,  4, 'Ticaret Sözleşmesi',      'Sözleşme',   '2024-04-06', '/belgeler/2024/1004/sozlesme.pdf'),
(4,  4, 'Mahkeme Kararı',          'Karar',       '2024-10-21', '/belgeler/2024/1004/karar.pdf'),
(5,  5, 'İdari İtiraz Dilekçesi',  'Dilekçe',    '2024-05-19', '/belgeler/2024/1005/itiraz.pdf'),
(6,  6, 'Alacak Belgesi',          'Tutanak',     '2024-06-02', '/belgeler/2024/1006/alacak.pdf'),
(7,  1, 'Gözaltı Tutanağı',        'Tutanak',     '2024-07-15', '/belgeler/2024/1007/gozalti.pdf'),
(9,  4, 'Vekaletname',             'Vekaletname', '2024-09-04', '/belgeler/2024/1009/vekaletname.pdf'),
(10,10, 'Kira Sözleşmesi',         'Sözleşme',   '2024-10-11', '/belgeler/2024/1010/kira.pdf');

INSERT INTO FATURA (dava_id, muvekkil_id, tutar, fatura_tarihi, son_odeme_tarihi, odeme_durumu, aciklama) VALUES
(1,  1,  15000.00, '2024-01-20', '2024-02-20', 'Ödendi',       'Başlangıç avukatlık ücreti'),
(1,  1,   8000.00, '2024-06-01', '2024-07-01', 'Ödenmedi',     '2. taksit'),
(2,  2,  12000.00, '2024-02-25', '2024-03-25', 'Ödendi',       'Boşanma davası ücreti'),
(3,  3,   9500.00, '2024-03-15', '2024-04-15', 'Kısmi Ödeme',  'İş davası 1. ödeme'),
(4,  4,  20000.00, '2024-04-10', '2024-05-10', 'Ödendi',       'Ticaret davası ücreti'),
(5,  5,   7500.00, '2024-05-20', '2024-06-20', 'Ödenmedi',     'İdare davası ücreti'),
(6,  6,  11000.00, '2024-06-05', '2024-07-05', 'Ödendi',       'Alacak davası ücreti'),
(7,  7,  18000.00, '2024-07-20', '2024-08-20', 'Ödenmedi',     'Ceza davası ücreti'),
(8,  8,   6000.00, '2024-08-25', '2024-09-25', 'Ödendi',       'Nafaka davası ücreti'),
(9,  9,  25000.00, '2024-09-10', '2024-10-10', 'Kısmi Ödeme',  'Ticaret davası kurumsal'),
(10,10,  14000.00, '2024-10-15', '2024-11-15', 'Ödenmedi',     'Kira alacağı davası'),
(12, 3,   5000.00, '2024-11-05', '2024-12-05', 'Ödendi',       'İş davası ek ücret');
