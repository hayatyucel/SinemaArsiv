package com.sinemaarsiv.ui;

import com.sinemaarsiv.dao.FilmDao;
import com.sinemaarsiv.dao.TurDao;
import com.sinemaarsiv.model.Kullanici;
import com.sinemaarsiv.model.Lookup;

import javax.swing.*;
import javax.swing.border.EmptyBorder;
import javax.swing.table.DefaultTableModel;
import java.awt.*;
import java.awt.event.MouseAdapter;
import java.awt.event.MouseEvent;

/** Üyeler için gelişmiş film arama ekranı (fn_film_ara). Çift tıklayınca detay/puanlama açılır. */
public class FilmKesfetPanel extends JPanel implements Yenilenebilir {
    private final FilmDao dao = new FilmDao();
    private final Kullanici oturum;

    private final JTextField metin = new JTextField(18);
    private final JComboBox<Lookup> tur = new JComboBox<>();
    private final JTextField yilMin = new JTextField(5);
    private final JTextField yilMax = new JTextField(5);
    private final JTextField minPuan = new JTextField(4);
    private final JTable tablo = Tema.tablo();
    private final JLabel sonuc = new JLabel();

    public FilmKesfetPanel(Kullanici oturum) {
        super(new BorderLayout(0, 12));
        this.oturum = oturum;
        setBackground(Tema.ZEMIN);
        setBorder(new EmptyBorder(20, 22, 20, 22));

        JPanel ust = new JPanel(new BorderLayout(0, 10));
        ust.setOpaque(false);
        JLabel b = Tema.baslik("Film Keşfet");
        ust.add(b, BorderLayout.NORTH);

        JPanel filtre = new JPanel(new FlowLayout(FlowLayout.LEFT, 8, 4));
        filtre.setBackground(Color.WHITE);
        filtre.setBorder(BorderFactory.createCompoundBorder(BorderFactory.createLineBorder(Tema.CIZGI), new EmptyBorder(6, 6, 6, 6)));
        metin.setToolTipText("Film adı, yönetmen veya oyuncu");
        filtre.add(new JLabel("Film / Yönetmen / Oyuncu:")); filtre.add(metin);
        filtre.add(new JLabel("Tür:")); filtre.add(tur);
        filtre.add(new JLabel("Yıl:")); filtre.add(yilMin); filtre.add(new JLabel("-")); filtre.add(yilMax);
        filtre.add(new JLabel("Min. Puan:")); filtre.add(minPuan);
        JButton ara = Tema.buton("Ara", Tema.MAVI);
        JButton temizle = Tema.buton("Temizle", Tema.SOLUK);
        filtre.add(ara); filtre.add(temizle);
        ust.add(filtre, BorderLayout.CENTER);

        JPanel alt = new JPanel(new BorderLayout());
        alt.setOpaque(false);
        JButton detay = Tema.buton("Detay / Puan Ver", Tema.ALTIN);
        JPanel sol = new JPanel(new FlowLayout(FlowLayout.LEFT, 0, 0));
        sol.setOpaque(false);
        sol.add(detay);
        alt.add(sol, BorderLayout.WEST);
        sonuc.setForeground(Tema.SOLUK);
        alt.add(sonuc, BorderLayout.EAST);
        ust.add(alt, BorderLayout.SOUTH);

        add(ust, BorderLayout.NORTH);
        add(Tema.kaydir(tablo), BorderLayout.CENTER);
        JLabel ipucu = new JLabel("İpucu: Bir filme çift tıklayarak detaylarını görebilir ve puan verebilirsiniz.");
        ipucu.setForeground(Tema.SOLUK);
        add(ipucu, BorderLayout.SOUTH);

        ara.addActionListener(e -> yenile());
        metin.addActionListener(e -> yenile());
        temizle.addActionListener(e -> {
            metin.setText(""); yilMin.setText(""); yilMax.setText(""); minPuan.setText("");
            if (tur.getItemCount() > 0) tur.setSelectedIndex(0);
            yenile();
        });
        detay.addActionListener(e -> detayAc());
        tablo.addMouseListener(new MouseAdapter() {
            @Override public void mouseClicked(MouseEvent e) { if (e.getClickCount() == 2) detayAc(); }
        });

        tur.setPrototypeDisplayValue(new Lookup(0, "Bilim Kurgu  "));
        try {
            new TurDao().lookups(true).forEach(tur::addItem);
            if (tur.getItemCount() > 0) tur.setSelectedIndex(0);
        } catch (Exception e) { Mesaj.hata(this, e); }
    }

    @Override
    public void yenile() {
        try {
            Lookup t = (Lookup) tur.getSelectedItem();
            DefaultTableModel m = dao.ara(FormDialog.bosIseNull(metin.getText()),
                    t == null ? null : t.idVeyaNull(),
                    FormDialog.tamSayi(yilMin, "Başlangıç yılı", false),
                    FormDialog.tamSayi(yilMax, "Bitiş yılı", false),
                    FormDialog.ondalik(minPuan, "Minimum puan"));
            tablo.setModel(m);
            Tema.idSutunuDaralt(tablo);
            sonuc.setText(m.getRowCount() + " film bulundu");
        } catch (Exception e) { Mesaj.hata(this, e); }
    }

    private void detayAc() {
        int r = tablo.getSelectedRow();
        if (r < 0) { Mesaj.hata(this, "Lütfen bir film seçin."); return; }
        int id = ((Number) tablo.getModel().getValueAt(tablo.convertRowIndexToModel(r), 0)).intValue();
        new FilmDetayDialog(this, id, oturum).setVisible(true);
        yenile();
    }
}
