package com.sinemaarsiv.dao;

import com.sinemaarsiv.db.Database;

import javax.swing.table.DefaultTableModel;
import java.sql.SQLException;
import java.util.List;
import java.util.Map;

public class DegerlendirmeDao {

    public DefaultTableModel filmeGore(int filmId) throws SQLException {
        return Database.queryModel("""
                SELECT d.degerlendirme_id, k.kullanici_adi AS kullanici, d.puan, d.yorum, d.tarih
                  FROM degerlendirme d JOIN kullanici k ON k.kullanici_id = d.kullanici_id
                 WHERE d.film_id = ? ORDER BY d.tarih DESC""", filmId);
    }

    public DefaultTableModel kullaniciyaGore(int kullaniciId) throws SQLException {
        return Database.queryModel("""
                SELECT d.degerlendirme_id, f.film_id AS film_no, f.baslik AS film, f.yayin_yili, d.puan,
                       f.ortalama_puan AS genel_ortalama, d.yorum, d.tarih
                  FROM degerlendirme d JOIN film f ON f.film_id = d.film_id
                 WHERE d.kullanici_id = ? ORDER BY d.tarih DESC""", kullaniciId);
    }

    public DefaultTableModel tumu(String filtre) throws SQLException {
        return Database.queryModel("""
                SELECT d.degerlendirme_id, f.baslik AS film, k.kullanici_adi AS kullanici, d.puan, d.yorum, d.tarih
                  FROM degerlendirme d
                  JOIN film f ON f.film_id = d.film_id
                  JOIN kullanici k ON k.kullanici_id = d.kullanici_id
                 WHERE ? = '' OR f.baslik ILIKE '%' || ? || '%' OR k.kullanici_adi ILIKE '%' || ? || '%'
                       OR d.yorum ILIKE '%' || ? || '%'
                 ORDER BY d.tarih DESC""", filtre, filtre, filtre, filtre);
    }

    /** Kullanıcının bu filme verdiği puan/yorum, yoksa null. */
    public Map<String, Object> kullaniciPuani(int filmId, int kullaniciId) throws SQLException {
        List<Map<String, Object>> r = Database.query(
                "SELECT degerlendirme_id, puan, yorum FROM degerlendirme WHERE film_id = ? AND kullanici_id = ?",
                filmId, kullaniciId);
        return r.isEmpty() ? null : r.get(0);
    }

    public void kaydet(int filmId, int kullaniciId, int puan, String yorum) throws SQLException {
        Database.execute("CALL sp_degerlendirme_kaydet(?, ?, ?, ?)", filmId, kullaniciId, puan, yorum);
    }

    public void sil(int degerlendirmeId, int istekYapanId) throws SQLException {
        Database.execute("CALL sp_degerlendirme_sil(?, ?)", degerlendirmeId, istekYapanId);
    }
}
