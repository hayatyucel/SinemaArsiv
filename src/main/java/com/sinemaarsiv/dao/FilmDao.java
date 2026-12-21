package com.sinemaarsiv.dao;

import com.sinemaarsiv.db.Database;
import com.sinemaarsiv.model.Film;
import com.sinemaarsiv.model.Lookup;

import javax.swing.table.DefaultTableModel;
import java.math.BigDecimal;
import java.sql.SQLException;
import java.util.List;
import java.util.Map;

import static com.sinemaarsiv.dao.DaoUtil.*;

public class FilmDao {

    /** fn_film_ara stored function ile gelişmiş arama. null parametre = filtre yok */
    public DefaultTableModel ara(String metin, Integer turId, Integer yilMin, Integer yilMax, BigDecimal minPuan) throws SQLException {
        return Database.queryModel("""
                SELECT film_id, baslik, yayin_yili, sure_dk, yonetmen, turler,
                       ortalama_puan AS puan, degerlendirme_sayisi AS oy_sayisi, sirket AS yapim_sirketi
                  FROM fn_film_ara(?, ?, ?, ?, ?)""", metin, turId, yilMin, yilMax, minPuan);
    }

    public Film getir(int id) throws SQLException {
        Map<String, Object> r = tek(Database.query("SELECT * FROM v_film_detay WHERE film_id = ?", id), "Film");
        return new Film(id, str(r.get("baslik")), str(r.get("orijinal_baslik")), intVal(r.get("yayin_yili")),
                intOrNull(r.get("sure_dk")), str(r.get("dil")), str(r.get("ozet")),
                intOrNull(r.get("yonetmen_id")), str(r.get("yonetmen")),
                intOrNull(r.get("sirket_id")), str(r.get("sirket_adi")), str(r.get("turler")),
                dblVal(r.get("ortalama_puan")), intVal(r.get("degerlendirme_sayisi")));
    }

    public int[] turIdleri(int filmId) throws SQLException {
        return Database.query("SELECT tur_id FROM film_tur WHERE film_id = ?", filmId).stream()
                .mapToInt(r -> intVal(r.get("tur_id"))).toArray();
    }

    /** sp_film_ekle procedure'ü (INOUT p_film_id) -> yeni film id'si */
    public int ekle(String baslik, String orjBaslik, int yil, Integer sure, String dil, String ozet,
                    Integer yonetmenId, Integer sirketId, int[] turler) throws SQLException {
        Object id = Database.scalar("CALL sp_film_ekle(?, ?, ?, ?, ?, ?, ?, ?, ?, NULL)",
                baslik, orjBaslik, yil, sure, dil, ozet, yonetmenId, sirketId, turler);
        return intVal(id);
    }

    public void guncelle(int id, String baslik, String orjBaslik, int yil, Integer sure, String dil, String ozet,
                         Integer yonetmenId, Integer sirketId, int[] turler) throws SQLException {
        Database.execute("CALL sp_film_guncelle(?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
                id, baslik, orjBaslik, yil, sure, dil, ozet, yonetmenId, sirketId, turler);
    }

    public void sil(int id) throws SQLException {
        Database.execute("CALL sp_film_sil(?)", id);
    }

    // ---- Kadro (film_oyuncu) ----
    public DefaultTableModel kadro(int filmId) throws SQLException {
        return Database.queryModel("""
                SELECT o.oyuncu_id, o.ad || ' ' || o.soyad AS oyuncu, fo.karakter_adi AS karakter, fo.rol_tipi
                  FROM film_oyuncu fo JOIN oyuncu o ON o.oyuncu_id = fo.oyuncu_id
                 WHERE fo.film_id = ?
                 ORDER BY CASE fo.rol_tipi WHEN 'Başrol' THEN 1 WHEN 'Yardımcı' THEN 2 ELSE 3 END, o.soyad""", filmId);
    }

    public void kadroKaydet(int filmId, int oyuncuId, String karakter, String rolTipi) throws SQLException {
        Database.execute("CALL sp_film_oyuncu_kaydet(?, ?, ?, ?)", filmId, oyuncuId, karakter, rolTipi);
    }

    public void kadroCikar(int filmId, int oyuncuId) throws SQLException {
        Database.execute("CALL sp_film_oyuncu_cikar(?, ?)", filmId, oyuncuId);
    }

    public List<Lookup> lookups() throws SQLException {
        return DaoUtil.lookups("SELECT film_id, baslik || ' (' || yayin_yili || ')' FROM film ORDER BY baslik", false);
    }
}
