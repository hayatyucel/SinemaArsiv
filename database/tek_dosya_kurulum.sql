-- =====================================================================
--  SİNEMA ARŞİV YÖNETİM SİSTEMİ - TEK DOSYA KURULUM (pgAdmin için)
--  pgAdmin > sinema_arsiv > Query Tool > bu dosyayı açın > hiçbir satırı
--  seçmeden F5 (Execute) ile TAMAMINI bir kerede çalıştırın.
-- =====================================================================


-- >>>>>>>>>>>>>>>> 01_schema.sql <<<<<<<<<<<<<<<<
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


-- >>>>>>>>>>>>>>>> 02_procedures_functions.sql <<<<<<<<<<<<<<<<
-- =====================================================================
--  SİNEMA ARŞİV YÖNETİM SİSTEMİ - 02: STORED PROCEDURE ve FONKSİYONLAR
--  PROCEDURE -> CALL ile çağrılır (ekleme/güncelleme/silme işlemleri)
--  FUNCTION  -> SELECT ile çağrılır (giriş, arama ve rapor sorguları)
-- =====================================================================
SET search_path TO sinema;

-- ---------------------------------------------------------------------
-- Yardımcı: şifre hash (SHA-256, tuzlu)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_sifre_hash(p_sifre TEXT, p_tuz TEXT)
RETURNS CHAR(64) LANGUAGE sql IMMUTABLE AS $$
    SELECT encode(sha256(convert_to(p_tuz || p_sifre, 'UTF8')), 'hex');
$$;

CREATE OR REPLACE FUNCTION fn_yeni_tuz()
RETURNS CHAR(32) LANGUAGE sql VOLATILE AS $$
    SELECT md5(random()::text || clock_timestamp()::text);
$$;

-- =====================================================================
--  KULLANICI İŞLEMLERİ
-- =====================================================================

-- Giriş kontrolü: başarılıysa kullanıcı bilgilerini döner, son_giris günceller
CREATE OR REPLACE FUNCTION fn_giris(p_kullanici_adi TEXT, p_sifre TEXT)
RETURNS TABLE (kullanici_id INT, kullanici_adi VARCHAR, ad VARCHAR,
               soyad VARCHAR, email VARCHAR, rol_adi VARCHAR)
LANGUAGE plpgsql AS $$
DECLARE
    v_id INT;
BEGIN
    SELECT k.kullanici_id INTO v_id
      FROM kullanici k
     WHERE k.kullanici_adi = p_kullanici_adi
       AND k.aktif = TRUE
       AND k.sifre_hash = fn_sifre_hash(p_sifre, k.sifre_tuz);

    IF v_id IS NULL THEN
        RETURN;                       -- boş sonuç = hatalı giriş
    END IF;

    UPDATE kullanici SET son_giris = CURRENT_TIMESTAMP WHERE kullanici.kullanici_id = v_id;

    RETURN QUERY
    SELECT k.kullanici_id, k.kullanici_adi, k.ad, k.soyad, k.email, r.rol_adi
      FROM kullanici k JOIN rol r ON r.rol_id = k.rol_id
     WHERE k.kullanici_id = v_id;
END;
$$;

-- Yeni kullanıcı (kayıt ekranı ve yönetici paneli kullanır)
CREATE OR REPLACE PROCEDURE sp_kullanici_ekle(
    p_kullanici_adi TEXT, p_sifre TEXT, p_ad TEXT, p_soyad TEXT,
    p_email TEXT, p_rol_adi TEXT DEFAULT 'UYE')
LANGUAGE plpgsql AS $$
DECLARE
    v_tuz  CHAR(32) := fn_yeni_tuz();
    v_rol  SMALLINT;
BEGIN
    IF p_sifre IS NULL OR char_length(p_sifre) < 4 THEN
        RAISE EXCEPTION 'Şifre en az 4 karakter olmalıdır.';
    END IF;
    IF EXISTS (SELECT 1 FROM kullanici WHERE kullanici_adi = p_kullanici_adi) THEN
        RAISE EXCEPTION 'Bu kullanıcı adı zaten kullanılıyor: %', p_kullanici_adi;
    END IF;
    IF EXISTS (SELECT 1 FROM kullanici WHERE email = lower(trim(p_email))) THEN
        RAISE EXCEPTION 'Bu e-posta adresi zaten kayıtlı: %', p_email;
    END IF;

    SELECT rol_id INTO v_rol FROM rol WHERE rol_adi = p_rol_adi;
    IF v_rol IS NULL THEN
        RAISE EXCEPTION 'Geçersiz rol: %', p_rol_adi;
    END IF;

    INSERT INTO kullanici (kullanici_adi, sifre_hash, sifre_tuz, ad, soyad, email, rol_id)
    VALUES (p_kullanici_adi, fn_sifre_hash(p_sifre, v_tuz), v_tuz, p_ad, p_soyad, p_email, v_rol);
END;
$$;

-- Kullanıcı güncelleme (p_yeni_sifre NULL/boş ise şifre değişmez)
CREATE OR REPLACE PROCEDURE sp_kullanici_guncelle(
    p_kullanici_id INT, p_ad TEXT, p_soyad TEXT, p_email TEXT,
    p_rol_adi TEXT, p_aktif BOOLEAN, p_yeni_sifre TEXT DEFAULT NULL)
LANGUAGE plpgsql AS $$
DECLARE
    v_rol SMALLINT;
    v_tuz CHAR(32);
BEGIN
    SELECT rol_id INTO v_rol FROM rol WHERE rol_adi = p_rol_adi;
    IF v_rol IS NULL THEN
        RAISE EXCEPTION 'Geçersiz rol: %', p_rol_adi;
    END IF;

    UPDATE kullanici
       SET ad = p_ad, soyad = p_soyad, email = p_email, rol_id = v_rol, aktif = p_aktif
     WHERE kullanici_id = p_kullanici_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Kullanıcı bulunamadı (id=%)', p_kullanici_id;
    END IF;

    IF p_yeni_sifre IS NOT NULL AND p_yeni_sifre <> '' THEN
        IF char_length(p_yeni_sifre) < 4 THEN
            RAISE EXCEPTION 'Şifre en az 4 karakter olmalıdır.';
        END IF;
        v_tuz := fn_yeni_tuz();
        UPDATE kullanici
           SET sifre_tuz = v_tuz, sifre_hash = fn_sifre_hash(p_yeni_sifre, v_tuz)
         WHERE kullanici_id = p_kullanici_id;
    END IF;
END;
$$;

-- Kullanıcının kendi şifresini değiştirmesi (eski şifre doğrulanır)
CREATE OR REPLACE PROCEDURE sp_sifre_degistir(
    p_kullanici_id INT, p_eski_sifre TEXT, p_yeni_sifre TEXT)
LANGUAGE plpgsql AS $$
DECLARE
    v_tuz CHAR(32);
BEGIN
    IF NOT EXISTS (SELECT 1 FROM kullanici
                    WHERE kullanici_id = p_kullanici_id
                      AND sifre_hash = fn_sifre_hash(p_eski_sifre, sifre_tuz)) THEN
        RAISE EXCEPTION 'Mevcut şifre hatalı.';
    END IF;
    IF char_length(p_yeni_sifre) < 4 THEN
        RAISE EXCEPTION 'Yeni şifre en az 4 karakter olmalıdır.';
    END IF;
    v_tuz := fn_yeni_tuz();
    UPDATE kullanici SET sifre_tuz = v_tuz, sifre_hash = fn_sifre_hash(p_yeni_sifre, v_tuz)
     WHERE kullanici_id = p_kullanici_id;
