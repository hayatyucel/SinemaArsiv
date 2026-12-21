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
