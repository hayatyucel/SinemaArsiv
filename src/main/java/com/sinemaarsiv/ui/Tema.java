package com.sinemaarsiv.ui;

import javax.swing.*;
import javax.swing.border.EmptyBorder;
import javax.swing.table.DefaultTableCellRenderer;
import javax.swing.table.JTableHeader;
import java.awt.*;
import java.math.BigDecimal;

/** Uygulamanın renkleri, yazı tipleri ve ortak bileşen fabrikaları. */
public final class Tema {
    private Tema() {}

    public static final Color KOYU      = new Color(0x15, 0x17, 0x21);   // kenar çubuğu
    public static final Color KOYU_2    = new Color(0x22, 0x25, 0x33);
    public static final Color ALTIN     = new Color(0xE5, 0xA9, 0x3C);   // vurgu
    public static final Color KIRMIZI   = new Color(0xC0, 0x39, 0x2B);
    public static final Color YESIL     = new Color(0x2E, 0x8B, 0x57);
    public static final Color MAVI      = new Color(0x2F, 0x6F, 0xB3);
    public static final Color ZEMIN     = new Color(0xF4, 0xF5, 0xF8);
    public static final Color KART      = Color.WHITE;
    public static final Color CIZGI     = new Color(0xDD, 0xE0, 0xE6);
    public static final Color YAZI      = new Color(0x22, 0x24, 0x2C);
    public static final Color SOLUK     = new Color(0x6B, 0x70, 0x7C);
    public static final Color SATIR_ALT = new Color(0xF8, 0xF9, 0xFB);

    public static final Font NORMAL = new Font("SansSerif", Font.PLAIN, 13);
    public static final Font KALIN  = new Font("SansSerif", Font.BOLD, 13);
    public static final Font BASLIK = new Font("SansSerif", Font.BOLD, 20);
    public static final Font BUYUK  = new Font("SansSerif", Font.BOLD, 28);

    public static void uygula() {
        try {
            for (UIManager.LookAndFeelInfo i : UIManager.getInstalledLookAndFeels())
                if ("Nimbus".equals(i.getName())) { UIManager.setLookAndFeel(i.getClassName()); break; }
        } catch (Exception ignored) {}
        UIManager.put("control", ZEMIN);
        UIManager.put("nimbusBase", new Color(0x3A, 0x3F, 0x50));
        UIManager.put("nimbusFocus", ALTIN);
        UIManager.put("nimbusSelectionBackground", new Color(0x2F, 0x6F, 0xB3));
        UIManager.put("defaultFont", NORMAL);
        UIManager.put("OptionPane.yesButtonText", "Evet");
        UIManager.put("OptionPane.noButtonText", "Hayır");
        UIManager.put("OptionPane.cancelButtonText", "İptal");
        UIManager.put("OptionPane.okButtonText", "Tamam");
    }

    public static JButton buton(String yazi, Color renk) {
        JButton b = new JButton(yazi);
        b.setFont(KALIN);
        b.setForeground(Color.WHITE);
        b.setBackground(renk);
        b.setFocusPainted(false);
        b.setOpaque(true);
        b.setContentAreaFilled(true);
        b.setBorderPainted(false);
        b.setBorder(new EmptyBorder(7, 14, 7, 14));
        b.setCursor(Cursor.getPredefinedCursor(Cursor.HAND_CURSOR));
        // Nimbus kendi boyamasını yapmasın diye basit UI
        b.setUI(new javax.swing.plaf.basic.BasicButtonUI());
        b.addMouseListener(new java.awt.event.MouseAdapter() {
            @Override public void mouseEntered(java.awt.event.MouseEvent e) { if (b.isEnabled()) b.setBackground(renk.darker()); }
            @Override public void mouseExited(java.awt.event.MouseEvent e) { b.setBackground(renk); }
        });
        return b;
    }

    public static JLabel baslik(String yazi) {
        JLabel l = new JLabel(yazi);
        l.setFont(BASLIK);
        l.setForeground(YAZI);
        return l;
    }

    /** Ortak görünümlü, sıralanabilir tablo. */
    public static JTable tablo() {
        JTable t = new JTable();
        t.setRowHeight(28);
        t.setAutoCreateRowSorter(true);
        t.setFillsViewportHeight(true);
        t.setShowVerticalLines(false);
        t.setGridColor(CIZGI);
        t.setSelectionMode(ListSelectionModel.SINGLE_SELECTION);
        t.setIntercellSpacing(new Dimension(0, 1));
        JTableHeader h = t.getTableHeader();
        h.setFont(KALIN);
        h.setReorderingAllowed(false);

        DefaultTableCellRenderer r = new DefaultTableCellRenderer() {
            @Override
            public Component getTableCellRendererComponent(JTable tbl, Object v, boolean sel, boolean foc, int row, int col) {
                if (v instanceof BigDecimal bd) v = bd.stripTrailingZeros().scale() <= 0 ? bd.toBigInteger() : bd;
                Component c = super.getTableCellRendererComponent(tbl, v == null ? "" : v, sel, foc, row, col);
                if (!sel) c.setBackground(row % 2 == 0 ? Color.WHITE : SATIR_ALT);
                setBorder(new EmptyBorder(0, 8, 0, 8));
                setHorizontalAlignment(v instanceof Number ? RIGHT : LEFT);
                return c;
            }
        };
        t.setDefaultRenderer(Object.class, r);
        t.setDefaultRenderer(Integer.class, r);
        t.setDefaultRenderer(Long.class, r);
        t.setDefaultRenderer(BigDecimal.class, r);
        return t;
    }

    /** Model değişince ID sütununu daraltır. */
    public static void idSutunuDaralt(JTable t) {
        if (t.getColumnCount() > 0 && "ID".equals(t.getColumnName(0))) {
            t.getColumnModel().getColumn(0).setMaxWidth(60);
            t.getColumnModel().getColumn(0).setPreferredWidth(50);
        }
    }

    public static JScrollPane kaydir(Component c) {
        JScrollPane sp = new JScrollPane(c);
        sp.setBorder(BorderFactory.createLineBorder(CIZGI));
        sp.getViewport().setBackground(Color.WHITE);
        return sp;
    }

    public static JPanel kart() {
        JPanel p = new JPanel(new BorderLayout());
        p.setBackground(KART);
        p.setBorder(BorderFactory.createCompoundBorder(
                BorderFactory.createLineBorder(CIZGI), new EmptyBorder(14, 16, 14, 16)));
        return p;
    }
}