END;
$$;

CREATE OR REPLACE PROCEDURE sp_kullanici_sil(p_kullanici_id INT)
LANGUAGE plpgsql AS $$
BEGIN
    DELETE FROM kullanici WHERE kullanici_id = p_kullanici_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Kullanıcı bulunamadı (id=%)', p_kullanici_id;
    END IF;
END;
$$;

-- =====================================================================
--  FİLM İŞLEMLERİ (film + türleri tek transaction içinde)
-- =====================================================================
CREATE OR REPLACE PROCEDURE sp_film_ekle(
    p_baslik TEXT, p_orijinal_baslik TEXT, p_yayin_yili INT, p_sure_dk INT,
    p_dil TEXT, p_ozet TEXT, p_yonetmen_id INT, p_sirket_id INT,
    p_turler INT[], INOUT p_film_id INT DEFAULT NULL)
LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO film (baslik, orijinal_baslik, yayin_yili, sure_dk, dil, ozet, yonetmen_id, sirket_id)
    VALUES (p_baslik, p_orijinal_baslik, p_yayin_yili, p_sure_dk, p_dil, p_ozet, p_yonetmen_id, p_sirket_id)
    RETURNING film_id INTO p_film_id;

    IF p_turler IS NOT NULL THEN
        INSERT INTO film_tur (film_id, tur_id)
        SELECT p_film_id, t FROM unnest(p_turler) AS t
        ON CONFLICT DO NOTHING;
    END IF;
END;
$$;

CREATE OR REPLACE PROCEDURE sp_film_guncelle(
    p_film_id INT, p_baslik TEXT, p_orijinal_baslik TEXT, p_yayin_yili INT,
    p_sure_dk INT, p_dil TEXT, p_ozet TEXT, p_yonetmen_id INT, p_sirket_id INT,
    p_turler INT[])
LANGUAGE plpgsql AS $$
BEGIN
    UPDATE film
       SET baslik = p_baslik, orijinal_baslik = p_orijinal_baslik,
           yayin_yili = p_yayin_yili, sure_dk = p_sure_dk, dil = p_dil,
           ozet = p_ozet, yonetmen_id = p_yonetmen_id, sirket_id = p_sirket_id
     WHERE film_id = p_film_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Film bulunamadı (id=%)', p_film_id;
    END IF;

    DELETE FROM film_tur WHERE film_id = p_film_id;
    IF p_turler IS NOT NULL THEN
        INSERT INTO film_tur (film_id, tur_id)
        SELECT p_film_id, t FROM unnest(p_turler) AS t
        ON CONFLICT DO NOTHING;
    END IF;
END;
$$;

CREATE OR REPLACE PROCEDURE sp_film_sil(p_film_id INT)
LANGUAGE plpgsql AS $$
BEGIN
    DELETE FROM film WHERE film_id = p_film_id;   -- film_tur, film_oyuncu, degerlendirme CASCADE
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Film bulunamadı (id=%)', p_film_id;
    END IF;
END;
$$;

-- Filme oyuncu ekle / karakter bilgisini güncelle (UPSERT)
CREATE OR REPLACE PROCEDURE sp_film_oyuncu_kaydet(
    p_film_id INT, p_oyuncu_id INT, p_karakter TEXT, p_rol_tipi TEXT)
LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO film_oyuncu (film_id, oyuncu_id, karakter_adi, rol_tipi)
    VALUES (p_film_id, p_oyuncu_id, p_karakter, COALESCE(p_rol_tipi, 'Yardımcı'))
    ON CONFLICT (film_id, oyuncu_id)
    DO UPDATE SET karakter_adi = EXCLUDED.karakter_adi, rol_tipi = EXCLUDED.rol_tipi;
END;
$$;

CREATE OR REPLACE PROCEDURE sp_film_oyuncu_cikar(p_film_id INT, p_oyuncu_id INT)
LANGUAGE plpgsql AS $$
BEGIN
    DELETE FROM film_oyuncu WHERE film_id = p_film_id AND oyuncu_id = p_oyuncu_id;
END;
$$;

-- =====================================================================
--  DEĞERLENDİRME İŞLEMLERİ
-- =====================================================================
-- Kullanıcı daha önce puan verdiyse günceller, vermediyse ekler
CREATE OR REPLACE PROCEDURE sp_degerlendirme_kaydet(
    p_film_id INT, p_kullanici_id INT, p_puan INT, p_yorum TEXT)
LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO degerlendirme (film_id, kullanici_id, puan, yorum)
    VALUES (p_film_id, p_kullanici_id, p_puan, NULLIF(trim(p_yorum), ''))
    ON CONFLICT (film_id, kullanici_id)
    DO UPDATE SET puan = EXCLUDED.puan, yorum = EXCLUDED.yorum, tarih = CURRENT_TIMESTAMP;
END;
$$;

-- Silme: sahibi veya yönetici silebilir
CREATE OR REPLACE PROCEDURE sp_degerlendirme_sil(p_degerlendirme_id INT, p_istekte_bulunan_id INT)
LANGUAGE plpgsql AS $$
DECLARE
    v_sahip INT;
    v_rol   VARCHAR;
BEGIN
    SELECT kullanici_id INTO v_sahip FROM degerlendirme WHERE degerlendirme_id = p_degerlendirme_id;
    IF v_sahip IS NULL THEN
        RAISE EXCEPTION 'Değerlendirme bulunamadı.';
    END IF;
    SELECT r.rol_adi INTO v_rol FROM kullanici k JOIN rol r USING (rol_id)
     WHERE k.kullanici_id = p_istekte_bulunan_id;
    IF v_sahip <> p_istekte_bulunan_id AND COALESCE(v_rol,'') <> 'YONETICI' THEN
        RAISE EXCEPTION 'Bu değerlendirmeyi silme yetkiniz yok.';
    END IF;
    DELETE FROM degerlendirme WHERE degerlendirme_id = p_degerlendirme_id;
END;
$$;

-- =====================================================================
--  SORGULAR / RAPORLAR (FUNCTION)
-- =====================================================================

-- Gelişmiş film arama (NULL parametre = filtre yok)
CREATE OR REPLACE FUNCTION fn_film_ara(
    p_metin TEXT DEFAULT NULL, p_tur_id INT DEFAULT NULL,
    p_yil_min INT DEFAULT NULL, p_yil_max INT DEFAULT NULL,
    p_min_puan NUMERIC DEFAULT NULL)
RETURNS TABLE (film_id INT, baslik VARCHAR, yayin_yili SMALLINT, sure_dk SMALLINT,
               yonetmen TEXT, sirket VARCHAR, turler TEXT,
               ortalama_puan NUMERIC, degerlendirme_sayisi INT)
