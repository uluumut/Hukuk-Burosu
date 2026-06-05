-- ============================================================
-- HUKUK BÜROSU YÖNETİM SİSTEMİ
-- Kocaeli Üniversitesi - TBL331 Veritabanı Yönetim Sistemleri
-- T-SQL (Microsoft SQL Server)
-- ============================================================

-- Veritabanı oluştur
IF NOT EXISTS (SELECT name FROM sys.databases WHERE name = 'HukukBurosu')
    CREATE DATABASE HukukBurosu;
GO

USE HukukBurosu;
GO

-- ============================================================
-- 1. TABLOLAR (CREATE TABLE)
-- ============================================================

-- 1.1 ADLIYE
CREATE TABLE ADLIYE (
    adliye_id     INT           PRIMARY KEY IDENTITY(1,1),
    ad            VARCHAR(150)  NOT NULL,
    il            VARCHAR(80)   NOT NULL,
    ilce          VARCHAR(80)   NOT NULL,
    adres         TEXT          NOT NULL,
    telefon       VARCHAR(20)   NULL,
    tur           VARCHAR(60)   NOT NULL
        CONSTRAINT CHK_adliye_tur CHECK (tur IN (
            'Asliye Hukuk', 'Asliye Ceza', 'Ağır Ceza',
            'İdare', 'Aile', 'İş', 'İcra', 'Sulh Hukuk', 'Sulh Ceza'
        ))
);
GO

-- 1.2 AVUKAT
CREATE TABLE AVUKAT (
    avukat_id          INT          PRIMARY KEY IDENTITY(1,1),
    tc_kimlik          CHAR(11)     NOT NULL UNIQUE
        CONSTRAINT CHK_avukat_tc CHECK (LEN(tc_kimlik) = 11 AND tc_kimlik NOT LIKE '%[^0-9]%'),
    ad                 VARCHAR(80)  NOT NULL,
    soyad              VARCHAR(80)  NOT NULL,
    baro_sicil_no      VARCHAR(30)  NOT NULL UNIQUE,
    telefon            VARCHAR(20)  NULL,
    email              VARCHAR(150) NOT NULL UNIQUE,
    ise_baslama_tarihi DATE         NOT NULL DEFAULT GETDATE(),
    uzmanlik_alani     VARCHAR(100) NOT NULL,
    aktif              BIT          NOT NULL DEFAULT 1
);
GO

-- 1.3 MUVEKKIL
CREATE TABLE MUVEKKIL (
    muvekkil_id    INT          PRIMARY KEY IDENTITY(1,1),
    tc_kimlik     CHAR(11)     NOT NULL UNIQUE
        CONSTRAINT CHK_muvekkil_tc CHECK (LEN(tc_kimlik) = 11 AND tc_kimlik NOT LIKE '%[^0-9]%'),
    ad            VARCHAR(80)  NOT NULL,
    soyad         VARCHAR(80)  NOT NULL,
    telefon       VARCHAR(20)  NULL,
    email         VARCHAR(150) NULL,
    adres         TEXT         NULL,
    kayit_tarihi  DATE         NOT NULL DEFAULT GETDATE(),
    muvekkil_tipi  VARCHAR(20)  NOT NULL DEFAULT 'Bireysel'
        CONSTRAINT CHK_muvekkil_tipi CHECK (muvekkil_tipi IN ('Bireysel', 'Kurumsal'))
);
GO

