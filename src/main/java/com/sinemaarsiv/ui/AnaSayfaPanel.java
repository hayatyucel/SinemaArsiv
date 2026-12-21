package com.sinemaarsiv.ui;

import com.sinemaarsiv.dao.DegerlendirmeDao;
import com.sinemaarsiv.dao.RaporDao;
import com.sinemaarsiv.model.Kullanici;

import javax.swing.*;
import javax.swing.border.EmptyBorder;
import java.awt.*;
import java.util.Map;

/** Özet kartları + en iyi filmler + son değerlendirmeler. */
public class AnaSayfaPanel extends JPanel implements Yenilenebilir {
    private final RaporDao rapor = new RaporDao();
    private final JPanel kartlar = new JPanel(new GridLayout(1, 0, 12, 0));
    private final JTable enIyi = Tema.tablo();
    private final JTable sonYorumlar = Tema.tablo();

    public AnaSayfaPanel(Kullanici k) {
        super(new BorderLayout(0, 16));
        setBackground(Tema.ZEMIN);
        setBorder(new EmptyBorder(20, 22, 20, 22));

        JPanel ust = new JPanel(new BorderLayout(0, 14));
        ust.setOpaque(false);
        JLabel hos = Tema.baslik("Hoş geldiniz, " + k.ad() + "!");
        ust.add(hos, BorderLayout.NORTH);
        kartlar.setOpaque(false);
        ust.add(kartlar, BorderLayout.CENTER);
        add(ust, BorderLayout.NORTH);

        JPanel alt = new JPanel(new GridLayout(1, 2, 14, 0));
        alt.setOpaque(false);
        alt.add(bolum("En Yüksek Puanlı 10 Film", enIyi));
        alt.add(bolum("Son Değerlendirmeler", sonYorumlar));
        add(alt, BorderLayout.CENTER);
    }

    private JPanel bolum(String baslik, JTable t) {
        JPanel p = new JPanel(new BorderLayout(0, 8));
        p.setOpaque(false);
        JLabel l = new JLabel(baslik);
        l.setFont(Tema.KALIN.deriveFont(15f));
        p.add(l, BorderLayout.NORTH);
        p.add(Tema.kaydir(t), BorderLayout.CENTER);
        return p;
    }

    private JPanel kart(String etiket, Object deger, Color renk) {
        JPanel p = new JPanel(new BorderLayout());
        p.setBackground(Color.WHITE);
        p.setBorder(BorderFactory.createCompoundBorder(
                BorderFactory.createMatteBorder(0, 4, 0, 0, renk),
                BorderFactory.createCompoundBorder(BorderFactory.createLineBorder(Tema.CIZGI), new EmptyBorder(12, 14, 12, 14))));
        JLabel d = new JLabel(deger == null ? "-" : deger.toString());
        d.setFont(Tema.BUYUK);
        d.setForeground(Tema.YAZI);
        JLabel e = new JLabel(etiket);
        e.setForeground(Tema.SOLUK);
        p.add(d, BorderLayout.CENTER);
        p.add(e, BorderLayout.SOUTH);
        return p;
    }

    @Override
    public void yenile() {
        try {
            Map<String, Object> o = rapor.genelOzet();
            kartlar.removeAll();
            kartlar.add(kart("Film", o.get("film_sayisi"), Tema.ALTIN));
            kartlar.add(kart("Yönetmen", o.get("yonetmen_sayisi"), Tema.MAVI));
            kartlar.add(kart("Oyuncu", o.get("oyuncu_sayisi"), Tema.YESIL));
            kartlar.add(kart("Kullanıcı", o.get("kullanici_sayisi"), new Color(0x8E, 0x44, 0xAD)));
            kartlar.add(kart("Değerlendirme", o.get("degerlendirme_sayisi"), Tema.KIRMIZI));
            kartlar.add(kart("Ortalama Puan", o.get("ortalama_puan"), Tema.KOYU_2));
            kartlar.revalidate();
            kartlar.repaint();

            enIyi.setModel(rapor.enIyiFilmler(10, 1));
            if (enIyi.getColumnCount() > 0) enIyi.getColumnModel().getColumn(0).setMaxWidth(50);
            javax.swing.table.DefaultTableModel m = new DegerlendirmeDao().tumu("");
            while (m.getRowCount() > 15) m.removeRow(m.getRowCount() - 1);
            sonYorumlar.setModel(m);
            if (sonYorumlar.getColumnCount() > 0) sonYorumlar.removeColumn(sonYorumlar.getColumnModel().getColumn(0));
        } catch (Exception e) {
            Mesaj.hata(this, e);
        }
    }
}