LANGUAGE sql STABLE AS $$
    SELECT f.film_id, f.baslik, f.yayin_yili, f.sure_dk,
           y.ad || ' ' || y.soyad,
           s.sirket_adi,
           (SELECT string_agg(t.tur_adi, ', ' ORDER BY t.tur_adi)
              FROM film_tur ft JOIN tur t ON t.tur_id = ft.tur_id
             WHERE ft.film_id = f.film_id),
           f.ortalama_puan, f.degerlendirme_sayisi
      FROM film f
      LEFT JOIN yonetmen y      ON y.yonetmen_id = f.yonetmen_id
      LEFT JOIN yapim_sirketi s ON s.sirket_id = f.sirket_id
     WHERE (p_metin IS NULL OR p_metin = ''
            OR f.baslik ILIKE '%' || p_metin || '%'
            OR f.orijinal_baslik ILIKE '%' || p_metin || '%'
            OR (y.ad || ' ' || y.soyad) ILIKE '%' || p_metin || '%'
            OR EXISTS (SELECT 1 FROM film_oyuncu fo JOIN oyuncu o ON o.oyuncu_id = fo.oyuncu_id
                        WHERE fo.film_id = f.film_id
                          AND (o.ad || ' ' || o.soyad) ILIKE '%' || p_metin || '%'))
       AND (p_tur_id  IS NULL OR EXISTS (SELECT 1 FROM film_tur ft
                                          WHERE ft.film_id = f.film_id AND ft.tur_id = p_tur_id))
       AND (p_yil_min IS NULL OR f.yayin_yili >= p_yil_min)
       AND (p_yil_max IS NULL OR f.yayin_yili <= p_yil_max)
       AND (p_min_puan IS NULL OR f.ortalama_puan >= p_min_puan)
     ORDER BY f.baslik;
$$;

-- En yüksek puanlı filmler (en az p_min_oy değerlendirme almış)
CREATE OR REPLACE FUNCTION fn_en_iyi_filmler(p_limit INT DEFAULT 10, p_min_oy INT DEFAULT 1)
RETURNS TABLE (sira BIGINT, baslik VARCHAR, yayin_yili SMALLINT, yonetmen TEXT,
               ortalama_puan NUMERIC, degerlendirme_sayisi INT)
LANGUAGE sql STABLE AS $$
    SELECT RANK() OVER (ORDER BY f.ortalama_puan DESC, f.degerlendirme_sayisi DESC),
           f.baslik, f.yayin_yili, y.ad || ' ' || y.soyad,
           f.ortalama_puan, f.degerlendirme_sayisi
      FROM film f LEFT JOIN yonetmen y ON y.yonetmen_id = f.yonetmen_id
     WHERE f.degerlendirme_sayisi >= p_min_oy
     ORDER BY f.ortalama_puan DESC, f.degerlendirme_sayisi DESC
     LIMIT p_limit;
$$;

-- Yönetmen istatistikleri
CREATE OR REPLACE FUNCTION fn_yonetmen_istatistik()
RETURNS TABLE (yonetmen TEXT, ulke VARCHAR, film_sayisi BIGINT,
               ilk_film SMALLINT, son_film SMALLINT, ortalama_puan NUMERIC)
LANGUAGE sql STABLE AS $$
    SELECT y.ad || ' ' || y.soyad, u.ulke_adi, COUNT(f.film_id),
           MIN(f.yayin_yili), MAX(f.yayin_yili),
           ROUND(AVG(NULLIF(f.ortalama_puan, 0)), 2)
      FROM yonetmen y
      LEFT JOIN ulke u ON u.ulke_id = y.ulke_id
      LEFT JOIN film f ON f.yonetmen_id = y.yonetmen_id
     GROUP BY y.yonetmen_id, y.ad, y.soyad, u.ulke_adi
     ORDER BY COUNT(f.film_id) DESC, 1;
$$;

-- Türlere göre film sayısı ve ortalama puan
CREATE OR REPLACE FUNCTION fn_tur_istatistik()
RETURNS TABLE (tur_adi VARCHAR, film_sayisi BIGINT, ortalama_puan NUMERIC, toplam_degerlendirme BIGINT)
LANGUAGE sql STABLE AS $$
    SELECT t.tur_adi, COUNT(f.film_id),
           ROUND(AVG(NULLIF(f.ortalama_puan, 0)), 2),
           COALESCE(SUM(f.degerlendirme_sayisi), 0)
      FROM tur t
      LEFT JOIN film_tur ft ON ft.tur_id = t.tur_id
      LEFT JOIN film f      ON f.film_id = ft.film_id
     GROUP BY t.tur_id, t.tur_adi
     ORDER BY COUNT(f.film_id) DESC, t.tur_adi;
$$;

-- Yapım şirketi istatistikleri
CREATE OR REPLACE FUNCTION fn_sirket_istatistik()
RETURNS TABLE (sirket_adi VARCHAR, ulke VARCHAR, film_sayisi BIGINT, ortalama_puan NUMERIC)
LANGUAGE sql STABLE AS $$
    SELECT s.sirket_adi, u.ulke_adi, COUNT(f.film_id),
           ROUND(AVG(NULLIF(f.ortalama_puan, 0)), 2)
      FROM yapim_sirketi s
      LEFT JOIN ulke u ON u.ulke_id = s.ulke_id
      LEFT JOIN film f ON f.sirket_id = s.sirket_id
     GROUP BY s.sirket_id, s.sirket_adi, u.ulke_adi
     ORDER BY COUNT(f.film_id) DESC, s.sirket_adi;
$$;

-- Oyuncunun filmografisi
CREATE OR REPLACE FUNCTION fn_oyuncu_filmografi(p_oyuncu_id INT)
RETURNS TABLE (baslik VARCHAR, yayin_yili SMALLINT, karakter_adi VARCHAR,
               rol_tipi VARCHAR, yonetmen TEXT, ortalama_puan NUMERIC)
LANGUAGE sql STABLE AS $$
    SELECT f.baslik, f.yayin_yili, fo.karakter_adi, fo.rol_tipi,
           y.ad || ' ' || y.soyad, f.ortalama_puan
      FROM film_oyuncu fo
      JOIN film f          ON f.film_id = fo.film_id
      LEFT JOIN yonetmen y ON y.yonetmen_id = f.yonetmen_id
     WHERE fo.oyuncu_id = p_oyuncu_id
     ORDER BY f.yayin_yili DESC;
$$;

-- En aktif kullanıcılar
CREATE OR REPLACE FUNCTION fn_en_aktif_kullanicilar(p_limit INT DEFAULT 10)
RETURNS TABLE (kullanici_adi VARCHAR, ad_soyad TEXT, degerlendirme_sayisi BIGINT,
               verdigi_ort_puan NUMERIC, son_degerlendirme TIMESTAMP)
LANGUAGE sql STABLE AS $$
    SELECT k.kullanici_adi, k.ad || ' ' || k.soyad, COUNT(d.degerlendirme_id),
           ROUND(AVG(d.puan), 2), MAX(d.tarih)
      FROM kullanici k
      JOIN degerlendirme d ON d.kullanici_id = k.kullanici_id
     GROUP BY k.kullanici_id, k.kullanici_adi, k.ad, k.soyad
     ORDER BY COUNT(d.degerlendirme_id) DESC, MAX(d.tarih) DESC
     LIMIT p_limit;
$$;

