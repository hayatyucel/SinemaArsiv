package com.sinemaarsiv.ui;

import javax.swing.*;
import javax.swing.border.EmptyBorder;
import javax.swing.event.DocumentEvent;
import javax.swing.event.DocumentListener;
import javax.swing.table.DefaultTableModel;
import java.awt.*;
import java.awt.event.MouseAdapter;
import java.awt.event.MouseEvent;

/**
 * Listeleme + Ekle / Düzenle / Sil (CRUD) ekranlarının ortak iskeleti.
 * Alt sınıflar yalnızca veriyi yükleme ve kayıt işlemlerini yazar.
 */
public abstract class CrudPanel extends JPanel implements Yenilenebilir {

    protected final JTable tablo = Tema.tablo();
    protected final JTextField araKutusu = new JTextField(22);
    protected final JPanel butonlar = new JPanel(new FlowLayout(FlowLayout.LEFT, 6, 0));
    private final JLabel kayitSayisi = new JLabel();
    private final Timer aramaGecikmesi;

    protected CrudPanel(String baslik, boolean ekle, boolean duzenle, boolean sil) {
        super(new BorderLayout(0, 12));
        setBackground(Tema.ZEMIN);
        setBorder(new EmptyBorder(20, 22, 20, 22));

        // Üst: başlık + arama
        JPanel ust = new JPanel(new BorderLayout());
        ust.setOpaque(false);
        ust.add(Tema.baslik(baslik), BorderLayout.WEST);
        JPanel ara = new JPanel(new FlowLayout(FlowLayout.RIGHT, 6, 0));
        ara.setOpaque(false);
        ara.add(new JLabel("Ara:"));
        ara.add(araKutusu);
        ust.add(ara, BorderLayout.EAST);

        // Butonlar
        butonlar.setOpaque(false);
        if (ekle) {
            JButton b = Tema.buton("+ Yeni Ekle", Tema.YESIL);
            b.addActionListener(e -> {
                try { ekle(); } catch (Exception ex) { Mesaj.hata(this, ex); }
                yenile();
            });
            butonlar.add(b);
        }
        if (duzenle) {
            JButton b = Tema.buton("Düzenle", Tema.MAVI);
            b.addActionListener(e -> seciliIle(id -> { duzenle(id); yenile(); }));
            butonlar.add(b);
            tablo.addMouseListener(new MouseAdapter() {
                @Override public void mouseClicked(MouseEvent e) {
                    if (e.getClickCount() == 2 && tablo.getSelectedRow() >= 0) seciliIle(id -> { duzenle(id); yenile(); });
                }
            });
        }
        if (sil) {
            JButton b = Tema.buton("Sil", Tema.KIRMIZI);
            b.addActionListener(e -> seciliIle(id -> {
                if (Mesaj.onay(this, "Seçili kayıt silinsin mi?\n(" + seciliAciklama() + ")")) {
                    sil(id);
                    yenile();
                }
            }));
            butonlar.add(b);
        }
        JButton yenileBtn = Tema.buton("Yenile", Tema.SOLUK);
        yenileBtn.addActionListener(e -> yenile());

        JPanel butonSatiri = new JPanel(new BorderLayout());
        butonSatiri.setOpaque(false);
        butonSatiri.add(butonlar, BorderLayout.WEST);
        JPanel sag = new JPanel(new FlowLayout(FlowLayout.RIGHT, 8, 0));
        sag.setOpaque(false);
        kayitSayisi.setForeground(Tema.SOLUK);
        sag.add(kayitSayisi);
        sag.add(yenileBtn);
        butonSatiri.add(sag, BorderLayout.EAST);

        JPanel kuzey = new JPanel(new BorderLayout(0, 12));
        kuzey.setOpaque(false);
        kuzey.add(ust, BorderLayout.NORTH);
        kuzey.add(butonSatiri, BorderLayout.SOUTH);

        add(kuzey, BorderLayout.NORTH);
        add(Tema.kaydir(tablo), BorderLayout.CENTER);

        aramaGecikmesi = new Timer(300, e -> yenile());
        aramaGecikmesi.setRepeats(false);
        araKutusu.getDocument().addDocumentListener(new DocumentListener() {
            public void insertUpdate(DocumentEvent e) { aramaGecikmesi.restart(); }
            public void removeUpdate(DocumentEvent e) { aramaGecikmesi.restart(); }
            public void changedUpdate(DocumentEvent e) { aramaGecikmesi.restart(); }
        });
    }

    /** Arama metnine göre tablo verisini getirir. */
    protected abstract DefaultTableModel yukle(String filtre) throws Exception;

    protected void ekle() throws Exception {}
    protected void duzenle(int id) throws Exception {}
    protected void sil(int id) throws Exception {}

    @Override
    public void yenile() {
        try {
            DefaultTableModel m = yukle(araKutusu.getText().trim());
            tablo.setModel(m);
            Tema.idSutunuDaralt(tablo);
            kayitSayisi.setText(m.getRowCount() + " kayıt");
        } catch (Exception e) {
            Mesaj.hata(this, e);
        }
    }

    @FunctionalInterface
    protected interface IdIslem { void calistir(int id) throws Exception; }

    /** Seçili satırın ilk sütunundaki ID ile işlem yapar. */
    protected void seciliIle(IdIslem islem) {
        int satir = tablo.getSelectedRow();
        if (satir < 0) { Mesaj.hata(this, "Lütfen önce tablodan bir kayıt seçin."); return; }
        int id = ((Number) tablo.getModel().getValueAt(tablo.convertRowIndexToModel(satir), 0)).intValue();
        try {
            islem.calistir(id);
        } catch (Exception e) {
            Mesaj.hata(this, e);
        }
    }

    private String seciliAciklama() {
        int satir = tablo.convertRowIndexToModel(tablo.getSelectedRow());
        Object v = tablo.getModel().getColumnCount() > 1 ? tablo.getModel().getValueAt(satir, 1) : "";
        return "ID " + tablo.getModel().getValueAt(satir, 0) + " - " + v;
    }
}
