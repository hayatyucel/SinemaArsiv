package com.sinemaarsiv.dao;

import com.sinemaarsiv.db.Database;
import com.sinemaarsiv.model.Lookup;
import com.sinemaarsiv.model.YapimSirketi;

import javax.swing.table.DefaultTableModel;
import java.sql.SQLException;
import java.util.List;
import java.util.Map;

import static com.sinemaarsiv.dao.DaoUtil.*;

public class SirketDao {

    public DefaultTableModel listele(String filtre) throws SQLException {
        return Database.queryModel("""
                SELECT s.sirket_id, s.sirket_adi, s.kurulus_yili, u.ulke_adi AS ulke, s.web_sitesi,
                       (SELECT COUNT(*) FROM film f WHERE f.sirket_id = s.sirket_id) AS film_sayisi
                  FROM yapim_sirketi s LEFT JOIN ulke u ON u.ulke_id = s.ulke_id
                 WHERE s.sirket_adi ILIKE '%' || ? || '%'
                 ORDER BY s.sirket_adi""", filtre);
    }

    public YapimSirketi getir(int id) throws SQLException {
        Map<String, Object> r = tek(Database.query("SELECT * FROM yapim_sirketi WHERE sirket_id = ?", id), "Şirket");
        return new YapimSirketi(id, str(r.get("sirket_adi")), intOrNull(r.get("kurulus_yili")),
                intOrNull(r.get("ulke_id")), str(r.get("web_sitesi")));
    }

    public void kaydet(YapimSirketi s) throws SQLException {
        Integer yil = s.kurulusYili();
        if (s.id() == 0) {
            Database.execute("INSERT INTO yapim_sirketi (sirket_adi, kurulus_yili, ulke_id, web_sitesi) VALUES (?, ?::smallint, ?, ?)",
                    s.sirketAdi(), yil, s.ulkeId(), s.webSitesi());
        } else {
            Database.execute("UPDATE yapim_sirketi SET sirket_adi = ?, kurulus_yili = ?::smallint, ulke_id = ?, web_sitesi = ? WHERE sirket_id = ?",
                    s.sirketAdi(), yil, s.ulkeId(), s.webSitesi(), s.id());
        }
    }

    public void sil(int id) throws SQLException {
        Database.execute("DELETE FROM yapim_sirketi WHERE sirket_id = ?", id);
    }

    public List<Lookup> lookups() throws SQLException {
        return DaoUtil.lookups("SELECT sirket_id, sirket_adi FROM yapim_sirketi ORDER BY sirket_adi", true);
    }
}
