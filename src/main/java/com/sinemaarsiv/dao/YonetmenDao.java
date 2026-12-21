package com.sinemaarsiv.dao;

import com.sinemaarsiv.db.Database;
import com.sinemaarsiv.model.Lookup;
import com.sinemaarsiv.model.Yonetmen;

import javax.swing.table.DefaultTableModel;
import java.sql.SQLException;
import java.util.List;
import java.util.Map;

import static com.sinemaarsiv.dao.DaoUtil.*;

public class YonetmenDao {

    public DefaultTableModel listele(String filtre) throws SQLException {
        return Database.queryModel("""
                SELECT y.yonetmen_id, y.ad, y.soyad, y.dogum_tarihi, u.ulke_adi AS ulke,
                       (SELECT COUNT(*) FROM film f WHERE f.yonetmen_id = y.yonetmen_id) AS film_sayisi
                  FROM yonetmen y LEFT JOIN ulke u ON u.ulke_id = y.ulke_id
                 WHERE (y.ad || ' ' || y.soyad) ILIKE '%' || ? || '%'
                 ORDER BY y.soyad, y.ad""", filtre);
    }

    public Yonetmen getir(int id) throws SQLException {
        Map<String, Object> r = tek(Database.query("SELECT * FROM yonetmen WHERE yonetmen_id = ?", id), "Yönetmen");
        return new Yonetmen(id, str(r.get("ad")), str(r.get("soyad")), date(r.get("dogum_tarihi")),
                intOrNull(r.get("ulke_id")), str(r.get("biyografi")));
    }

    public void kaydet(Yonetmen y) throws SQLException {
        if (y.id() == 0) {
            Database.execute("INSERT INTO yonetmen (ad, soyad, dogum_tarihi, ulke_id, biyografi) VALUES (?, ?, ?, ?, ?)",
                    y.ad(), y.soyad(), sqlDate(y.dogumTarihi()), y.ulkeId(), y.biyografi());
        } else {
            Database.execute("UPDATE yonetmen SET ad = ?, soyad = ?, dogum_tarihi = ?, ulke_id = ?, biyografi = ? WHERE yonetmen_id = ?",
                    y.ad(), y.soyad(), sqlDate(y.dogumTarihi()), y.ulkeId(), y.biyografi(), y.id());
        }
    }

    public void sil(int id) throws SQLException {
        Database.execute("DELETE FROM yonetmen WHERE yonetmen_id = ?", id);
    }

    public List<Lookup> lookups() throws SQLException {
        return DaoUtil.lookups("SELECT yonetmen_id, ad || ' ' || soyad FROM yonetmen ORDER BY ad, soyad", true);
    }
}