-- 1.4 DAVA
CREATE TABLE DAVA (
    dava_id              INT          PRIMARY KEY IDENTITY(1,1),
    dava_no              VARCHAR(50)  NOT NULL UNIQUE,
    muvekkil_id           INT          NOT NULL
        CONSTRAINT FK_dava_muvekkil FOREIGN KEY REFERENCES MUVEKKIL(muvekkil_id),
    sorumlu_avukat_id    INT          NOT NULL
        CONSTRAINT FK_dava_avukat FOREIGN KEY REFERENCES AVUKAT(avukat_id),
    adliye_id            INT          NOT NULL
        CONSTRAINT FK_dava_adliye FOREIGN KEY REFERENCES ADLIYE(adliye_id),
    dava_turu            VARCHAR(80)  NOT NULL
        CONSTRAINT CHK_dava_turu CHECK (dava_turu IN (
            'Ceza', 'Hukuk', 'İdare', 'Aile', 'İş', 'İcra', 'Ticaret'
        )),
    mahkeme_dairesi      VARCHAR(100) NOT NULL,
    acilis_tarihi        DATE         NOT NULL DEFAULT GETDATE(),
    kapanus_tarihi       DATE         NULL,
    durum                VARCHAR(30)  NOT NULL DEFAULT 'Devam Ediyor'
        CONSTRAINT CHK_dava_durum CHECK (durum IN (
            'Devam Ediyor', 'Tamamlandı', 'Askıya Alındı', 'İptal'
        )),
    aciklama             TEXT         NULL,
    CONSTRAINT CHK_dava_tarih CHECK (kapanus_tarihi IS NULL OR kapanus_tarihi >= acilis_tarihi)
);
GO

-- 1.5 DURUSMA
CREATE TABLE DURUSMA (
    durusma_id       INT          PRIMARY KEY IDENTITY(1,1),
    dava_id          INT          NOT NULL
        CONSTRAINT FK_durusma_dava FOREIGN KEY REFERENCES DAVA(dava_id),
    adliye_id        INT          NOT NULL
        CONSTRAINT FK_durusma_adliye FOREIGN KEY REFERENCES ADLIYE(adliye_id),
    durusma_tarihi   DATE         NOT NULL,
    durusma_saati    TIME         NOT NULL,
    salon_no         VARCHAR(20)  NOT NULL,
    sonuc            VARCHAR(50)  NOT NULL DEFAULT 'Bekleniyor'
        CONSTRAINT CHK_durusma_sonuc CHECK (sonuc IN (
            'Bekleniyor', 'Tamamlandı', 'Ertelendi', 'İptal'
        )),
    notlar           TEXT         NULL
);
GO

-- 1.6 BELGE
CREATE TABLE BELGE (
    belge_id           INT          PRIMARY KEY IDENTITY(1,1),
    dava_id            INT          NOT NULL
        CONSTRAINT FK_belge_dava FOREIGN KEY REFERENCES DAVA(dava_id),
    yukleyen_avukat_id INT          NOT NULL
        CONSTRAINT FK_belge_avukat FOREIGN KEY REFERENCES AVUKAT(avukat_id),
    belge_adi          VARCHAR(200) NOT NULL,
    belge_turu         VARCHAR(60)  NOT NULL
        CONSTRAINT CHK_belge_turu CHECK (belge_turu IN (
            'Dilekçe', 'Sözleşme', 'Karar', 'Tutanak',
            'Delil', 'Vekaletname', 'Rapor', 'Diğer'
        )),
    yuklenme_tarihi    DATE         NOT NULL DEFAULT GETDATE(),
    dosya_yolu         VARCHAR(500) NOT NULL
);
GO

-- 1.7 FATURA
CREATE TABLE FATURA (
    fatura_id         INT           PRIMARY KEY IDENTITY(1,1),
    dava_id           INT           NOT NULL
        CONSTRAINT FK_fatura_dava FOREIGN KEY REFERENCES DAVA(dava_id),
    muvekkil_id        INT           NOT NULL
        CONSTRAINT FK_fatura_muvekkil FOREIGN KEY REFERENCES MUVEKKIL(muvekkil_id),
    tutar             DECIMAL(12,2) NOT NULL
        CONSTRAINT CHK_fatura_tutar CHECK (tutar > 0),
    fatura_tarihi     DATE          NOT NULL DEFAULT GETDATE(),
    son_odeme_tarihi  DATE          NOT NULL,
    odeme_durumu      VARCHAR(20)   NOT NULL DEFAULT 'Ödenmedi'
        CONSTRAINT CHK_fatura_odeme CHECK (odeme_durumu IN ('Ödendi', 'Ödenmedi', 'Kısmi Ödeme')),
    aciklama          VARCHAR(300)  NULL,
    CONSTRAINT CHK_fatura_tarih CHECK (son_odeme_tarihi >= fatura_tarihi)
);
GO


-- ============================================================
-- 2. INDEX
-- ============================================================

