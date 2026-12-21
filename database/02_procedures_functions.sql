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
