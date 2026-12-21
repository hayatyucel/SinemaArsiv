package com.sinemaarsiv.ui;

import com.sinemaarsiv.dao.TurDao;
import com.sinemaarsiv.model.Tur;

import javax.swing.*;
import javax.swing.table.DefaultTableModel;

/** Film türü CRUD ekranı (yönetici). */
public class TurPanel extends CrudPanel {
    private final TurDao dao = new TurDao();

    public TurPanel() { super("Film Türleri", true, true, true); }

    @Override protected DefaultTableModel yukle(String f) throws Exception { return dao.listele(f); }
    @Override protected void ekle() { form(new Tur(0, "", "")); }
    @Override protected void duzenle(int id) throws Exception { form(dao.getir(id)); }
    @Override protected void sil(int id) throws Exception { dao.sil(id); }

    private void form(Tur t) {
        FormDialog f = new FormDialog(this, t.id() == 0 ? "Yeni Tür" : "Tür Düzenle");
        JTextField ad = f.metin("Tür Adı *", t.turAdi());
        JTextArea aciklama = f.alan("Açıklama", t.aciklama(), 3);
        f.goster(() -> dao.kaydet(new Tur(t.id(), FormDialog.zorunlu(ad, "Tür adı"),
                FormDialog.bosIseNull(aciklama.getText()))));
    }
}