-- Dava araması için (dava_no, durum)
CREATE INDEX IDX_dava_no        ON DAVA(dava_no);
CREATE INDEX IDX_dava_durum     ON DAVA(durum);
CREATE INDEX IDX_dava_muvekkil   ON DAVA(muvekkil_id);
CREATE INDEX IDX_dava_avukat    ON DAVA(sorumlu_avukat_id);

-- Duruşma tarihi sıralaması için
CREATE INDEX IDX_durusma_tarih  ON DURUSMA(durusma_tarihi);

-- Fatura ödeme durumu sorgusu için
CREATE INDEX IDX_fatura_odeme   ON FATURA(odeme_durumu);
CREATE INDEX IDX_fatura_muvekkil ON FATURA(muvekkil_id);

-- Avukat aktiflik durumu için
CREATE INDEX IDX_avukat_aktif   ON AVUKAT(aktif);
GO


-- ============================================================
-- 3. VIEW
-- ============================================================

-- View 1: Aktif davaların özeti (müvekkil + avukat + adliye birleşik)
CREATE VIEW VW_AktifDavalar AS
    SELECT
        d.dava_id,
        d.dava_no,
        d.dava_turu,
        d.mahkeme_dairesi,
        d.acilis_tarihi,
        d.durum,
        m.ad + ' ' + m.soyad        AS muvekkil_adi,
        m.telefon                    AS muvekkil_telefon,
        a.ad + ' ' + a.soyad        AS avukat_adi,
        a.uzmanlik_alani,
        ad.ad                        AS adliye_adi,
        ad.il                        AS adliye_il
    FROM DAVA d
    JOIN MUVEKKIL m  ON d.muvekkil_id         = m.muvekkil_id
    JOIN AVUKAT  a  ON d.sorumlu_avukat_id  = a.avukat_id
    JOIN ADLIYE  ad ON d.adliye_id          = ad.adliye_id
    WHERE d.durum = 'Devam Ediyor';
GO

-- View 2: Yaklaşan duruşmalar (bugün ve sonrası)
CREATE VIEW VW_YaklasanDurusmalar AS
    SELECT
        du.durusma_id,
        du.durusma_tarihi,
        du.durusma_saati,
        du.salon_no,
        du.sonuc,
        d.dava_no,
        d.dava_turu,
        m.ad + ' ' + m.soyad   AS muvekkil_adi,
        a.ad + ' ' + a.soyad   AS avukat_adi,
        ad.ad                   AS adliye_adi,
        ad.il                   AS adliye_il
    FROM DURUSMA du
    JOIN DAVA    d  ON du.dava_id   = d.dava_id
    JOIN MUVEKKIL m  ON d.muvekkil_id = m.muvekkil_id
    JOIN AVUKAT  a  ON d.sorumlu_avukat_id = a.avukat_id
    JOIN ADLIYE  ad ON du.adliye_id = ad.adliye_id
    WHERE du.durusma_tarihi >= CAST(GETDATE() AS DATE);
GO

-- View 3: Avukata göre dava ve fatura özeti
CREATE VIEW VW_AvukatPerformans AS
    SELECT
        a.avukat_id,
        a.ad + ' ' + a.soyad    AS avukat_adi,
        a.uzmanlik_alani,
        COUNT(DISTINCT d.dava_id)   AS toplam_dava,
        SUM(CASE WHEN d.durum = 'Devam Ediyor' THEN 1 ELSE 0 END) AS aktif_dava,
        SUM(CASE WHEN d.durum = 'Tamamlandı'   THEN 1 ELSE 0 END) AS tamamlanan_dava,
        ISNULL(SUM(f.tutar), 0)     AS toplam_fatura_tutari
    FROM AVUKAT a
    LEFT JOIN DAVA    d ON a.avukat_id = d.sorumlu_avukat_id
    LEFT JOIN FATURA  f ON d.dava_id   = f.dava_id
    WHERE a.aktif = 1
    GROUP BY a.avukat_id, a.ad, a.soyad, a.uzmanlik_alani;
GO