-- On yıllara göre film dağılımı
CREATE OR REPLACE FUNCTION fn_donem_istatistik()
RETURNS TABLE (donem TEXT, film_sayisi BIGINT, ortalama_puan NUMERIC, ortalama_sure NUMERIC)
LANGUAGE sql STABLE AS $$
    SELECT ((yayin_yili / 10) * 10)::text || '''ler',
           COUNT(*), ROUND(AVG(NULLIF(ortalama_puan, 0)), 2), ROUND(AVG(sure_dk), 0)
      FROM film
     GROUP BY (yayin_yili / 10)
     ORDER BY (yayin_yili / 10);
$$;

-- Genel özet (yönetici ana ekranındaki kartlar için)
CREATE OR REPLACE FUNCTION fn_genel_ozet()
RETURNS TABLE (film_sayisi BIGINT, yonetmen_sayisi BIGINT, oyuncu_sayisi BIGINT,
               kullanici_sayisi BIGINT, degerlendirme_sayisi BIGINT, ortalama_puan NUMERIC)
LANGUAGE sql STABLE AS $$
    SELECT (SELECT COUNT(*) FROM film),
           (SELECT COUNT(*) FROM yonetmen),
           (SELECT COUNT(*) FROM oyuncu),
           (SELECT COUNT(*) FROM kullanici),
           (SELECT COUNT(*) FROM degerlendirme),
           (SELECT ROUND(AVG(puan), 2) FROM degerlendirme);
$$;

-- ---------------------------------------------------------------------
-- Görünüm: film detay (arayüzdeki film detay ekranı kullanır)
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_film_detay AS
SELECT f.film_id, f.baslik, f.orijinal_baslik, f.yayin_yili, f.sure_dk, f.dil, f.ozet,
       f.yonetmen_id, y.ad || ' ' || y.soyad AS yonetmen,
       f.sirket_id, s.sirket_adi,
       (SELECT string_agg(t.tur_adi, ', ' ORDER BY t.tur_adi)
          FROM film_tur ft JOIN tur t ON t.tur_id = ft.tur_id
         WHERE ft.film_id = f.film_id) AS turler,
       f.ortalama_puan, f.degerlendirme_sayisi
  FROM film f
  LEFT JOIN yonetmen y      ON y.yonetmen_id = f.yonetmen_id
  LEFT JOIN yapim_sirketi s ON s.sirket_id = f.sirket_id;


-- >>>>>>>>>>>>>>>> 03_triggers.sql <<<<<<<<<<<<<<<<
-- =====================================================================
--  SİNEMA ARŞİV YÖNETİM SİSTEMİ - 03: TRIGGER'LAR
-- =====================================================================
SET search_path TO sinema;

-- ---------------------------------------------------------------------
-- 1) Değerlendirme eklendiğinde/güncellendiğinde/silindiğinde filmin
--    ortalama puanını ve değerlendirme sayısını yeniden hesapla
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION trgf_film_puan_guncelle()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
DECLARE
    v_film INT;
BEGIN
    FOR v_film IN
        SELECT DISTINCT x FROM unnest(ARRAY[
            CASE WHEN TG_OP IN ('INSERT','UPDATE') THEN NEW.film_id END,
            CASE WHEN TG_OP IN ('UPDATE','DELETE') THEN OLD.film_id END]) AS x
        WHERE x IS NOT NULL
    LOOP
        UPDATE film f
           SET ortalama_puan = COALESCE((SELECT ROUND(AVG(puan), 2) FROM degerlendirme d WHERE d.film_id = v_film), 0),
               degerlendirme_sayisi = (SELECT COUNT(*) FROM degerlendirme d WHERE d.film_id = v_film)
         WHERE f.film_id = v_film;
    END LOOP;
    RETURN NULL;
END;
$$;

CREATE TRIGGER trg_degerlendirme_puan
AFTER INSERT OR UPDATE OF puan, film_id OR DELETE ON degerlendirme
FOR EACH ROW EXECUTE FUNCTION trgf_film_puan_guncelle();

-- ---------------------------------------------------------------------
-- 2) Film veri kontrolü: başlık temizleme, yıl doğrulama,
--    güncelleme tarihi, türetilmiş puan alanlarının elle değiştirilmesini engelleme
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION trgf_film_kontrol()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
    NEW.baslik := trim(NEW.baslik);
    IF NEW.baslik = '' THEN
        RAISE EXCEPTION 'Film başlığı boş olamaz.';
    END IF;
    IF NEW.yayin_yili < 1888 OR NEW.yayin_yili > EXTRACT(YEAR FROM CURRENT_DATE) + 5 THEN
        RAISE EXCEPTION 'Geçersiz yayın yılı: % (1888 ile % arasında olmalı)',
              NEW.yayin_yili, EXTRACT(YEAR FROM CURRENT_DATE)::INT + 5;
    END IF;

    IF TG_OP = 'INSERT' THEN
        NEW.ortalama_puan := 0;
        NEW.degerlendirme_sayisi := 0;
    ELSE
        NEW.guncellenme_tarihi := CURRENT_TIMESTAMP;
        -- puan alanları yalnızca trgf_film_puan_guncelle tarafından değişebilir
        IF pg_trigger_depth() = 1 THEN
            NEW.ortalama_puan := OLD.ortalama_puan;
            NEW.degerlendirme_sayisi := OLD.degerlendirme_sayisi;
        END IF;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_film_kontrol
BEFORE INSERT OR UPDATE ON film
FOR EACH ROW EXECUTE FUNCTION trgf_film_kontrol();

-- ---------------------------------------------------------------------
-- 3) Kullanıcı kontrolü: e-posta küçük harfe, e-posta formatı,
--    son aktif yöneticinin pasifleştirilmesini / rolünün düşürülmesini engelle
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION trgf_kullanici_kontrol()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
DECLARE
    v_yonetici_rol SMALLINT;
BEGIN
    NEW.email := lower(trim(NEW.email));
    NEW.kullanici_adi := trim(NEW.kullanici_adi);
    IF NEW.email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' THEN
        RAISE EXCEPTION 'Geçersiz e-posta adresi: %', NEW.email;
    END IF;

    IF TG_OP = 'UPDATE' THEN
        SELECT rol_id INTO v_yonetici_rol FROM rol WHERE rol_adi = 'YONETICI';
        IF OLD.rol_id = v_yonetici_rol AND OLD.aktif
           AND (NEW.rol_id <> v_yonetici_rol OR NOT NEW.aktif)
           AND (SELECT COUNT(*) FROM kullanici
                 WHERE rol_id = v_yonetici_rol AND aktif AND kullanici_id <> OLD.kullanici_id) = 0 THEN
            RAISE EXCEPTION 'Sistemdeki son aktif yöneticinin rolü değiştirilemez veya pasifleştirilemez.';
        END IF;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_kullanici_kontrol
BEFORE INSERT OR UPDATE ON kullanici
FOR EACH ROW EXECUTE FUNCTION trgf_kullanici_kontrol();

-- Son yönetici silinemez
CREATE OR REPLACE FUNCTION trgf_kullanici_silme_kontrol()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
DECLARE
    v_yonetici_rol SMALLINT;
BEGIN
    SELECT rol_id INTO v_yonetici_rol FROM rol WHERE rol_adi = 'YONETICI';
    IF OLD.rol_id = v_yonetici_rol
       AND (SELECT COUNT(*) FROM kullanici
             WHERE rol_id = v_yonetici_rol AND aktif AND kullanici_id <> OLD.kullanici_id) = 0 THEN
        RAISE EXCEPTION 'Sistemdeki son yönetici silinemez.';
    END IF;
    RETURN OLD;
END;
$$;

CREATE TRIGGER trg_kullanici_silme_kontrol
BEFORE DELETE ON kullanici
FOR EACH ROW EXECUTE FUNCTION trgf_kullanici_silme_kontrol();

-- ---------------------------------------------------------------------
-- 4) Filmi olan yönetmen silinmek istendiğinde anlaşılır hata mesajı
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION trgf_yonetmen_silme_kontrol()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
DECLARE
    v_adet INT;
BEGIN
    SELECT COUNT(*) INTO v_adet FROM film WHERE yonetmen_id = OLD.yonetmen_id;
    IF v_adet > 0 THEN
        RAISE EXCEPTION '% % silinemez: arşivde bu yönetmene ait % film var.',
              OLD.ad, OLD.soyad, v_adet;
    END IF;
    RETURN OLD;
END;
$$;

CREATE TRIGGER trg_yonetmen_silme_kontrol
BEFORE DELETE ON yonetmen
FOR EACH ROW EXECUTE FUNCTION trgf_yonetmen_silme_kontrol();

-- ---------------------------------------------------------------------
-- 5) İşlem günlüğü (audit log) - genel amaçlı trigger fonksiyonu
--    TG_ARGV[0] = birincil anahtar sütun adı, TG_ARGV[1] = açıklama sütunu
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION trgf_islem_log()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
DECLARE
    v_kayit JSONB;
    v_islem VARCHAR(10);
BEGIN
    IF TG_OP = 'DELETE' THEN
        v_kayit := to_jsonb(OLD); v_islem := 'SILME';
    ELSIF TG_OP = 'UPDATE' THEN
        v_kayit := to_jsonb(NEW); v_islem := 'GUNCELLEME';
    ELSE
        v_kayit := to_jsonb(NEW); v_islem := 'EKLEME';
    END IF;

    INSERT INTO islem_log (tablo_adi, islem, kayit_id, aciklama)
    VALUES (TG_TABLE_NAME, v_islem,
            (v_kayit ->> TG_ARGV[0])::INT,
            v_kayit ->> TG_ARGV[1]);
    RETURN NULL;
END;
$$;

CREATE TRIGGER trg_log_film          AFTER INSERT OR UPDATE OR DELETE ON film
    FOR EACH ROW WHEN (pg_trigger_depth() < 1) EXECUTE FUNCTION trgf_islem_log('film_id', 'baslik');  -- puan trigger'ının güncellemeleri loglanmaz
CREATE TRIGGER trg_log_yonetmen      AFTER INSERT OR UPDATE OR DELETE ON yonetmen
    FOR EACH ROW EXECUTE FUNCTION trgf_islem_log('yonetmen_id', 'soyad');
CREATE TRIGGER trg_log_oyuncu        AFTER INSERT OR UPDATE OR DELETE ON oyuncu
    FOR EACH ROW EXECUTE FUNCTION trgf_islem_log('oyuncu_id', 'soyad');
CREATE TRIGGER trg_log_tur           AFTER INSERT OR UPDATE OR DELETE ON tur
    FOR EACH ROW EXECUTE FUNCTION trgf_islem_log('tur_id', 'tur_adi');
CREATE TRIGGER trg_log_sirket        AFTER INSERT OR UPDATE OR DELETE ON yapim_sirketi
    FOR EACH ROW EXECUTE FUNCTION trgf_islem_log('sirket_id', 'sirket_adi');
CREATE TRIGGER trg_log_kullanici     AFTER INSERT OR DELETE OR UPDATE OF ad, soyad, email, rol_id, aktif, sifre_hash ON kullanici
    FOR EACH ROW EXECUTE FUNCTION trgf_islem_log('kullanici_id', 'kullanici_adi');
CREATE TRIGGER trg_log_degerlendirme AFTER INSERT OR UPDATE OR DELETE ON degerlendirme
    FOR EACH ROW EXECUTE FUNCTION trgf_islem_log('degerlendirme_id', 'puan');


-- >>>>>>>>>>>>>>>> 04_seed_data.sql <<<<<<<<<<<<<<<<
-- =====================================================================
--  SİNEMA ARŞİV YÖNETİM SİSTEMİ - 04: ÖRNEK VERİLER
-- =====================================================================
SET search_path TO sinema;

INSERT INTO rol (rol_adi, aciklama) VALUES
 ('YONETICI', 'Tüm kayıtları ekleyebilir, güncelleyebilir, silebilir; raporları görür'),
 ('UYE',      'Filmleri arar, inceler, puan verir ve yorum yazar');

-- Kullanıcılar (şifreler procedure içinde tuzlanıp hash''lenir)
CALL sp_kullanici_ekle('admin',  'admin123', 'Sistem', 'Yöneticisi', 'admin@sinemaarsiv.com', 'YONETICI');
CALL sp_kullanici_ekle('editor', 'editor123','Elif',   'Kara',       'elif@sinemaarsiv.com',  'YONETICI');
CALL sp_kullanici_ekle('ahmet',  'uye123',   'Ahmet',  'Yılmaz',     'ahmet@mail.com',        'UYE');
CALL sp_kullanici_ekle('zeynep', 'uye123',   'Zeynep', 'Demir',      'zeynep@mail.com',       'UYE');
CALL sp_kullanici_ekle('mehmet', 'uye123',   'Mehmet', 'Çelik',      'mehmet@mail.com',       'UYE');
CALL sp_kullanici_ekle('ayse',   'uye123',   'Ayşe',   'Şahin',      'ayse@mail.com',         'UYE');

INSERT INTO ulke (ulke_adi) VALUES
 ('ABD'), ('Türkiye'), ('İngiltere'), ('Fransa'), ('İtalya'), ('Japonya'),
 ('Güney Kore'), ('Yeni Zelanda'), ('Kanada'), ('Almanya'), ('İspanya'), ('Avustralya');

INSERT INTO tur (tur_adi, aciklama) VALUES
 ('Dram', 'Karakter odaklı, duygusal anlatı'),
 ('Suç', 'Suç dünyası ve soruşturma'),
 ('Bilim Kurgu', 'Bilimsel ve fütüristik kurgu'),
 ('Gerilim', 'Gerilim ve heyecan'),
 ('Aksiyon', 'Yüksek tempolu sahneler'),
 ('Fantastik', 'Büyü ve hayal ürünü dünyalar'),
 ('Macera', 'Yolculuk ve keşif'),
 ('Komedi', 'Mizah ağırlıklı'),
 ('Animasyon', 'Canlandırma filmleri'),
 ('Romantik', 'Aşk hikâyeleri'),
 ('Tarih', 'Tarihî olaylar ve dönem filmleri'),
 ('Gizem', 'Çözülmesi gereken sırlar');

INSERT INTO yonetmen (ad, soyad, dogum_tarihi, ulke_id, biyografi) VALUES
 ('Christopher', 'Nolan',     '1970-07-30', (SELECT ulke_id FROM ulke WHERE ulke_adi='İngiltere'), 'Karmaşık zaman yapıları ve büyük ölçekli yapımlarıyla bilinir.'),
 ('Nuri Bilge', 'Ceylan',     '1959-01-26', (SELECT ulke_id FROM ulke WHERE ulke_adi='Türkiye'),   'Cannes Altın Palmiye ödüllü yönetmen.'),
 ('Francis Ford','Coppola',   '1939-04-07', (SELECT ulke_id FROM ulke WHERE ulke_adi='ABD'),       'Baba üçlemesinin yönetmeni.'),
 ('Quentin',    'Tarantino',  '1963-03-27', (SELECT ulke_id FROM ulke WHERE ulke_adi='ABD'),       'Doğrusal olmayan anlatı ve keskin diyaloglar.'),
 ('Hayao',      'Miyazaki',   '1941-01-05', (SELECT ulke_id FROM ulke WHERE ulke_adi='Japonya'),   'Studio Ghibli kurucularından.'),
 ('Bong',       'Joon-ho',    '1969-09-14', (SELECT ulke_id FROM ulke WHERE ulke_adi='Güney Kore'),'Parazit ile Oscar kazandı.'),
 ('Peter',      'Jackson',    '1961-10-31', (SELECT ulke_id FROM ulke WHERE ulke_adi='Yeni Zelanda'),'Yüzüklerin Efendisi üçlemesi.'),
 ('Denis',      'Villeneuve', '1967-10-03', (SELECT ulke_id FROM ulke WHERE ulke_adi='Kanada'),    'Bilim kurgu türündeki çalışmalarıyla tanınır.'),
 ('Martin',     'Scorsese',   '1942-11-17', (SELECT ulke_id FROM ulke WHERE ulke_adi='ABD'),       'Suç filmlerinin ustası.'),
 ('Cem',        'Yılmaz',     '1973-04-23', (SELECT ulke_id FROM ulke WHERE ulke_adi='Türkiye'),   'Komedyen, oyuncu ve yönetmen.');

INSERT INTO yapim_sirketi (sirket_adi, kurulus_yili, ulke_id, web_sitesi) VALUES
 ('Warner Bros.',        1923, (SELECT ulke_id FROM ulke WHERE ulke_adi='ABD'),     'warnerbros.com'),
 ('Paramount Pictures',  1912, (SELECT ulke_id FROM ulke WHERE ulke_adi='ABD'),     'paramount.com'),
 ('Miramax',             1979, (SELECT ulke_id FROM ulke WHERE ulke_adi='ABD'),     'miramax.com'),
 ('Studio Ghibli',       1985, (SELECT ulke_id FROM ulke WHERE ulke_adi='Japonya'), 'ghibli.jp'),
 ('Barunson E&A',        1993, (SELECT ulke_id FROM ulke WHERE ulke_adi='Güney Kore'), NULL),
 ('New Line Cinema',     1967, (SELECT ulke_id FROM ulke WHERE ulke_adi='ABD'),     'newline.com'),
 ('Legendary Pictures',  2000, (SELECT ulke_id FROM ulke WHERE ulke_adi='ABD'),     'legendary.com'),
 ('Zeyno Film',          1998, (SELECT ulke_id FROM ulke WHERE ulke_adi='Türkiye'), NULL),
 ('CMYLMZ Fikirsanat',   2006, (SELECT ulke_id FROM ulke WHERE ulke_adi='Türkiye'), NULL);

INSERT INTO oyuncu (ad, soyad, dogum_tarihi, cinsiyet, ulke_id) VALUES
 ('Leonardo',   'DiCaprio',  '1974-11-11', 'E', (SELECT ulke_id FROM ulke WHERE ulke_adi='ABD')),
 ('Christian',  'Bale',      '1974-01-30', 'E', (SELECT ulke_id FROM ulke WHERE ulke_adi='İngiltere')),
 ('Heath',      'Ledger',    '1979-04-04', 'E', (SELECT ulke_id FROM ulke WHERE ulke_adi='Avustralya')),
 ('Matthew',    'McConaughey','1969-11-04','E', (SELECT ulke_id FROM ulke WHERE ulke_adi='ABD')),
 ('Anne',       'Hathaway',  '1982-11-12', 'K', (SELECT ulke_id FROM ulke WHERE ulke_adi='ABD')),
 ('Marlon',     'Brando',    '1924-04-03', 'E', (SELECT ulke_id FROM ulke WHERE ulke_adi='ABD')),
 ('Al',         'Pacino',    '1940-04-25', 'E', (SELECT ulke_id FROM ulke WHERE ulke_adi='ABD')),
 ('John',       'Travolta',  '1954-02-18', 'E', (SELECT ulke_id FROM ulke WHERE ulke_adi='ABD')),
 ('Uma',        'Thurman',   '1970-04-29', 'K', (SELECT ulke_id FROM ulke WHERE ulke_adi='ABD')),
 ('Samuel L.',  'Jackson',   '1948-12-21', 'E', (SELECT ulke_id FROM ulke WHERE ulke_adi='ABD')),
 ('Song',       'Kang-ho',   '1967-01-17', 'E', (SELECT ulke_id FROM ulke WHERE ulke_adi='Güney Kore')),
 ('Elijah',     'Wood',      '1981-01-28', 'E', (SELECT ulke_id FROM ulke WHERE ulke_adi='ABD')),
 ('Ian',        'McKellen',  '1939-05-25', 'E', (SELECT ulke_id FROM ulke WHERE ulke_adi='İngiltere')),
 ('Timothée',   'Chalamet',  '1995-12-27', 'E', (SELECT ulke_id FROM ulke WHERE ulke_adi='ABD')),
 ('Zendaya',    'Coleman',   '1996-09-01', 'K', (SELECT ulke_id FROM ulke WHERE ulke_adi='ABD')),
 ('Robert',     'De Niro',   '1943-08-17', 'E', (SELECT ulke_id FROM ulke WHERE ulke_adi='ABD')),
 ('Haluk',      'Bilginer',  '1954-06-05', 'E', (SELECT ulke_id FROM ulke WHERE ulke_adi='Türkiye')),
 ('Melisa',     'Sözen',     '1985-05-30', 'K', (SELECT ulke_id FROM ulke WHERE ulke_adi='Türkiye')),
 ('Muhammet',   'Uzuner',    '1970-01-01', 'E', (SELECT ulke_id FROM ulke WHERE ulke_adi='Türkiye')),
 ('Cem',        'Yılmaz',    '1973-04-23', 'E', (SELECT ulke_id FROM ulke WHERE ulke_adi='Türkiye')),
 ('Joseph',     'Gordon-Levitt','1981-02-17','E',(SELECT ulke_id FROM ulke WHERE ulke_adi='ABD'));

-- CALL argümanlarında alt sorgu kullanılamadığı için geçici yardımcı fonksiyonlar
CREATE FUNCTION pg_temp.yid(p TEXT) RETURNS INT LANGUAGE sql AS $f$ SELECT yonetmen_id FROM sinema.yonetmen WHERE soyad = p $f$;
CREATE FUNCTION pg_temp.sid(p TEXT) RETURNS INT LANGUAGE sql AS $f$ SELECT sirket_id FROM sinema.yapim_sirketi WHERE sirket_adi = p $f$;
CREATE FUNCTION pg_temp.oid_(p TEXT) RETURNS INT LANGUAGE sql AS $f$ SELECT oyuncu_id FROM sinema.oyuncu WHERE soyad = p $f$;
CREATE FUNCTION pg_temp.oid2(a TEXT, p TEXT) RETURNS INT LANGUAGE sql AS $f$ SELECT oyuncu_id FROM sinema.oyuncu WHERE ad = a AND soyad = p $f$;
CREATE FUNCTION pg_temp.turler(VARIADIC p TEXT[]) RETURNS INT[] LANGUAGE sql AS $f$ SELECT ARRAY(SELECT tur_id FROM sinema.tur WHERE tur_adi = ANY(p)) $f$;
CREATE FUNCTION pg_temp.fid(p TEXT) RETURNS INT LANGUAGE sql AS $f$ SELECT film_id FROM sinema.film WHERE baslik = p $f$;
CREATE FUNCTION pg_temp.kid(p TEXT) RETURNS INT LANGUAGE sql AS $f$ SELECT kullanici_id FROM sinema.kullanici WHERE kullanici_adi = p $f$;

-- Filmler: procedure ile (türler dizi olarak verilir)
DO $$
DECLARE
    fid INT;
BEGIN
    CALL sp_film_ekle('Başlangıç', 'Inception', 2010, 148, 'İngilizce',
        'Rüyalara sızarak bilgi çalan bir hırsız, tersine bir görev üstlenir: bir fikri zihne yerleştirmek.',
        pg_temp.yid('Nolan'),
        pg_temp.sid('Warner Bros.'),
        pg_temp.turler('Bilim Kurgu','Aksiyon','Gerilim'), fid);
    CALL sp_film_oyuncu_kaydet(fid, pg_temp.oid_('DiCaprio'), 'Dom Cobb', 'Başrol');
    CALL sp_film_oyuncu_kaydet(fid, pg_temp.oid_('Gordon-Levitt'), 'Arthur', 'Yardımcı');

    CALL sp_film_ekle('Kara Şövalye', 'The Dark Knight', 2008, 152, 'İngilizce',
        'Batman, Gotham''ı kaosa sürüklemek isteyen Joker ile karşı karşıya gelir.',
        pg_temp.yid('Nolan'),
        pg_temp.sid('Warner Bros.'),
        pg_temp.turler('Aksiyon','Suç','Dram'), fid);
    CALL sp_film_oyuncu_kaydet(fid, pg_temp.oid_('Bale'), 'Bruce Wayne / Batman', 'Başrol');
    CALL sp_film_oyuncu_kaydet(fid, pg_temp.oid_('Ledger'), 'Joker', 'Başrol');

    CALL sp_film_ekle('Yıldızlararası', 'Interstellar', 2014, 169, 'İngilizce',
        'Dünya''nın sonu yaklaşırken bir grup astronot insanlık için yeni bir yuva arar.',
        pg_temp.yid('Nolan'),
        pg_temp.sid('Paramount Pictures'),
        pg_temp.turler('Bilim Kurgu','Dram','Macera'), fid);
    CALL sp_film_oyuncu_kaydet(fid, pg_temp.oid_('McConaughey'), 'Cooper', 'Başrol');
    CALL sp_film_oyuncu_kaydet(fid, pg_temp.oid_('Hathaway'), 'Brand', 'Başrol');

    CALL sp_film_ekle('Kış Uykusu', 'Kış Uykusu', 2014, 196, 'Türkçe',
        'Kapadokya''da otel işleten emekli bir tiyatro oyuncusunun iç dünyası.',
        pg_temp.yid('Ceylan'),
        pg_temp.sid('Zeyno Film'),
        pg_temp.turler('Dram'), fid);
    CALL sp_film_oyuncu_kaydet(fid, pg_temp.oid_('Bilginer'), 'Aydın', 'Başrol');
    CALL sp_film_oyuncu_kaydet(fid, pg_temp.oid_('Sözen'), 'Nihal', 'Başrol');

    CALL sp_film_ekle('Bir Zamanlar Anadolu''da', 'Bir Zamanlar Anadolu''da', 2011, 157, 'Türkçe',
        'Bir cinayet zanlısıyla cesedi aramak için bozkırda geçen uzun bir gece.',
        pg_temp.yid('Ceylan'),
        pg_temp.sid('Zeyno Film'),
        pg_temp.turler('Dram','Suç'), fid);
    CALL sp_film_oyuncu_kaydet(fid, pg_temp.oid_('Uzuner'), 'Doktor Cemal', 'Başrol');

    CALL sp_film_ekle('Baba', 'The Godfather', 1972, 175, 'İngilizce',
        'Corleone ailesinin yaşlanan reisi, imparatorluğunun kontrolünü isteksiz oğluna devreder.',
        pg_temp.yid('Coppola'),
        pg_temp.sid('Paramount Pictures'),
        pg_temp.turler('Suç','Dram'), fid);
    CALL sp_film_oyuncu_kaydet(fid, pg_temp.oid_('Brando'), 'Vito Corleone', 'Başrol');
    CALL sp_film_oyuncu_kaydet(fid, pg_temp.oid_('Pacino'), 'Michael Corleone', 'Başrol');

    CALL sp_film_ekle('Baba 2', 'The Godfather Part II', 1974, 202, 'İngilizce',
        'Genç Vito''nun yükselişi ile Michael''ın aile işini yönetişi paralel anlatılır.',
        pg_temp.yid('Coppola'),
        pg_temp.sid('Paramount Pictures'),
        pg_temp.turler('Suç','Dram'), fid);
    CALL sp_film_oyuncu_kaydet(fid, pg_temp.oid_('Pacino'), 'Michael Corleone', 'Başrol');
    CALL sp_film_oyuncu_kaydet(fid, pg_temp.oid_('De Niro'), 'Genç Vito Corleone', 'Başrol');

    CALL sp_film_ekle('Ucuz Roman', 'Pulp Fiction', 1994, 154, 'İngilizce',
        'Los Angeles yeraltı dünyasında iç içe geçen hikâyeler.',
        pg_temp.yid('Tarantino'),
        pg_temp.sid('Miramax'),
        pg_temp.turler('Suç','Dram','Komedi'), fid);
    CALL sp_film_oyuncu_kaydet(fid, pg_temp.oid_('Travolta'), 'Vincent Vega', 'Başrol');
    CALL sp_film_oyuncu_kaydet(fid, pg_temp.oid_('Thurman'), 'Mia Wallace', 'Başrol');
    CALL sp_film_oyuncu_kaydet(fid, pg_temp.oid_('Jackson'), 'Jules Winnfield', 'Başrol');

    CALL sp_film_ekle('Kill Bill: Vol. 1', 'Kill Bill: Vol. 1', 2003, 111, 'İngilizce',
        'Düğününde vurulan Gelin, uyandığında intikam yemini eder.',
        pg_temp.yid('Tarantino'),
        pg_temp.sid('Miramax'),
        pg_temp.turler('Aksiyon','Suç','Gerilim'), fid);
    CALL sp_film_oyuncu_kaydet(fid, pg_temp.oid_('Thurman'), 'Gelin', 'Başrol');

    CALL sp_film_ekle('Ruhların Kaçışı', 'Sen to Chihiro no Kamikakushi', 2001, 125, 'Japonca',
        'Ailesiyle ruhlar dünyasına düşen Chihiro, eve dönmenin yolunu arar.',
        pg_temp.yid('Miyazaki'),
        pg_temp.sid('Studio Ghibli'),
        pg_temp.turler('Animasyon','Fantastik','Macera'), fid);

    CALL sp_film_ekle('Prenses Mononoke', 'Mononoke-hime', 1997, 134, 'Japonca',
        'Lanetlenen genç bir prens, orman tanrıları ile insanlar arasındaki savaşın ortasında kalır.',
        pg_temp.yid('Miyazaki'),
        pg_temp.sid('Studio Ghibli'),
        pg_temp.turler('Animasyon','Fantastik'), fid);

    CALL sp_film_ekle('Parazit', 'Gisaengchung', 2019, 132, 'Korece',
        'Yoksul Kim ailesi, zengin Park ailesinin hayatına adım adım sızar.',
        pg_temp.yid('Joon-ho'),
        pg_temp.sid('Barunson E&A'),
        pg_temp.turler('Dram','Gerilim','Komedi'), fid);
    CALL sp_film_oyuncu_kaydet(fid, pg_temp.oid_('Kang-ho'), 'Kim Ki-taek', 'Başrol');

    CALL sp_film_ekle('Yüzüklerin Efendisi: Yüzük Kardeşliği', 'The Lord of the Rings: The Fellowship of the Ring', 2001, 178, 'İngilizce',
        'Genç hobbit Frodo, Tek Yüzük''ü yok etmek için tehlikeli bir yolculuğa çıkar.',
        pg_temp.yid('Jackson'),
        pg_temp.sid('New Line Cinema'),
        pg_temp.turler('Fantastik','Macera'), fid);
    CALL sp_film_oyuncu_kaydet(fid, pg_temp.oid_('Wood'), 'Frodo Baggins', 'Başrol');
    CALL sp_film_oyuncu_kaydet(fid, pg_temp.oid_('McKellen'), 'Gandalf', 'Başrol');

    CALL sp_film_ekle('Yüzüklerin Efendisi: Kralın Dönüşü', 'The Lord of the Rings: The Return of the King', 2003, 201, 'İngilizce',
        'Orta Dünya''nın kaderini belirleyecek son savaş.',
        pg_temp.yid('Jackson'),
        pg_temp.sid('New Line Cinema'),
        pg_temp.turler('Fantastik','Macera','Aksiyon'), fid);
    CALL sp_film_oyuncu_kaydet(fid, pg_temp.oid_('Wood'), 'Frodo Baggins', 'Başrol');
    CALL sp_film_oyuncu_kaydet(fid, pg_temp.oid_('McKellen'), 'Gandalf', 'Başrol');

    CALL sp_film_ekle('Dune: Çöl Gezegeni', 'Dune', 2021, 155, 'İngilizce',
        'Paul Atreides, evrenin en değerli kaynağının bulunduğu tehlikeli gezegene gider.',
        pg_temp.yid('Villeneuve'),
        pg_temp.sid('Legendary Pictures'),
        pg_temp.turler('Bilim Kurgu','Macera','Dram'), fid);
    CALL sp_film_oyuncu_kaydet(fid, pg_temp.oid_('Chalamet'), 'Paul Atreides', 'Başrol');
    CALL sp_film_oyuncu_kaydet(fid, pg_temp.oid_('Coleman'), 'Chani', 'Yardımcı');

    CALL sp_film_ekle('Geliş', 'Arrival', 2016, 116, 'İngilizce',
        'Bir dilbilimci, Dünya''ya gelen uzaylılarla iletişim kurmaya çalışır.',
        pg_temp.yid('Villeneuve'),
        pg_temp.sid('Paramount Pictures'),
        pg_temp.turler('Bilim Kurgu','Dram','Gizem'), fid);

    CALL sp_film_ekle('Taksi Şoförü', 'Taxi Driver', 1976, 114, 'İngilizce',
        'New York''ta yalnız bir taksi şoförünün giderek karanlıklaşan dünyası.',
        pg_temp.yid('Scorsese'),
        NULL,
        pg_temp.turler('Suç','Dram'), fid);
    CALL sp_film_oyuncu_kaydet(fid, pg_temp.oid_('De Niro'), 'Travis Bickle', 'Başrol');

    CALL sp_film_ekle('Köstebekler', 'The Departed', 2006, 151, 'İngilizce',
        'Polis teşkilatına sızan bir mafya adamı ile mafyaya sızan bir polisin hikâyesi.',
        pg_temp.yid('Scorsese'),
        pg_temp.sid('Warner Bros.'),
        pg_temp.turler('Suç','Gerilim','Dram'), fid);
    CALL sp_film_oyuncu_kaydet(fid, pg_temp.oid_('DiCaprio'), 'Billy Costigan', 'Başrol');

    CALL sp_film_ekle('G.O.R.A.', 'G.O.R.A.', 2004, 127, 'Türkçe',
        'Halı satıcısı Arif, uzaylılar tarafından G.O.R.A. gezegenine kaçırılır.',
        pg_temp.yid('Yılmaz'),
        pg_temp.sid('CMYLMZ Fikirsanat'),
        pg_temp.turler('Komedi','Bilim Kurgu'), fid);
    CALL sp_film_oyuncu_kaydet(fid, pg_temp.oid2('Cem','Yılmaz'), 'Arif Işık', 'Başrol');
END $$;

-- Değerlendirmeler (trigger, film ortalamalarını otomatik hesaplar)
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT * FROM (VALUES
          ('ahmet',  'Başlangıç', 9, 'Her izleyişte yeni bir detay fark ediyorum.'),
          ('zeynep', 'Başlangıç', 8, 'Kurgu harika, finali tartışmalı.'),
          ('mehmet', 'Başlangıç', 10, NULL),
          ('ahmet',  'Kara Şövalye', 10, 'Joker performansı efsane.'),
          ('ayse',   'Kara Şövalye', 9, NULL),
          ('zeynep', 'Yıldızlararası', 10, 'Müzikleri ve hikâyesiyle başyapıt.'),
          ('mehmet', 'Yıldızlararası', 8, NULL),
          ('ayse',   'Kış Uykusu', 9, 'Diyaloglar çok güçlü.'),
          ('ahmet',  'Kış Uykusu', 7, 'Uzun ama değer.'),
          ('zeynep', 'Bir Zamanlar Anadolu''da', 9, NULL),
          ('mehmet', 'Baba', 10, 'Sinema tarihinin zirvesi.'),
          ('ayse',   'Baba', 10, NULL),
          ('ahmet',  'Baba 2', 9, NULL),
          ('zeynep', 'Ucuz Roman', 9, 'Diyaloglar muhteşem.'),
          ('mehmet', 'Ucuz Roman', 8, NULL),
          ('ayse',   'Ruhların Kaçışı', 10, 'Büyüleyici.'),
          ('ahmet',  'Ruhların Kaçışı', 9, NULL),
          ('zeynep', 'Parazit', 9, 'Sınıf eleştirisi çok iyi işlenmiş.'),
          ('mehmet', 'Parazit', 9, NULL),
          ('ayse',   'Yüzüklerin Efendisi: Kralın Dönüşü', 10, NULL),
          ('ahmet',  'Dune: Çöl Gezegeni', 8, 'Görsel şölen.'),
          ('zeynep', 'Geliş', 8, NULL),
          ('mehmet', 'Köstebekler', 8, NULL),
          ('ayse',   'G.O.R.A.', 8, 'Defalarca izlenir.'),
          ('ahmet',  'G.O.R.A.', 9, NULL)
        ) AS v(kadi, film, puan, yorum)
    LOOP
        CALL sp_degerlendirme_kaydet(
            pg_temp.fid(r.film),
            pg_temp.kid(r.kadi),
            r.puan, r.yorum);
    END LOOP;
END $$;


-- Kontrol: aşağıdaki sorgu filmleri listeliyorsa kurulum tamamdır
SELECT film_id, baslik, ortalama_puan FROM sinema.film ORDER BY film_id;
