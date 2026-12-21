package com.sinemaarsiv.ui;

import com.sinemaarsiv.dao.UlkeDao;

import javax.swing.*;
import javax.swing.table.DefaultTableModel;

/** Ülke CRUD ekranı (yönetici). */
public class UlkePanel extends CrudPanel {
    private final UlkeDao dao = new UlkeDao();

    public UlkePanel() { super("Ülkeler", true, true, true); }

    @Override protected DefaultTableModel yukle(String f) throws Exception { return dao.listele(f); }
    @Override protected void ekle() { form(0, ""); }
    @Override protected void duzenle(int id) throws Exception { form(id, dao.ad(id)); }
    @Override protected void sil(int id) throws Exception { dao.sil(id); }

    private void form(int id, String ad) {
        FormDialog f = new FormDialog(this, id == 0 ? "Yeni Ülke" : "Ülke Düzenle");
        JTextField t = f.metin("Ülke Adı *", ad);
        f.goster(() -> dao.kaydet(id, FormDialog.zorunlu(t, "Ülke adı")));
    }
}