-- View 4: Ödenmemiş faturalar
CREATE VIEW VW_OdenmemisFaturalar AS
    SELECT
        f.fatura_id,
        f.tutar,
        f.fatura_tarihi,
        f.son_odeme_tarihi,
        DATEDIFF(DAY, f.son_odeme_tarihi, GETDATE()) AS gecikme_gunu,
        f.odeme_durumu,
        d.dava_no,
        m.ad + ' ' + m.soyad  AS muvekkil_adi,
        m.telefon              AS muvekkil_telefon
    FROM FATURA f
    JOIN DAVA    d ON f.dava_id    = d.dava_id
    JOIN MUVEKKIL m ON f.muvekkil_id = m.muvekkil_id
    WHERE f.odeme_durumu != 'Ödendi';
GO


-- ============================================================
-- 4. TRIGGER
-- ============================================================

-- Trigger 1: Dava kapanınca tüm bekleyen duruşmaları iptal et
CREATE TRIGGER TRG_DavaKapaninca
ON DAVA
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF UPDATE(durum)
    BEGIN
        UPDATE DURUSMA
        SET sonuc = 'İptal'
        WHERE dava_id IN (
            SELECT dava_id FROM inserted WHERE durum IN ('Tamamlandı', 'İptal')
        )
        AND sonuc = 'Bekleniyor';
    END
END;
GO

-- Trigger 2: Silinmek istenen davada aktif kayıt varsa engelle
CREATE TRIGGER TRG_DavaSilmeKontrol
ON DAVA
INSTEAD OF DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1 FROM DURUSMA
        WHERE dava_id IN (SELECT dava_id FROM deleted)
        AND sonuc = 'Bekleniyor'
    )
    BEGIN
        RAISERROR('Bekleyen duruşması olan dava silinemez.', 16, 1);
    END
    ELSE
    BEGIN
        DELETE FROM DAVA WHERE dava_id IN (SELECT dava_id FROM deleted);
    END
END;
GO

-- Trigger 3: Yeni fatura eklenince son ödeme tarihi kontrolü
CREATE TRIGGER TRG_FaturaEkleme
ON FATURA
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1 FROM inserted
        WHERE son_odeme_tarihi < fatura_tarihi
    )
    BEGIN
        RAISERROR('Son ödeme tarihi fatura tarihinden önce olamaz.', 16, 1);
        ROLLBACK TRANSACTION;
    END
END;
GO


-- ============================================================
-- 5. STORED PROCEDURE
-- ============================================================

-- SP 1: Yeni dava aç
CREATE PROCEDURE SP_YeniDavaAc
    @dava_no           VARCHAR(50),
    @muvekkil_id        INT,
    @avukat_id         INT,
    @adliye_id         INT,
    @dava_turu         VARCHAR(80),
    @mahkeme_dairesi   VARCHAR(100),
    @aciklama          TEXT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    -- Avukat aktif mi?
    IF NOT EXISTS (SELECT 1 FROM AVUKAT WHERE avukat_id = @avukat_id AND aktif = 1)
    BEGIN
        RAISERROR('Belirtilen avukat aktif değil.', 16, 1);
        RETURN;
    END

    -- Dava no benzersiz mi?
    IF EXISTS (SELECT 1 FROM DAVA WHERE dava_no = @dava_no)
    BEGIN
        RAISERROR('Bu dava numarası zaten kayıtlı.', 16, 1);
        RETURN;
    END

    INSERT INTO DAVA (dava_no, muvekkil_id, sorumlu_avukat_id, adliye_id,
                      dava_turu, mahkeme_dairesi, acilis_tarihi, durum, aciklama)
    VALUES (@dava_no, @muvekkil_id, @avukat_id, @adliye_id,
            @dava_turu, @mahkeme_dairesi, GETDATE(), 'Devam Ediyor', @aciklama);

    PRINT 'Dava başarıyla açıldı. Dava No: ' + @dava_no;
END;
GO

-- SP 2: Avukata ait davaları listele
CREATE PROCEDURE SP_AvukatDavalari
    @avukat_id INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        d.dava_no,
        d.dava_turu,
        d.mahkeme_dairesi,
        d.acilis_tarihi,
        d.durum,
        m.ad + ' ' + m.soyad AS muvekkil_adi,
        ad.ad                  AS adliye_adi
    FROM DAVA d
    JOIN MUVEKKIL m  ON d.muvekkil_id = m.muvekkil_id
    JOIN ADLIYE  ad ON d.adliye_id  = ad.adliye_id
    WHERE d.sorumlu_avukat_id = @avukat_id
    ORDER BY d.acilis_tarihi DESC;
