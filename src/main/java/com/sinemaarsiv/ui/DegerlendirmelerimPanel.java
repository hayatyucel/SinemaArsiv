package com.sinemaarsiv.ui;

import com.sinemaarsiv.dao.DegerlendirmeDao;
import com.sinemaarsiv.model.Kullanici;

import javax.swing.*;
import javax.swing.table.DefaultTableModel;

/** Üyenin kendi değerlendirmeleri: listeleme, düzenleme (film detayında), silme. */
public class DegerlendirmelerimPanel extends CrudPanel {
    private final DegerlendirmeDao dao = new DegerlendirmeDao();
    private final Kullanici oturum;

    public DegerlendirmelerimPanel(Kullanici oturum) {
        super("Değerlendirmelerim", false, true, true);
        this.oturum = oturum;
        araKutusu.setToolTipText("Film adına göre filtrele");
    }

    @Override protected DefaultTableModel yukle(String f) throws Exception {
        DefaultTableModel m = dao.kullaniciyaGore(oturum.id());
        if (!f.isEmpty()) {
            String q = f.toLowerCase(java.util.Locale.forLanguageTag("tr"));
            for (int i = m.getRowCount() - 1; i >= 0; i--)
                if (!String.valueOf(m.getValueAt(i, 2)).toLowerCase(java.util.Locale.forLanguageTag("tr")).contains(q)) m.removeRow(i);
        }
        return m;
    }

    /** Düzenle: ilgili filmin detay ekranını açar (puan/yorum orada güncellenir). */
    @Override protected void duzenle(int degerlendirmeId) {
        int r = tablo.convertRowIndexToModel(tablo.getSelectedRow());
        int filmId = ((Number) tablo.getModel().getValueAt(r, 1)).intValue();
        new FilmDetayDialog(this, filmId, oturum).setVisible(true);
    }

    @Override protected void sil(int id) throws Exception { dao.sil(id, oturum.id()); }
}
