# 🎬 Sinema Arşiv Yönetim Sistemi

Sinema filmlerinin, yönetmenlerin, oyuncuların, film türlerinin, yapım şirketlerinin ve kullanıcı
değerlendirmelerinin saklandığı, sorgulandığı ve yönetildiği ilişkisel veritabanı uygulaması.

- **Dil / Arayüz:** Java 17, Swing (masaüstü uygulaması)
- **Veritabanı:** PostgreSQL 12+ (JDBC)
- **Derleme:** Maven

---

## 1. İsterlerin Karşılanması

| İster | Projede karşılığı |
|---|---|
| Oracle veya PostgreSQL | PostgreSQL, ayrı `sinema` şeması |
| Java veya C# | Java 17 + Swing |
| En az 3 nesne için CRUD | **Film, Yönetmen, Oyuncu, Tür, Yapım Şirketi, Ülke, Kullanıcı** için tam CRUD; ayrıca Değerlendirme (ekle/güncelle/sil) ve Film Kadrosu (ekle/güncelle/çıkar) |
| Web veya masaüstü | Masaüstü (Swing) |
| Stored Procedure | 11 procedure + 12 fonksiyon (`database/02_procedures_functions.sql`) |
| Trigger | 6 trigger fonksiyonu, 12 trigger (`database/03_triggers.sql`) |
| Normalizasyon | 3NF şema; çoka-çok ilişkiler ayrı tablolarda (`database/01_schema.sql` başındaki açıklama) |
| Kullanıcı giriş paneli | `GirisEkrani` → `fn_giris` (tuzlu SHA-256 şifre kontrolü) + yeni üye kaydı |
| En az 2 kullanıcı tipi | **YONETICI** ve **UYE**; giriş sonrası her tip farklı menü görür |
| Sorgulara arayüzden erişim | "Film Keşfet" (gelişmiş arama), "Raporlar" ekranı (7 hazır sorgu), Ana Sayfa özet kartları |

---

## 2. Kurulum

