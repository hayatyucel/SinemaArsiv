package com.sinemaarsiv.dao;

import com.sinemaarsiv.db.Database;
import com.sinemaarsiv.model.Lookup;

import javax.swing.table.DefaultTableModel;
import java.sql.SQLException;
import java.util.List;

public class UlkeDao {

    public DefaultTableModel listele(String filtre) throws SQLException {
        return Database.queryModel("""
                SELECT u.ulke_id, u.ulke_adi,
                       (SELECT COUNT(*) FROM yonetmen y WHERE y.ulke_id = u.ulke_id) AS yonetmen,
                       (SELECT COUNT(*) FROM oyuncu o WHERE o.ulke_id = u.ulke_id) AS oyuncu,
                       (SELECT COUNT(*) FROM yapim_sirketi s WHERE s.ulke_id = u.ulke_id) AS yapim_sirketi
                  FROM ulke u WHERE u.ulke_adi ILIKE '%' || ? || '%' ORDER BY u.ulke_adi""", filtre);
    }

    public String ad(int id) throws SQLException {
        return (String) Database.scalar("SELECT ulke_adi FROM ulke WHERE ulke_id = ?", id);
    }

    public void kaydet(int id, String ad) throws SQLException {
        if (id == 0) Database.execute("INSERT INTO ulke (ulke_adi) VALUES (?)", ad);
        else Database.execute("UPDATE ulke SET ulke_adi = ? WHERE ulke_id = ?", ad, id);
    }

    public void sil(int id) throws SQLException {
        Database.execute("DELETE FROM ulke WHERE ulke_id = ?", id);
    }

    public List<Lookup> lookups() throws SQLException {
        return com.sinemaarsiv.dao.DaoUtil.lookups("SELECT ulke_id, ulke_adi FROM ulke ORDER BY ulke_adi", true);
    }
}
