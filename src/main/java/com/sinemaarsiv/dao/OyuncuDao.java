package com.sinemaarsiv.dao;

import com.sinemaarsiv.db.Database;
import com.sinemaarsiv.model.Lookup;
import com.sinemaarsiv.model.Oyuncu;

import javax.swing.table.DefaultTableModel;
import java.sql.SQLException;
import java.util.List;
import java.util.Map;

import static com.sinemaarsiv.dao.DaoUtil.*;

public class OyuncuDao {

    public DefaultTableModel listele(String filtre) throws SQLException {
        return Database.queryModel("""
                SELECT o.oyuncu_id, o.ad, o.soyad, o.dogum_tarihi,
                       CASE o.cinsiyet WHEN 'E' THEN 'Erkek' WHEN 'K' THEN 'Kadın' END AS cinsiyet,
                       u.ulke_adi AS ulke,
                       (SELECT COUNT(*) FROM film_oyuncu fo WHERE fo.oyuncu_id = o.oyuncu_id) AS film_sayisi
                  FROM oyuncu o LEFT JOIN ulke u ON u.ulke_id = o.ulke_id
                 WHERE (o.ad || ' ' || o.soyad) ILIKE '%' || ? || '%'
                 ORDER BY o.soyad, o.ad""", filtre);
    }

    public Oyuncu getir(int id) throws SQLException {
        Map<String, Object> r = tek(Database.query("SELECT * FROM oyuncu WHERE oyuncu_id = ?", id), "Oyuncu");
        return new Oyuncu(id, str(r.get("ad")), str(r.get("soyad")), date(r.get("dogum_tarihi")),
                str(r.get("cinsiyet")), intOrNull(r.get("ulke_id")), str(r.get("biyografi")));
    }

    public void kaydet(Oyuncu o) throws SQLException {
        if (o.id() == 0) {
            Database.execute("INSERT INTO oyuncu (ad, soyad, dogum_tarihi, cinsiyet, ulke_id, biyografi) VALUES (?, ?, ?, ?, ?, ?)",
                    o.ad(), o.soyad(), sqlDate(o.dogumTarihi()), o.cinsiyet(), o.ulkeId(), o.biyografi());
        } else {
            Database.execute("UPDATE oyuncu SET ad = ?, soyad = ?, dogum_tarihi = ?, cinsiyet = ?, ulke_id = ?, biyografi = ? WHERE oyuncu_id = ?",
                    o.ad(), o.soyad(), sqlDate(o.dogumTarihi()), o.cinsiyet(), o.ulkeId(), o.biyografi(), o.id());
        }
    }

    public void sil(int id) throws SQLException {
        Database.execute("DELETE FROM oyuncu WHERE oyuncu_id = ?", id);
    }

    public List<Lookup> lookups() throws SQLException {
        return DaoUtil.lookups("SELECT oyuncu_id, ad || ' ' || soyad FROM oyuncu ORDER BY ad, soyad", false);
    }
}