### 2.1 Veritabanı
1. PostgreSQL'i kurun ve çalıştırın.
2. Veritabanını oluşturun (pgAdmin'de *Create → Database* veya terminalde):
   ```sql
   CREATE DATABASE sinema_arsiv ENCODING 'UTF8';
   ```
3. Kurulum script'ini çalıştırın:
   - **pgAdmin:** `sinema_arsiv` üzerinde *Query Tool* açın, `database/tek_dosya_kurulum.sql` dosyasını açın ve
     hiçbir satırı seçmeden **F5** ile tamamını çalıştırın. En altta film listesi görünüyorsa kurulum tamamdır.
   - **Terminal (psql):**
     ```bash
     cd database
     psql -U postgres -d sinema_arsiv -f kurulum_hepsi.sql
     ```

> Script'ler tekrar çalıştırılabilir: `01_schema.sql` şemayı silip baştan kurar (örnek veriler de sıfırlanır).

### 2.2 Bağlantı ayarı
`src/main/resources/db.properties` dosyasındaki kullanıcı adı/şifreyi kendi PostgreSQL bilgilerinizle değiştirin
(PostgreSQL farklı bir portta çalışıyorsa, ör. 5433, `db.url` içindeki portu da değiştirin):
```properties
db.url=jdbc:postgresql://localhost:5432/sinema_arsiv
db.user=postgres
db.password=postgres
```
(Uygulamanın çalıştığı klasöre ayrı bir `db.properties` koyarsanız o dosya önceliklidir; jar'ı yeniden derlemeniz gerekmez.)

### 2.3 Çalıştırma
**IntelliJ IDEA / NetBeans / Eclipse:** Projeyi *Open → pom.xml* ile Maven projesi olarak açın,
`com.sinemaarsiv.Main` sınıfını çalıştırın. PostgreSQL sürücüsü Maven tarafından otomatik indirilir.

**Komut satırı:**
```bash
mvn clean package
java -jar target/sinema-arsiv-1.0.0-jar-with-dependencies.jar
```

### 2.4 Deneme hesapları
| Kullanıcı tipi | Kullanıcı adı | Şifre |
|---|---|---|
| Yönetici | `admin` | `admin123` |
| Yönetici | `editor` | `editor123` |
| Üye | `ahmet`, `zeynep`, `mehmet`, `ayse` | `uye123` |

---

## 3. Kullanıcı Tipleri ve Ekranlar

**YÖNETİCİ**
- Ana Sayfa: özet kartlar (`fn_genel_ozet`), en iyi 10 film, son değerlendirmeler
- Filmler: ekle / düzenle / sil (procedure ile), tür seçimi, **Oyuncu Kadrosu** yönetimi, detay
- Yönetmenler, Oyuncular (filmografi butonu), Film Türleri, Yapım Şirketleri, Ülkeler: tam CRUD
- Kullanıcılar: kullanıcı ekleme, rol/aktiflik/şifre değiştirme, silme
- Değerlendirmeler: tüm yorumları görme ve uygunsuz olanları silme
- Raporlar, İşlem Günlüğü (trigger ile tutulan audit log), Profilim

**ÜYE**
- Ana Sayfa
- Film Keşfet: film adı/yönetmen/oyuncu, tür, yıl aralığı, minimum puan ile arama (`fn_film_ara`)
- Film Detayı: bilgiler, kadro, diğer kullanıcıların yorumları, **puan verme ve yorum yazma**
- Değerlendirmelerim: kendi puanlarını listeleme, düzenleme, silme
- Raporlar, Profilim (şifre değiştirme)

Ekran görüntüleri: `docs/ekran-goruntuleri/`

---

## 4. Veritabanı Tasarımı

### 4.1 Tablolar
| Tablo | Açıklama |
|---|---|
| `rol` | Kullanıcı tipleri (YONETICI, UYE) |
| `kullanici` | Kullanıcılar (şifre tuzlu SHA-256 hash olarak saklanır) |
| `ulke` | Ülkeler (yönetmen, oyuncu ve şirket tarafından paylaşılır) |
| `yonetmen`, `oyuncu` | Kişi bilgileri |
| `tur` | Film türleri |
| `yapim_sirketi` | Yapım şirketleri |
| `film` | Filmler |
| `film_tur` | Film ↔ Tür (çoka-çok) |
| `film_oyuncu` | Film ↔ Oyuncu (çoka-çok, karakter adı ve rol tipi ile) |
| `degerlendirme` | Kullanıcı puanları ve yorumları (kullanıcı başına film başına 1 kayıt) |
| `islem_log` | Trigger ile doldurulan işlem günlüğü |

### 4.2 ER Diyagramı
```mermaid
erDiagram
    ROL ||--o{ KULLANICI : "sahip"
    KULLANICI ||--o{ DEGERLENDIRME : "yapar"
    FILM ||--o{ DEGERLENDIRME : "alır"
    ULKE |o--o{ YONETMEN : ""
    ULKE |o--o{ OYUNCU : ""
    ULKE |o--o{ YAPIM_SIRKETI : ""
    YONETMEN |o--o{ FILM : "yönetir"
    YAPIM_SIRKETI |o--o{ FILM : "üretir"
    FILM ||--o{ FILM_TUR : ""
    TUR ||--o{ FILM_TUR : ""
    FILM ||--o{ FILM_OYUNCU : ""
    OYUNCU ||--o{ FILM_OYUNCU : "oynar"
```

### 4.3 Normalizasyon
- **1NF:** Bütün alanlar atomik. Bir filmin birden fazla türü ve oyuncusu virgüllü metin olarak değil, `film_tur` ve `film_oyuncu` tablolarında satır olarak tutulur.
- **2NF:** Bileşik anahtarlı tablolarda anahtar dışı alanlar anahtarın tamamına bağlıdır (`karakter_adi`, hem filme hem oyuncuya bağlı olduğu için `film_oyuncu` tablosunda).
- **3NF:** Geçişli bağımlılık yok. Ülke adı, rol adı ve tür adı kendi tablolarında; diğer tablolar yalnızca yabancı anahtar tutar.
- **Kontrollü türetilmiş alan:** `film.ortalama_puan` ve `film.degerlendirme_sayisi` performans için saklanır, ancak yalnızca trigger tarafından güncellenir ve elle değiştirilmeleri `trg_film_kontrol` ile engellenir. Böylece tutarsızlık oluşmaz.

### 4.4 Stored Procedure'ler (CALL)
| Procedure | Görev |
|---|---|
| `sp_kullanici_ekle` | Kayıt; tekrar eden kullanıcı adı/e-posta kontrolü, şifreyi tuzlayıp hash'ler |
| `sp_kullanici_guncelle` | Bilgi/rol/aktiflik günceller, istenirse şifre değiştirir |
| `sp_sifre_degistir` | Eski şifreyi doğrulayıp yeni şifre atar |
| `sp_kullanici_sil` | Kullanıcı siler |
| `sp_film_ekle` | Filmi ve türlerini tek transaction'da ekler, yeni ID'yi `INOUT` parametreyle döndürür |
| `sp_film_guncelle` | Filmi ve tür listesini günceller |
| `sp_film_sil` | Filmi siler (tür, kadro, yorumlar CASCADE) |
| `sp_film_oyuncu_kaydet` / `sp_film_oyuncu_cikar` | Kadroya oyuncu ekler/günceller (UPSERT) veya çıkarır |
| `sp_degerlendirme_kaydet` | Puan/yorum ekler, daha önce varsa günceller (UPSERT) |
| `sp_degerlendirme_sil` | Yalnızca yorumun sahibi veya yönetici silebilir |

### 4.5 Fonksiyonlar (SELECT)
`fn_giris`, `fn_film_ara`, `fn_en_iyi_filmler` (RANK), `fn_yonetmen_istatistik`, `fn_tur_istatistik`,
`fn_sirket_istatistik`, `fn_donem_istatistik`, `fn_oyuncu_filmografi`, `fn_en_aktif_kullanicilar`,
`fn_genel_ozet`, `fn_sifre_hash`, `fn_yeni_tuz` ve `v_film_detay` görünümü.

### 4.6 Trigger'lar
| Trigger | Tablo | Görev |
|---|---|---|
| `trg_degerlendirme_puan` | degerlendirme | Ekleme/güncelleme/silmede filmin ortalama puanını ve oy sayısını yeniden hesaplar |
| `trg_film_kontrol` | film | Başlığı temizler, yayın yılını doğrular (1888 – bu yıl+5), güncelleme tarihini yazar, puan alanlarını korur |
| `trg_kullanici_kontrol` | kullanici | E-postayı küçük harfe çevirir ve doğrular; son aktif yöneticinin rolünün düşürülmesini engeller |
| `trg_kullanici_silme_kontrol` | kullanici | Son yöneticinin silinmesini engeller |
| `trg_yonetmen_silme_kontrol` | yonetmen | Filmi olan yönetmen silinirken anlaşılır hata mesajı verir |
| `trg_log_*` (7 adet) | film, yonetmen, oyuncu, tur, yapim_sirketi, kullanici, degerlendirme | Her ekleme/güncelleme/silmeyi `islem_log` tablosuna yazar |

---

## 5. Proje Yapısı
```
SinemaArsiv/
├── pom.xml
├── database/
│   ├── 01_schema.sql                 tablolar, kısıtlar, indeksler
│   ├── 02_procedures_functions.sql   stored procedure / function / view
│   ├── 03_triggers.sql               trigger'lar
│   ├── 04_seed_data.sql              örnek veriler
│   ├── kurulum_hepsi.sql             psql ile hepsini sırayla çalıştırır
│   └── tek_dosya_kurulum.sql         pgAdmin için tek dosya (01-04 birleşik)
├── docs/ekran-goruntuleri/
└── src/main/
    ├── resources/db.properties
    └── java/com/sinemaarsiv/
        ├── Main.java
        ├── db/Database.java          bağlantı + JDBC yardımcıları (PreparedStatement)
        ├── model/                    Film, Yonetmen, Oyuncu, Tur, YapimSirketi, Kullanici, Lookup
        ├── dao/                      veri erişim katmanı (her tablo için DAO)
        └── ui/                       Swing ekranları
            ├── GirisEkrani.java      giriş + kayıt
            ├── AnaPencere.java       rol bazlı menü
            ├── CrudPanel.java        ortak liste/ekle/düzenle/sil iskeleti
            ├── FormDialog.java       ortak form penceresi + doğrulamalar
            ├── *Panel.java           her nesnenin ekranı
            ├── FilmDetayDialog.java  detay + puanlama
            ├── KadroDialog.java      film kadrosu
            └── RaporPanel.java       sorgu/rapor ekranı
```

## 6. Güvenlik Notları
- Tüm sorgular `PreparedStatement` ile parametreli çalışır (SQL Injection'a karşı).
- Şifreler düz metin tutulmaz: kullanıcıya özel rastgele tuz + SHA-256.
- Yetki kontrolleri yalnızca arayüzde değil veritabanında da yapılır (örn. `sp_degerlendirme_sil`, son yönetici trigger'ları).
