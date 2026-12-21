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
