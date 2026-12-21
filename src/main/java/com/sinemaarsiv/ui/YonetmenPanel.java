package com.sinemaarsiv.ui;

import com.sinemaarsiv.dao.UlkeDao;
import com.sinemaarsiv.dao.YonetmenDao;
import com.sinemaarsiv.model.Lookup;
import com.sinemaarsiv.model.Yonetmen;

import javax.swing.*;
import javax.swing.table.DefaultTableModel;

/** Yönetmen CRUD ekranı (yönetici). */
public class YonetmenPanel extends CrudPanel {
    private final YonetmenDao dao = new YonetmenDao();
    private final UlkeDao ulkeDao = new UlkeDao();

    public YonetmenPanel() { super("Yönetmenler", true, true, true); }

    @Override protected DefaultTableModel yukle(String f) throws Exception { return dao.listele(f); }

    @Override protected void ekle() throws Exception { form(new Yonetmen(0, "", "", null, null, "")); }
    @Override protected void duzenle(int id) throws Exception { form(dao.getir(id)); }
    @Override protected void sil(int id) throws Exception { dao.sil(id); }

    private void form(Yonetmen y) throws Exception {
        FormDialog f = new FormDialog(this, y.id() == 0 ? "Yeni Yönetmen" : "Yönetmen Düzenle");
        JTextField ad = f.metin("Ad *", y.ad());
        JTextField soyad = f.metin("Soyad *", y.soyad());
        JTextField dogum = f.metin("Doğum Tarihi", y.dogumTarihi());
        JComboBox<Lookup> ulke = f.lookup("Ülke", ulkeDao.lookups(), y.ulkeId());
        JTextArea bio = f.alan("Biyografi", y.biyografi(), 4);
        f.not("Tarih biçimi: YYYY-AA-GG");
        f.goster(() -> dao.kaydet(new Yonetmen(y.id(),
                FormDialog.zorunlu(ad, "Ad"), FormDialog.zorunlu(soyad, "Soyad"),
                FormDialog.tarih(dogum, "Doğum tarihi"),
                ((Lookup) ulke.getSelectedItem()).idVeyaNull(),
                FormDialog.bosIseNull(bio.getText()))));
    }
}