END;
GO

-- SP 3: Müvekkilnin toplam borç özetini getir
CREATE PROCEDURE SP_MusteriBorcOzeti
    @muvekkil_id INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        m.ad + ' ' + m.soyad            AS muvekkil_adi,
        COUNT(f.fatura_id)               AS toplam_fatura,
        SUM(f.tutar)                     AS toplam_tutar,
        SUM(CASE WHEN f.odeme_durumu = 'Ödendi'       THEN f.tutar ELSE 0 END) AS odenen,
        SUM(CASE WHEN f.odeme_durumu != 'Ödendi'      THEN f.tutar ELSE 0 END) AS kalan_borc
    FROM MUVEKKIL m
    LEFT JOIN FATURA f ON m.muvekkil_id = f.muvekkil_id
    WHERE m.muvekkil_id = @muvekkil_id
    GROUP BY m.ad, m.soyad;
END;
GO

-- SP 4: Belirli tarih aralığındaki duruşmaları getir
CREATE PROCEDURE SP_TarihAraligiDurusmalar
    @baslangic DATE,
    @bitis     DATE
AS
BEGIN
    SET NOCOUNT ON;

    SELECT *
    FROM VW_YaklasanDurusmalar
    WHERE durusma_tarihi BETWEEN @baslangic AND @bitis
    ORDER BY durusma_tarihi, durusma_saati;
END;
GO


-- ============================================================
-- 6. DUMMY DATA (Her tabloda en az 10 kayıt)
-- ============================================================

-- 6.1 ADLIYE
INSERT INTO ADLIYE (ad, il, ilce, adres, telefon, tur) VALUES
('Kocaeli Adliyesi',         'Kocaeli',  'İzmit',    'Ömerağa Mah. Adalet Cad. No:1 İzmit',          '0262 331 10 00', 'Ağır Ceza'),
('İstanbul Anadolu Adliyesi','İstanbul', 'Kadıköy',  'Kadıköy Adalet Sarayı Kadıköy',                '0216 418 33 00', 'Asliye Hukuk'),
('İstanbul Çağlayan Adliyesi','İstanbul','Şişli',    'Halaskargazi Cad. Şişli',                       '0212 251 00 00', 'Ağır Ceza'),
('Ankara Adliyesi',           'Ankara',  'Çankaya',  'Adalet Bakanlığı Yanı Çankaya',                 '0312 419 50 00', 'Asliye Ceza'),
('Bursa Adliyesi',            'Bursa',   'Osmangazi','Adalet Meydanı Osmangazi',                      '0224 270 70 00', 'Asliye Hukuk'),
('Gebze Adliyesi',            'Kocaeli', 'Gebze',    'Güzeller OSB Yanı Gebze',                       '0262 641 51 00', 'Asliye Ceza'),
('İzmir Adliyesi',            'İzmir',   'Konak',    'Konak Meydanı İzmir',                           '0232 482 10 00', 'Asliye Hukuk'),
('Antalya Adliyesi',          'Antalya', 'Muratpaşa','Adalet Cad. No:2 Muratpaşa',                   '0242 312 00 00', 'İdare'),
('Sakarya Adliyesi',          'Sakarya', 'Adapazarı','Mithatpaşa Mah. Adalet Cad. Adapazarı',        '0264 277 10 00', 'Aile'),
('Eskişehir Adliyesi',        'Eskişehir','Odunpazarı','Yıldıztepe Mah. Adalet Cad. Odunpazarı',     '0222 230 32 00', 'İş');
GO

