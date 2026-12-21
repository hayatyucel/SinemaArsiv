-- =====================================================================
--  SİNEMA ARŞİV YÖNETİM SİSTEMİ - 01: ŞEMA (TABLOLAR)
--  Veritabanı: PostgreSQL 12+
--  Normalizasyon: Tüm tablolar 3. Normal Form (3NF) sağlar.
--    1NF: Her sütun atomik değer tutar; çok değerli alanlar (bir filmin
--         birden fazla türü / oyuncusu) ayrı ilişki tablolarına alındı.
--    2NF: Bileşik anahtarlı tablolarda (film_tur, film_oyuncu) anahtar
--         dışı sütunlar anahtarın tamamına bağlıdır (karakter_adi -> film+oyuncu).
--    3NF: Geçişli bağımlılıklar kaldırıldı (ülke adı, rol adı, tür adı
--         ayrı tablolarda; filmde yalnızca yabancı anahtarlar tutulur).
-- =====================================================================

DROP SCHEMA IF EXISTS sinema CASCADE;
CREATE SCHEMA sinema;
SET search_path TO sinema;

-- ---------------------------------------------------------------------
-- Kullanıcı rolleri (Kullanıcı tipleri: YONETICI, UYE)
-- ---------------------------------------------------------------------
CREATE TABLE rol (
    rol_id      SMALLSERIAL PRIMARY KEY,
    rol_adi     VARCHAR(20)  NOT NULL UNIQUE,
    aciklama    VARCHAR(200)
);

CREATE TABLE kullanici (
    kullanici_id   SERIAL PRIMARY KEY,
    kullanici_adi  VARCHAR(30)  NOT NULL UNIQUE,
    sifre_hash     CHAR(64)     NOT NULL,          -- SHA-256 (hex)
    sifre_tuz      CHAR(32)     NOT NULL,          -- kullanıcıya özel salt
    ad             VARCHAR(50)  NOT NULL,
    soyad          VARCHAR(50)  NOT NULL,
    email          VARCHAR(100) NOT NULL UNIQUE,
    rol_id         SMALLINT     NOT NULL REFERENCES rol(rol_id),
    aktif          BOOLEAN      NOT NULL DEFAULT TRUE,
    kayit_tarihi   TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    son_giris      TIMESTAMP,
    CONSTRAINT chk_kullanici_adi CHECK (char_length(kullanici_adi) >= 3)
);

-- ---------------------------------------------------------------------
-- Ülke (yönetmen, oyuncu ve yapım şirketi tarafından paylaşılır)
-- ---------------------------------------------------------------------
CREATE TABLE ulke (
    ulke_id   SERIAL PRIMARY KEY,
    ulke_adi  VARCHAR(60) NOT NULL UNIQUE
);

CREATE TABLE yonetmen (
    yonetmen_id   SERIAL PRIMARY KEY,
    ad            VARCHAR(50) NOT NULL,
    soyad         VARCHAR(50) NOT NULL,
    dogum_tarihi  DATE,
    ulke_id       INT REFERENCES ulke(ulke_id) ON DELETE SET NULL,
    biyografi     TEXT
);

CREATE TABLE oyuncu (
    oyuncu_id     SERIAL PRIMARY KEY,
    ad            VARCHAR(50) NOT NULL,
    soyad         VARCHAR(50) NOT NULL,
    dogum_tarihi  DATE,
    cinsiyet      CHAR(1) CHECK (cinsiyet IN ('E','K')),
    ulke_id       INT REFERENCES ulke(ulke_id) ON DELETE SET NULL,
    biyografi     TEXT
);

CREATE TABLE tur (
    tur_id    SERIAL PRIMARY KEY,
    tur_adi   VARCHAR(40) NOT NULL UNIQUE,
    aciklama  VARCHAR(200)
);

CREATE TABLE yapim_sirketi (
    sirket_id     SERIAL PRIMARY KEY,
    sirket_adi    VARCHAR(100) NOT NULL UNIQUE,
    kurulus_yili  SMALLINT CHECK (kurulus_yili BETWEEN 1850 AND 2100),
    ulke_id       INT REFERENCES ulke(ulke_id) ON DELETE SET NULL,
    web_sitesi    VARCHAR(150)
);

