package com.sinemaarsiv.ui;

import com.sinemaarsiv.dao.SirketDao;
import com.sinemaarsiv.dao.UlkeDao;
import com.sinemaarsiv.model.Lookup;
import com.sinemaarsiv.model.YapimSirketi;

import javax.swing.*;
import javax.swing.table.DefaultTableModel;

/** Yapım şirketi CRUD ekranı (yönetici). */
public class SirketPanel extends CrudPanel {
    private final SirketDao dao = new SirketDao();
    private final UlkeDao ulkeDao = new UlkeDao();

    public SirketPanel() { super("Yapım Şirketleri", true, true, true); }

    @Override protected DefaultTableModel yukle(String f) throws Exception { return dao.listele(f); }
    @Override protected void ekle() throws Exception { form(new YapimSirketi(0, "", null, null, "")); }
    @Override protected void duzenle(int id) throws Exception { form(dao.getir(id)); }
    @Override protected void sil(int id) throws Exception { dao.sil(id); }

    private void form(YapimSirketi s) throws Exception {
        FormDialog f = new FormDialog(this, s.id() == 0 ? "Yeni Yapım Şirketi" : "Yapım Şirketi Düzenle");
        JTextField ad = f.metin("Şirket Adı *", s.sirketAdi());
        JTextField yil = f.metin("Kuruluş Yılı", s.kurulusYili());
        JComboBox<Lookup> ulke = f.lookup("Ülke", ulkeDao.lookups(), s.ulkeId());
        JTextField web = f.metin("Web Sitesi", s.webSitesi());
        f.goster(() -> dao.kaydet(new YapimSirketi(s.id(), FormDialog.zorunlu(ad, "Şirket adı"),
                FormDialog.tamSayi(yil, "Kuruluş yılı", false),
                ((Lookup) ulke.getSelectedItem()).idVeyaNull(), FormDialog.bosIseNull(web.getText()))));
    }
}
