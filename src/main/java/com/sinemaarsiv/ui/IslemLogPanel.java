package com.sinemaarsiv.ui;

import com.sinemaarsiv.dao.RaporDao;

import javax.swing.table.DefaultTableModel;

/** Trigger'ların doldurduğu islem_log tablosunu gösterir (yönetici). */
public class IslemLogPanel extends CrudPanel {
    private final RaporDao dao = new RaporDao();

    public IslemLogPanel() {
        super("İşlem Günlüğü (Trigger ile tutulur)", false, false, false);
        araKutusu.setToolTipText("Tablo adı veya işlem türüne göre filtrele");
    }

    @Override protected DefaultTableModel yukle(String f) throws Exception {
        DefaultTableModel m = dao.islemLog(500);
        if (f.isEmpty()) return m;
        String q = f.toLowerCase(java.util.Locale.forLanguageTag("tr"));
        for (int i = m.getRowCount() - 1; i >= 0; i--) {
            boolean eslesti = false;
            for (int c = 0; c < m.getColumnCount(); c++) {
                Object v = m.getValueAt(i, c);
                if (v != null && v.toString().toLowerCase(java.util.Locale.forLanguageTag("tr")).contains(q)) { eslesti = true; break; }
            }
            if (!eslesti) m.removeRow(i);
        }
        return m;
    }
}