-- 6.2 AVUKAT
INSERT INTO AVUKAT (tc_kimlik, ad, soyad, baro_sicil_no, telefon, email, ise_baslama_tarihi, uzmanlik_alani, aktif) VALUES
('12345678901', 'Ahmet',   'Yılmaz',   'KOC-1001', '0532 111 22 33', 'ahmet.yilmaz@hukukburosu.com',   '2018-03-15', 'Ceza Hukuku',    1),
('23456789012', 'Elif',    'Kaya',     'KOC-1002', '0533 222 33 44', 'elif.kaya@hukukburosu.com',       '2019-07-01', 'Aile Hukuku',    1),
('34567890123', 'Mehmet',  'Demir',    'KOC-1003', '0534 333 44 55', 'mehmet.demir@hukukburosu.com',    '2020-01-10', 'İş Hukuku',      1),
('45678901234', 'Zeynep',  'Çelik',    'KOC-1004', '0535 444 55 66', 'zeynep.celik@hukukburosu.com',    '2017-09-20', 'Ticaret Hukuku', 1),
('56789012345', 'Can',     'Arslan',   'KOC-1005', '0536 555 66 77', 'can.arslan@hukukburosu.com',      '2021-04-05', 'İdare Hukuku',   1),
('67890123456', 'Selin',   'Koç',      'KOC-1006', '0537 666 77 88', 'selin.koc@hukukburosu.com',       '2016-11-30', 'Ceza Hukuku',    1),
('78901234567', 'Burak',   'Şahin',    'KOC-1007', '0538 777 88 99', 'burak.sahin@hukukburosu.com',     '2022-02-14', 'Aile Hukuku',    1),
('89012345678', 'Ayşe',    'Yıldız',   'KOC-1008', '0539 888 99 00', 'ayse.yildiz@hukukburosu.com',     '2015-06-25', 'İş Hukuku',      0),
('90123456789', 'Emre',    'Güneş',    'KOC-1009', '0530 999 00 11', 'emre.gunes@hukukburosu.com',      '2023-08-01', 'Hukuk Genel',    1),
('01234567890', 'Fatma',   'Aydın',    'KOC-1010', '0531 000 11 22', 'fatma.aydin@hukukburosu.com',     '2014-12-01', 'Ticaret Hukuku', 1);
GO

-- 6.3 MUVEKKIL
INSERT INTO MUVEKKIL (tc_kimlik, ad, soyad, telefon, email, adres, kayit_tarihi, muvekkil_tipi) VALUES
('11111111111', 'Ali',      'Öztürk',   '0542 100 20 30', 'ali.ozturk@mail.com',      'Kadıköy İstanbul',            '2022-01-10', 'Bireysel'),
('22222222222', 'Meral',    'Şimşek',   '0543 200 30 40', 'meral.simsek@mail.com',    'İzmit Kocaeli',               '2022-03-15', 'Bireysel'),
('33333333333', 'Kadir',    'Polat',    '0544 300 40 50', 'kadir.polat@mail.com',      'Gebze Kocaeli',               '2021-07-22', 'Bireysel'),
('44444444444', 'Hande',    'Doğan',    '0545 400 50 60', 'hande.dogan@mail.com',     'Çankaya Ankara',              '2023-02-05', 'Bireysel'),
('55555555555', 'Okan',     'Kurt',     '0546 500 60 70', 'okan.kurt@mail.com',        'Osmangazi Bursa',             '2020-11-18', 'Bireysel'),
('66666666666', 'Gülay',    'Erdoğan',  '0547 600 70 80', 'gulay.erdogan@mail.com',   'Konak İzmir',                 '2021-05-30', 'Bireysel'),
('77777777777', 'Tarık',    'Çakır',    '0548 700 80 90', 'tarik.cakir@mail.com',      'Muratpaşa Antalya',           '2022-09-12', 'Bireysel'),
('88888888888', 'Neslihan', 'Avcı',     '0549 800 90 01', 'neslihan.avci@mail.com',   'Adapazarı Sakarya',           '2023-06-01', 'Bireysel'),
('99999999999', 'ABC Şirketi A.Ş.', 'KURUMSAL', '0262 900 01 12', 'info@abcas.com',  'Gebze OSB Kocaeli',           '2019-04-14', 'Kurumsal'),
('10101010101', 'XYZ Ltd. Şti.', 'KURUMSAL',    '0216 010 12 23', 'info@xyzltd.com', 'Kadıköy İstanbul',            '2020-08-07', 'Kurumsal');
GO

