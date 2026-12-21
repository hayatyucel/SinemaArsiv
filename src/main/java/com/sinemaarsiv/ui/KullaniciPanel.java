package com.sinemaarsiv.ui;

import com.sinemaarsiv.dao.KullaniciDao;
import com.sinemaarsiv.model.Kullanici;

import javax.swing.*;
import javax.swing.table.DefaultTableModel;
import java.util.List;

/** Kullanıcı yönetimi (yönetici): sp_kullanici_ekle / guncelle / sil procedure'leri ile. */
public class KullaniciPanel extends CrudPanel {
    private final KullaniciDao dao = new KullaniciDao();
    private static final List<String> ROLLER = List.of("UYE", "YONETICI");

    public KullaniciPanel() { super("Kullanıcılar", true, true, true); }

    @Override protected DefaultTableModel yukle(String f) throws Exception { return dao.listele(f); }
    @Override protected void sil(int id) throws Exception { dao.sil(id); }

    @Override protected void ekle() {
        FormDialog f = new FormDialog(this, "Yeni Kullanıcı");
        JTextField kadi = f.metin("Kullanıcı Adı *", "");
        JPasswordField sifre = f.sifre("Şifre *");
        JTextField ad = f.metin("Ad *", "");
        JTextField soyad = f.metin("Soyad *", "");
        JTextField email = f.metin("E-posta *", "");
        JComboBox<String> rol = f.secim("Kullanıcı Tipi", ROLLER, "UYE");
        f.not("UYE: film arar, puanlar  •  YONETICI: tüm kayıtları yönetir");
        f.goster(() -> dao.ekle(FormDialog.zorunlu(kadi, "Kullanıcı adı"), new String(sifre.getPassword()),
                FormDialog.zorunlu(ad, "Ad"), FormDialog.zorunlu(soyad, "Soyad"),
                FormDialog.zorunlu(email, "E-posta"), (String) rol.getSelectedItem()));
    }

    @Override protected void duzenle(int id) throws Exception {
        Kullanici k = dao.getir(id);
        FormDialog f = new FormDialog(this, "Kullanıcı Düzenle - " + k.kullaniciAdi());
        JTextField ad = f.metin("Ad *", k.ad());
        JTextField soyad = f.metin("Soyad *", k.soyad());
        JTextField email = f.metin("E-posta *", k.email());
        JComboBox<String> rol = f.secim("Kullanıcı Tipi", ROLLER, k.rolAdi());
        JCheckBox aktif = f.onay("Aktif", k.aktif());
        JPasswordField sifre = f.sifre("Yeni Şifre");
        f.not("Şifreyi değiştirmek istemiyorsanız boş bırakın.");
        f.goster(() -> dao.guncelle(id, FormDialog.zorunlu(ad, "Ad"), FormDialog.zorunlu(soyad, "Soyad"),
                FormDialog.zorunlu(email, "E-posta"), (String) rol.getSelectedItem(), aktif.isSelected(),
                FormDialog.bosIseNull(new String(sifre.getPassword()))));
    }
}
