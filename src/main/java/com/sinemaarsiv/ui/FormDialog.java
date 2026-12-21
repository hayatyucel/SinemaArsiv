package com.sinemaarsiv.ui;

import com.sinemaarsiv.model.Lookup;

import javax.swing.*;
import javax.swing.border.EmptyBorder;
import java.awt.*;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.format.DateTimeParseException;
import java.util.List;

/**
 * Ekleme / güncelleme ekranları için genel form penceresi.
 * Alanlar sırayla eklenir, "Kaydet"e basılınca verilen işlem çalışır;
 * hata olursa mesaj gösterilir ve pencere açık kalır.
 */
public class FormDialog extends JDialog {

    @FunctionalInterface
    public interface Islem { void calistir() throws Exception; }

    private final JPanel form = new JPanel(new GridBagLayout());
    private int satir = 0;
    private boolean kaydedildi = false;

    public FormDialog(Component owner, String baslik) {
        super(SwingUtilities.getWindowAncestor(owner), baslik, ModalityType.APPLICATION_MODAL);
        form.setBorder(new EmptyBorder(16, 18, 8, 18));
        form.setBackground(Color.WHITE);
    }

    private void ekle(String etiket, JComponent comp, boolean dikeyGenis) {
        GridBagConstraints g = new GridBagConstraints();
        g.gridx = 0; g.gridy = satir; g.anchor = dikeyGenis ? GridBagConstraints.NORTHWEST : GridBagConstraints.WEST;
        g.insets = new Insets(5, 0, 5, 12);
        JLabel l = new JLabel(etiket);
        l.setFont(Tema.KALIN);
        form.add(l, g);
        g.gridx = 1; g.weightx = 1; g.fill = GridBagConstraints.BOTH; g.insets = new Insets(5, 0, 5, 0);
        if (dikeyGenis) g.weighty = 1;
        form.add(comp, g);
        satir++;
    }

    public JTextField metin(String etiket, Object deger) {
        JTextField f = new JTextField(deger == null ? "" : deger.toString(), 26);
        ekle(etiket, f, false);
        return f;
    }

    public JPasswordField sifre(String etiket) {
        JPasswordField f = new JPasswordField(26);
        ekle(etiket, f, false);
        return f;
    }

    public JTextArea alan(String etiket, String deger, int satirSayisi) {
        JTextArea a = new JTextArea(deger == null ? "" : deger, satirSayisi, 26);
        a.setLineWrap(true);
        a.setWrapStyleWord(true);
        ekle(etiket, new JScrollPane(a), true);
        return a;
    }

    public <T> JComboBox<T> secim(String etiket, List<T> elemanlar, T secili) {
        JComboBox<T> c = new JComboBox<>(new Vector<>(elemanlar));
        if (secili != null) c.setSelectedItem(secili);
        ekle(etiket, c, false);
        return c;
    }

    /** Lookup listesinden id'ye göre seçili gelen combobox. */
    public JComboBox<Lookup> lookup(String etiket, List<Lookup> elemanlar, Integer seciliId) {
        JComboBox<Lookup> c = new JComboBox<>(new Vector<>(elemanlar));
        if (seciliId != null)
            elemanlar.stream().filter(l -> l.id() == seciliId).findFirst().ifPresent(c::setSelectedItem);
        ekle(etiket, c, false);
        return c;
    }

    public JCheckBox onay(String etiket, boolean deger) {
        JCheckBox c = new JCheckBox();
        c.setSelected(deger);
        c.setOpaque(false);
        ekle(etiket, c, false);
        return c;
    }

    public void ozel(String etiket, JComponent comp, boolean genis) { ekle(etiket, comp, genis); }

    public void not(String yazi) {
        GridBagConstraints g = new GridBagConstraints();
        g.gridx = 0; g.gridy = satir++; g.gridwidth = 2; g.anchor = GridBagConstraints.WEST;
        g.insets = new Insets(6, 0, 0, 0);
        JLabel l = new JLabel(yazi);
        l.setForeground(Tema.SOLUK);
        form.add(l, g);
    }

    /** Pencereyi gösterir; kayıt başarılıysa true döner. */
    public boolean goster(Islem kaydet) {
        JButton btnKaydet = Tema.buton("Kaydet", Tema.YESIL);
        JButton btnIptal = Tema.buton("İptal", Tema.SOLUK);
        btnKaydet.addActionListener(e -> {
            try {
                kaydet.calistir();
                kaydedildi = true;
                dispose();
            } catch (Exception ex) {
                Mesaj.hata(this, ex);
            }
        });
        btnIptal.addActionListener(e -> dispose());

        JPanel alt = new JPanel(new FlowLayout(FlowLayout.RIGHT, 8, 10));
        alt.setBackground(Color.WHITE);
        alt.add(btnIptal);
        alt.add(btnKaydet);

        JPanel icerik = new JPanel(new BorderLayout());
        icerik.add(form, BorderLayout.CENTER);
        icerik.add(alt, BorderLayout.SOUTH);
        setContentPane(icerik);
        getRootPane().setDefaultButton(btnKaydet);
        pack();
        setMinimumSize(new Dimension(Math.max(getWidth(), 460), getHeight()));
        setLocationRelativeTo(getOwner());
        setVisible(true);
        return kaydedildi;
    }

    // ------------------------------------------------------------------
    //  Doğrulama yardımcıları
    // ------------------------------------------------------------------
    public static String zorunlu(JTextField f, String ad) {
        String s = f.getText().trim();
        if (s.isEmpty()) throw new IllegalArgumentException(ad + " alanı boş bırakılamaz.");
        return s;
    }

    public static String bosIseNull(String s) {
        return s == null || s.trim().isEmpty() ? null : s.trim();
    }

    public static Integer tamSayi(JTextField f, String ad, boolean zorunlu) {
        String s = f.getText().trim();
        if (s.isEmpty()) {
            if (zorunlu) throw new IllegalArgumentException(ad + " alanı boş bırakılamaz.");
            return null;
        }
        try { return Integer.parseInt(s); }
        catch (NumberFormatException e) { throw new IllegalArgumentException(ad + " sayı olmalıdır."); }
    }

    public static BigDecimal ondalik(JTextField f, String ad) {
        String s = f.getText().trim().replace(',', '.');
        if (s.isEmpty()) return null;
        try { return new BigDecimal(s); }
        catch (NumberFormatException e) { throw new IllegalArgumentException(ad + " sayı olmalıdır."); }
    }

    public static LocalDate tarih(JTextField f, String ad) {
        String s = f.getText().trim();
        if (s.isEmpty()) return null;
        try { return LocalDate.parse(s); }
        catch (DateTimeParseException e) { throw new IllegalArgumentException(ad + " YYYY-AA-GG biçiminde olmalıdır (ör. 1970-07-30)."); }
    }

    private static class Vector<T> extends java.util.Vector<T> {
        Vector(List<T> l) { super(l); }
    }
}
