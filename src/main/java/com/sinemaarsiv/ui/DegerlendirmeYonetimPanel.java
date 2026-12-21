package com.sinemaarsiv.ui;

import com.sinemaarsiv.dao.DegerlendirmeDao;
import com.sinemaarsiv.model.Kullanici;

import javax.swing.table.DefaultTableModel;

/** Tüm kullanıcı değerlendirmelerini listeleme ve uygunsuz olanları silme (yönetici). */
public class DegerlendirmeYonetimPanel extends CrudPanel {
    private final DegerlendirmeDao dao = new DegerlendirmeDao();
    private final Kullanici oturum;

    public DegerlendirmeYonetimPanel(Kullanici oturum) {
        super("Kullanıcı Değerlendirmeleri", false, false, true);
        this.oturum = oturum;
    }

    @Override protected DefaultTableModel yukle(String f) throws Exception { return dao.tumu(f); }
    @Override protected void sil(int id) throws Exception { dao.sil(id, oturum.id()); }
}