-- ---------------------------------------------------------------------
-- Film
--  ortalama_puan ve degerlendirme_sayisi: "kontrollü türetilmiş alan".
--  Performans için tutulur; değerleri YALNIZCA trigger ile güncellenir
--  (trg_degerlendirme_puan), böylece tutarsızlık oluşmaz.
-- ---------------------------------------------------------------------
CREATE TABLE film (
    film_id               SERIAL PRIMARY KEY,
    baslik                VARCHAR(150) NOT NULL,
    orijinal_baslik       VARCHAR(150),
    yayin_yili            SMALLINT     NOT NULL,
    sure_dk               SMALLINT     CHECK (sure_dk > 0 AND sure_dk < 1000),
    dil                   VARCHAR(30),
    ozet                  TEXT,
    yonetmen_id           INT REFERENCES yonetmen(yonetmen_id) ON DELETE RESTRICT,
    sirket_id             INT REFERENCES yapim_sirketi(sirket_id) ON DELETE SET NULL,
    ortalama_puan         NUMERIC(4,2) NOT NULL DEFAULT 0,
    degerlendirme_sayisi  INT          NOT NULL DEFAULT 0,
    eklenme_tarihi        TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    guncellenme_tarihi    TIMESTAMP
);

-- Film <-> Tür (çoka-çok)
CREATE TABLE film_tur (
    film_id  INT NOT NULL REFERENCES film(film_id) ON DELETE CASCADE,
    tur_id   INT NOT NULL REFERENCES tur(tur_id)   ON DELETE CASCADE,
    PRIMARY KEY (film_id, tur_id)
);

-- Film <-> Oyuncu (çoka-çok, ilişki niteliği: karakter, rol tipi)
CREATE TABLE film_oyuncu (
    film_id      INT NOT NULL REFERENCES film(film_id)     ON DELETE CASCADE,
    oyuncu_id    INT NOT NULL REFERENCES oyuncu(oyuncu_id) ON DELETE CASCADE,
    karakter_adi VARCHAR(100),
    rol_tipi     VARCHAR(10) NOT NULL DEFAULT 'Yardımcı'
                 CHECK (rol_tipi IN ('Başrol','Yardımcı','Konuk')),
    PRIMARY KEY (film_id, oyuncu_id)
);

-- Kullanıcı değerlendirmeleri (bir kullanıcı bir filme bir kez puan verir)
CREATE TABLE degerlendirme (
    degerlendirme_id  SERIAL PRIMARY KEY,
    film_id           INT NOT NULL REFERENCES film(film_id) ON DELETE CASCADE,
    kullanici_id      INT NOT NULL REFERENCES kullanici(kullanici_id) ON DELETE CASCADE,
    puan              SMALLINT NOT NULL CHECK (puan BETWEEN 1 AND 10),
    yorum             TEXT,
    tarih             TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_degerlendirme UNIQUE (film_id, kullanici_id)
);

-- İşlem günlüğü (audit) - trigger ile doldurulur
CREATE TABLE islem_log (
    log_id     BIGSERIAL PRIMARY KEY,
    tablo_adi  VARCHAR(40) NOT NULL,
    islem      VARCHAR(10) NOT NULL,      -- EKLEME / GUNCELLEME / SILME
    kayit_id   INT,
    aciklama   TEXT,
    db_kullanici VARCHAR(60) NOT NULL DEFAULT CURRENT_USER,
    tarih      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- İndeksler (sık sorgulanan alanlar)
CREATE INDEX idx_film_baslik      ON film (lower(baslik));
CREATE INDEX idx_film_yil         ON film (yayin_yili);
CREATE INDEX idx_film_yonetmen    ON film (yonetmen_id);
CREATE INDEX idx_film_tur_tur     ON film_tur (tur_id);
CREATE INDEX idx_film_oyuncu_oy   ON film_oyuncu (oyuncu_id);
CREATE INDEX idx_degerlendirme_kl ON degerlendirme (kullanici_id);