-- 6.4 DAVA
INSERT INTO DAVA (dava_no, muvekkil_id, sorumlu_avukat_id, adliye_id, dava_turu, mahkeme_dairesi, acilis_tarihi, kapanus_tarihi, durum, aciklama) VALUES
('2024/1001', 1,  1, 1, 'Ceza',    '2. Ağır Ceza Mahkemesi',    '2024-01-15', NULL,         'Devam Ediyor',   'Dolandırıcılık davası'),
('2024/1002', 2,  2, 6, 'Aile',    '1. Aile Mahkemesi',         '2024-02-20', NULL,         'Devam Ediyor',   'Boşanma ve velayet davası'),
('2024/1003', 3,  3, 6, 'İş',      '1. İş Mahkemesi',           '2024-03-10', NULL,         'Devam Ediyor',   'İşçi kıdem tazminatı'),
('2024/1004', 4,  4, 4, 'Ticaret', '3. Asliye Ticaret Mahkemesi','2024-04-05','2024-10-20', 'Tamamlandı',    'Sözleşme ihlali'),
('2024/1005', 5,  5, 5, 'İdare',   '1. İdare Mahkemesi',        '2024-05-18', NULL,         'Devam Ediyor',   'Ruhsat iptali itirazı'),
('2024/1006', 6,  6, 7, 'Hukuk',   '2. Asliye Hukuk Mahkemesi', '2024-06-01', NULL,         'Devam Ediyor',   'Alacak davası'),
('2024/1007', 7,  1, 1, 'Ceza',    '1. Ağır Ceza Mahkemesi',    '2024-07-14', NULL,         'Devam Ediyor',   'Kaçakçılık davası'),
('2024/1008', 8,  2, 9, 'Aile',    '2. Aile Mahkemesi',         '2024-08-22', NULL,         'Devam Ediyor',   'Nafaka davası'),
('2024/1009', 9,  4, 2, 'Ticaret', '1. Asliye Ticaret Mahkemesi','2024-09-03', NULL,        'Devam Ediyor',   'Haksız rekabet'),
('2024/1010', 10, 10, 2,'Hukuk',   '3. Asliye Hukuk Mahkemesi', '2024-10-10', NULL,         'Devam Ediyor',   'Kira alacağı'),
('2023/0501', 1,  6, 3, 'Ceza',    '4. Ağır Ceza Mahkemesi',    '2023-05-01', '2023-12-31', 'Tamamlandı',    'Eski dava - kapatıldı'),
('2024/1011', 3,  9, 6, 'İş',      '2. İş Mahkemesi',           '2024-11-01', NULL,         'Devam Ediyor',   'Mobbing iddiası');
GO

-- 6.5 DURUSMA
INSERT INTO DURUSMA (dava_id, adliye_id, durusma_tarihi, durusma_saati, salon_no, sonuc, notlar) VALUES
(1,  1, '2026-06-15', '09:00', 'A-101', 'Bekleniyor',  'İlk duruşma'),
(1,  1, '2025-03-10', '10:30', 'A-101', 'Tamamlandı',  'Deliller sunuldu'),
(2,  6, '2026-06-20', '11:00', 'B-205', 'Bekleniyor',  'Uzlaşma görüşmesi'),
(3,  6, '2026-07-05', '09:30', 'C-310', 'Bekleniyor',  'Bilirkişi raporu bekleniyor'),
(4,  4, '2024-09-15', '14:00', 'D-401', 'Tamamlandı',  'Karar verildi'),
(5,  5, '2026-06-25', '10:00', 'E-502', 'Bekleniyor',  'Savunma hazırlandı'),
(6,  7, '2026-07-10', '13:30', 'F-601', 'Bekleniyor',  'Tanıklar çağırıldı'),
(7,  1, '2025-11-20', '09:00', 'A-103', 'Tamamlandı',  'Duruşma tamamlandı'),
(7,  1, '2026-06-18', '10:00', 'A-103', 'Bekleniyor',  'Karar duruşması'),
(8,  9, '2026-06-30', '11:30', 'G-701', 'Bekleniyor',  'İlk duruşma'),
(9,  2, '2026-07-15', '14:00', 'H-801', 'Bekleniyor',  'Delil incelemesi'),
(10, 2, '2026-08-01', '09:00', 'H-802', 'Bekleniyor',  'Taraflar dinlenecek');
GO

