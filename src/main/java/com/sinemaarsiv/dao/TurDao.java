package com.sinemaarsiv.dao;

import com.sinemaarsiv.db.Database;
import com.sinemaarsiv.model.Lookup;
import com.sinemaarsiv.model.Tur;

import javax.swing.table.DefaultTableModel;
import java.sql.SQLException;
import java.util.List;
import java.util.Map;

import static com.sinemaarsiv.dao.DaoUtil.*;

public class TurDao {

    public DefaultTableModel listele(String filtre) throws SQLException {
        return Database.queryModel("""
                SELECT t.tur_id, t.tur_adi, t.aciklama,
                       (SELECT COUNT(*) FROM film_tur ft WHERE ft.tur_id = t.tur_id) AS film_sayisi
                  FROM tur t
                 WHERE t.tur_adi ILIKE '%' || ? || '%'
                 ORDER BY t.tur_adi""", filtre);
    }

    public Tur getir(int id) throws SQLException {
        Map<String, Object> r = tek(Database.query("SELECT * FROM tur WHERE tur_id = ?", id), "Tür");
        return new Tur(id, str(r.get("tur_adi")), str(r.get("aciklama")));
    }

    public void kaydet(Tur t) throws SQLException {
        if (t.id() == 0) {
            Database.execute("INSERT INTO tur (tur_adi, aciklama) VALUES (?, ?)", t.turAdi(), t.aciklama());
        } else {
            Database.execute("UPDATE tur SET tur_adi = ?, aciklama = ? WHERE tur_id = ?", t.turAdi(), t.aciklama(), t.id());
        }
    }

    public void sil(int id) throws SQLException {
        Database.execute("DELETE FROM tur WHERE tur_id = ?", id);
    }

    public List<Lookup> lookups(boolean bosEkle) throws SQLException {
        return DaoUtil.lookups("SELECT tur_id, tur_adi FROM tur ORDER BY tur_adi", bosEkle);
    }
}
