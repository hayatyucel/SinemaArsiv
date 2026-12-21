package com.sinemaarsiv.ui;

import com.sinemaarsiv.dao.OyuncuDao;
import com.sinemaarsiv.dao.RaporDao;
import com.sinemaarsiv.model.Lookup;

import javax.swing.*;
import javax.swing.border.EmptyBorder;
import javax.swing.table.DefaultTableModel;
import java.awt.*;
import java.util.LinkedHashMap;
import java.util.Map;

/** Stored function tabanlı sorgu ve raporlar. */
public class RaporPanel extends JPanel implements Yenilenebilir {
    private final RaporDao dao = new RaporDao();
    private final JList<String> liste;
    private final JTable tablo = Tema.tablo();
    private final JLabel kaynak = new JLabel();
    private final JLabel aciklama = new JLabel();
    private final JSpinner limit = new JSpinner(new SpinnerNumberModel(10, 1, 100, 1));
    private final JSpinner minOy = new JSpinner(new SpinnerNumberModel(1, 0, 100, 1));
    private final JComboBox<Lookup> oyuncu = new JComboBox<>();
    private final JPanel parametreler = new JPanel(new FlowLayout(FlowLayout.LEFT, 8, 0));

    private record Rapor(String fonksiyon, String aciklama) {}
    private final Map<String, Rapor> raporlar = new LinkedHashMap<>();

    public RaporPanel(boolean yonetici) {
        super(new BorderLayout(14, 12));
        setBackground(Tema.ZEMIN);
        setBorder(new EmptyBorder(20, 22, 20, 22));

        raporlar.put("En Yüksek Puanlı Filmler", new Rapor("fn_en_iyi_filmler(limit, min_oy)", "Belirli sayıda oy almış filmler puana göre sıralanır (RANK)."));
        raporlar.put("Türlere Göre İstatistik", new Rapor("fn_tur_istatistik()", "Her türdeki film sayısı ve ortalama puan."));
        raporlar.put("Yönetmen İstatistikleri", new Rapor("fn_yonetmen_istatistik()", "Yönetmenlerin film sayısı, aktif oldukları yıllar ve ortalama puanları."));
        raporlar.put("Yapım Şirketi İstatistikleri", new Rapor("fn_sirket_istatistik()", "Şirket bazında film sayısı ve ortalama puan."));
        raporlar.put("Dönemlere Göre Filmler", new Rapor("fn_donem_istatistik()", "On yıllara göre film sayısı, ortalama puan ve süre."));
        raporlar.put("Oyuncu Filmografisi", new Rapor("fn_oyuncu_filmografi(oyuncu_id)", "Seçilen oyuncunun oynadığı filmler ve karakterleri."));
        if (yonetici)
            raporlar.put("En Aktif Kullanıcılar", new Rapor("fn_en_aktif_kullanicilar(limit)", "En çok değerlendirme yapan kullanıcılar."));

        liste = new JList<>(raporlar.keySet().toArray(new String[0]));
        liste.setFixedCellHeight(34);
        liste.setBorder(new EmptyBorder(4, 6, 4, 6));
        liste.setSelectionMode(ListSelectionModel.SINGLE_SELECTION);
        JScrollPane solKaydir = Tema.kaydir(liste);
        solKaydir.setPreferredSize(new Dimension(240, 0));

        add(Tema.baslik("Sorgular ve Raporlar"), BorderLayout.NORTH);
        add(solKaydir, BorderLayout.WEST);

        JPanel sag = new JPanel(new BorderLayout(0, 10));
        sag.setOpaque(false);
        JPanel bilgi = new JPanel(new GridLayout(0, 1, 0, 4));
        bilgi.setOpaque(false);
        aciklama.setFont(Tema.KALIN);
        kaynak.setForeground(Tema.SOLUK);
        bilgi.add(aciklama);
        bilgi.add(kaynak);
        parametreler.setOpaque(false);
        bilgi.add(parametreler);
        sag.add(bilgi, BorderLayout.NORTH);
        sag.add(Tema.kaydir(tablo), BorderLayout.CENTER);
        add(sag, BorderLayout.CENTER);

        try { new OyuncuDao().lookups().forEach(oyuncu::addItem); } catch (Exception e) { /* boş kalır */ }
        limit.addChangeListener(e -> calistir());
        minOy.addChangeListener(e -> calistir());
        oyuncu.addActionListener(e -> calistir());
        liste.addListSelectionListener(e -> { if (!e.getValueIsAdjusting()) calistir(); });
        liste.setSelectedIndex(0);
    }

    @Override public void yenile() { calistir(); }

    private void calistir() {
        String secili = liste.getSelectedValue();
        if (secili == null) return;
        Rapor r = raporlar.get(secili);
        aciklama.setText(r.aciklama());
        kaynak.setText("Kaynak (PostgreSQL fonksiyonu): sinema." + r.fonksiyon());

        parametreler.removeAll();
        try {
            DefaultTableModel m = switch (secili) {
                case "En Yüksek Puanlı Filmler" -> {
                    parametreler.add(new JLabel("Kaç film:")); parametreler.add(limit);
                    parametreler.add(new JLabel("En az oy:")); parametreler.add(minOy);
                    yield dao.enIyiFilmler((Integer) limit.getValue(), (Integer) minOy.getValue());
                }
                case "Türlere Göre İstatistik" -> dao.turIstatistik();
                case "Yönetmen İstatistikleri" -> dao.yonetmenIstatistik();
                case "Yapım Şirketi İstatistikleri" -> dao.sirketIstatistik();
                case "Dönemlere Göre Filmler" -> dao.donemIstatistik();
                case "Oyuncu Filmografisi" -> {
                    parametreler.add(new JLabel("Oyuncu:")); parametreler.add(oyuncu);
                    Lookup o = (Lookup) oyuncu.getSelectedItem();
                    yield o == null ? new DefaultTableModel() : dao.oyuncuFilmografi(o.id());
                }
                case "En Aktif Kullanıcılar" -> {
                    parametreler.add(new JLabel("Kaç kullanıcı:")); parametreler.add(limit);
                    yield dao.enAktifKullanicilar((Integer) limit.getValue());
                }
                default -> new DefaultTableModel();
            };
            tablo.setModel(m);
        } catch (Exception e) {
            Mesaj.hata(this, e);
        }
        parametreler.revalidate();
        parametreler.repaint();
    }
}