-- 6.6 BELGE
INSERT INTO BELGE (dava_id, yukleyen_avukat_id, belge_adi, belge_turu, yuklenme_tarihi, dosya_yolu) VALUES
(1,  1, 'İddianame 2024-1001',       'Dilekçe',     '2024-01-16', '/belgeler/2024/1001/iddianame.pdf'),
(1,  1, 'Delil Listesi',             'Delil',        '2024-02-01', '/belgeler/2024/1001/deliller.pdf'),
(2,  2, 'Boşanma Dilekçesi',         'Dilekçe',     '2024-02-21', '/belgeler/2024/1002/bosanma.pdf'),
(2,  2, 'Velayet Sözleşmesi',        'Sözleşme',    '2024-03-05', '/belgeler/2024/1002/velayet.pdf'),
(3,  3, 'İşçi Özlük Dosyası',        'Rapor',        '2024-03-11', '/belgeler/2024/1003/ozluk.pdf'),
(4,  4, 'Ticaret Sözleşmesi',        'Sözleşme',    '2024-04-06', '/belgeler/2024/1004/sozlesme.pdf'),
(4,  4, 'Mahkeme Kararı',            'Karar',        '2024-10-21', '/belgeler/2024/1004/karar.pdf'),
(5,  5, 'İdari İtiraz Dilekçesi',    'Dilekçe',     '2024-05-19', '/belgeler/2024/1005/itiraz.pdf'),
(6,  6, 'Alacak Belgesi',            'Tutanak',      '2024-06-02', '/belgeler/2024/1006/alacak.pdf'),
(7,  1, 'Gözaltı Tutanağı',          'Tutanak',      '2024-07-15', '/belgeler/2024/1007/gozalti.pdf'),
(9,  4, 'Vekaletname',               'Vekaletname',  '2024-09-04', '/belgeler/2024/1009/vekaletname.pdf'),
(10,10, 'Kira Sözleşmesi',           'Sözleşme',    '2024-10-11', '/belgeler/2024/1010/kira.pdf');
GO

-- 6.7 FATURA
INSERT INTO FATURA (dava_id, muvekkil_id, tutar, fatura_tarihi, son_odeme_tarihi, odeme_durumu, aciklama) VALUES
(1,  1,  15000.00, '2024-01-20', '2024-02-20', 'Ödendi',        'Başlangıç avukatlık ücreti'),
(1,  1,   8000.00, '2024-06-01', '2024-07-01', 'Ödenmedi',      '2. taksit'),
(2,  2,  12000.00, '2024-02-25', '2024-03-25', 'Ödendi',        'Boşanma davası ücreti'),
(3,  3,   9500.00, '2024-03-15', '2024-04-15', 'Kısmi Ödeme',   'İş davası, 1. ödeme'),
(4,  4,  20000.00, '2024-04-10', '2024-05-10', 'Ödendi',        'Ticaret davası ücreti'),
(5,  5,   7500.00, '2024-05-20', '2024-06-20', 'Ödenmedi',      'İdare davası ücreti'),
(6,  6,  11000.00, '2024-06-05', '2024-07-05', 'Ödendi',        'Alacak davası ücreti'),
(7,  7,  18000.00, '2024-07-20', '2024-08-20', 'Ödenmedi',      'Ceza davası ücreti'),
(8,  8,   6000.00, '2024-08-25', '2024-09-25', 'Ödendi',        'Nafaka davası ücreti'),
(9,  9,  25000.00, '2024-09-10', '2024-10-10', 'Kısmi Ödeme',   'Ticaret davası kurumsal'),
(10,10,  14000.00, '2024-10-15', '2024-11-15', 'Ödenmedi',      'Kira alacağı davası'),
(12, 3,   5000.00, '2024-11-05', '2024-12-05', 'Ödendi',        'İş davası ek ücret');
GO

PRINT '✓ Hukuk Bürosu Yönetim Sistemi veritabanı başarıyla oluşturuldu.';
GO
