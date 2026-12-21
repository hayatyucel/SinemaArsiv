package com.sinemaarsiv.dao;

import com.sinemaarsiv.db.Database;
import com.sinemaarsiv.model.Kullanici;

import javax.swing.table.DefaultTableModel;
import java.sql.SQLException;
import java.util.List;
import java.util.Map;

import static com.sinemaarsiv.dao.DaoUtil.*;

public class KullaniciDao {

    /** fn_giris fonksiyonu ile giriş; hatalıysa null döner. */
    public Kullanici giris(String kullaniciAdi, String sifre) throws SQLException {
        List<Map<String, Object>> rows = Database.query("SELECT * FROM fn_giris(?, ?)", kullaniciAdi, sifre);
        if (rows.isEmpty()) return null;
        Map<String, Object> r = rows.get(0);
        return new Kullanici(intVal(r.get("kullanici_id")), str(r.get("kullanici_adi")), str(r.get("ad")),
                str(r.get("soyad")), str(r.get("email")), str(r.get("rol_adi")), true);
    }

    public DefaultTableModel listele(String filtre) throws SQLException {
        return Database.queryModel("""
                SELECT k.kullanici_id, k.kullanici_adi, k.ad, k.soyad, k.email, r.rol_adi AS rol,
                       CASE WHEN k.aktif THEN 'Aktif' ELSE 'Pasif' END AS durum,
                       (SELECT COUNT(*) FROM degerlendirme d WHERE d.kullanici_id = k.kullanici_id) AS degerlendirme,
                       k.kayit_tarihi, k.son_giris
                  FROM kullanici k JOIN rol r ON r.rol_id = k.rol_id
                 WHERE ? = '' OR k.kullanici_adi ILIKE '%' || ? || '%' OR (k.ad || ' ' || k.soyad) ILIKE '%' || ? || '%'
                       OR k.email ILIKE '%' || ? || '%'
                 ORDER BY k.kullanici_id""", filtre, filtre, filtre, filtre);
    }

    public Kullanici getir(int id) throws SQLException {
        Map<String, Object> r = tek(Database.query("""
                SELECT k.*, r.rol_adi FROM kullanici k JOIN rol r ON r.rol_id = k.rol_id
                 WHERE k.kullanici_id = ?""", id), "Kullanıcı");
        return new Kullanici(id, str(r.get("kullanici_adi")), str(r.get("ad")), str(r.get("soyad")),
                str(r.get("email")), str(r.get("rol_adi")), Boolean.TRUE.equals(r.get("aktif")));
    }

    public void ekle(String kadi, String sifre, String ad, String soyad, String email, String rol) throws SQLException {
        Database.execute("CALL sp_kullanici_ekle(?, ?, ?, ?, ?, ?)", kadi, sifre, ad, soyad, email, rol);
    }

    public void guncelle(int id, String ad, String soyad, String email, String rol, boolean aktif, String yeniSifre) throws SQLException {
        Database.execute("CALL sp_kullanici_guncelle(?, ?, ?, ?, ?, ?, ?)", id, ad, soyad, email, rol, aktif, yeniSifre);
    }

    public void sil(int id) throws SQLException {
        Database.execute("CALL sp_kullanici_sil(?)", id);
    }

    public void sifreDegistir(int id, String eski, String yeni) throws SQLException {
        Database.execute("CALL sp_sifre_degistir(?, ?, ?)", id, eski, yeni);
    }
}
