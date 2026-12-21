package com.sinemaarsiv.dao;

import com.sinemaarsiv.db.Database;

import javax.swing.table.DefaultTableModel;
import java.sql.SQLException;
import java.util.Map;

/** Rapor/sorgu ekranlarının kullandığı stored function çağrıları. */
public class RaporDao {

    public Map<String, Object> genelOzet() throws SQLException {
        return Database.query("SELECT * FROM fn_genel_ozet()").get(0);
    }

    public DefaultTableModel enIyiFilmler(int limit, int minOy) throws SQLException {
        return Database.queryModel("SELECT * FROM fn_en_iyi_filmler(?, ?)", limit, minOy);
    }

    public DefaultTableModel yonetmenIstatistik() throws SQLException {
        return Database.queryModel("SELECT * FROM fn_yonetmen_istatistik()");
    }

    public DefaultTableModel turIstatistik() throws SQLException {
        return Database.queryModel("SELECT * FROM fn_tur_istatistik()");
    }

    public DefaultTableModel sirketIstatistik() throws SQLException {
        return Database.queryModel("SELECT * FROM fn_sirket_istatistik()");
    }

    public DefaultTableModel donemIstatistik() throws SQLException {
        return Database.queryModel("SELECT * FROM fn_donem_istatistik()");
    }

    public DefaultTableModel enAktifKullanicilar(int limit) throws SQLException {
        return Database.queryModel("SELECT * FROM fn_en_aktif_kullanicilar(?)", limit);
    }

    public DefaultTableModel oyuncuFilmografi(int oyuncuId) throws SQLException {
        return Database.queryModel("SELECT * FROM fn_oyuncu_filmografi(?)", oyuncuId);
    }

    public DefaultTableModel islemLog(int limit) throws SQLException {
        return Database.queryModel("""
                SELECT log_id, tarih, tablo_adi, islem, kayit_id, aciklama, db_kullanici
                  FROM islem_log ORDER BY log_id DESC LIMIT ?""", limit);
    }
}
