package com.sinemaarsiv.ui;

import com.sinemaarsiv.dao.DegerlendirmeDao;
import com.sinemaarsiv.dao.FilmDao;
import com.sinemaarsiv.model.Film;
import com.sinemaarsiv.model.Kullanici;

import javax.swing.*;
import javax.swing.border.EmptyBorder;
import java.awt.*;
import java.util.Map;

/** Film detayı: bilgiler, kadro, değerlendirmeler ve kullanıcının kendi puanı. */
public class FilmDetayDialog extends JDialog {
    private final FilmDao filmDao = new FilmDao();
    private final DegerlendirmeDao degDao = new DegerlendirmeDao();
    private final int filmId;
    private final Kullanici oturum;

    private final JLabel lblBaslik = new JLabel();
    private final JLabel lblAlt = new JLabel();
    private final JLabel lblPuan = new JLabel();
    private final JLabel lblOy = new JLabel();
    private final JTextArea ozet = new JTextArea(4, 40);
    private final JPanel bilgiler = new JPanel(new GridLayout(0, 2, 10, 6));
    private final JTable kadro = Tema.tablo();
    private final JTable yorumlar = Tema.tablo();
    private final JSpinner puan = new JSpinner(new SpinnerNumberModel(8, 1, 10, 1));
    private final JTextArea yorum = new JTextArea(3, 30);
    private final JButton btnSil = Tema.buton("Puanımı Sil", Tema.KIRMIZI);
    private Integer benimDegerlendirmeId;

    public FilmDetayDialog(Component owner, int filmId, Kullanici oturum) {
        super(SwingUtilities.getWindowAncestor(owner), "Film Detayı", ModalityType.APPLICATION_MODAL);
        this.filmId = filmId;
        this.oturum = oturum;

        JPanel kok = new JPanel(new BorderLayout(0, 12));
        kok.setBackground(Tema.ZEMIN);
        kok.setBorder(new EmptyBorder(0, 0, 14, 0));

        // --- Üst bant ---
        JPanel bant = new JPanel(new BorderLayout());
        bant.setBackground(Tema.KOYU);
        bant.setBorder(new EmptyBorder(18, 22, 18, 22));
        lblBaslik.setFont(Tema.BUYUK);
        lblBaslik.setForeground(Color.WHITE);
        lblAlt.setForeground(new Color(0xB8, 0xBC, 0xC8));
        JPanel sol = new JPanel(new GridLayout(2, 1));
        sol.setOpaque(false);
        sol.add(lblBaslik); sol.add(lblAlt);
        bant.add(sol, BorderLayout.CENTER);
        lblPuan.setFont(new Font("SansSerif", Font.BOLD, 34));
        lblPuan.setForeground(Tema.ALTIN);
        lblPuan.setHorizontalAlignment(SwingConstants.RIGHT);
        lblOy.setForeground(new Color(0xB8, 0xBC, 0xC8));
        lblOy.setHorizontalAlignment(SwingConstants.RIGHT);
        JPanel puanP = new JPanel(new GridLayout(2, 1));
        puanP.setOpaque(false);
        puanP.add(lblPuan); puanP.add(lblOy);
        bant.add(puanP, BorderLayout.EAST);
        kok.add(bant, BorderLayout.NORTH);

        // --- Orta: bilgi + sekmeler ---
        JPanel orta = new JPanel(new BorderLayout(0, 10));
        orta.setOpaque(false);
        orta.setBorder(new EmptyBorder(0, 18, 0, 18));

        JPanel bilgiKart = Tema.kart();
        bilgiler.setOpaque(false);
        bilgiKart.add(bilgiler, BorderLayout.NORTH);
        ozet.setLineWrap(true); ozet.setWrapStyleWord(true); ozet.setEditable(false);
        ozet.setOpaque(false); ozet.setBorder(new EmptyBorder(10, 0, 0, 0));
        bilgiKart.add(ozet, BorderLayout.CENTER);
        orta.add(bilgiKart, BorderLayout.NORTH);

        JTabbedPane sekmeler = new JTabbedPane();
        sekmeler.addTab("Oyuncu Kadrosu", Tema.kaydir(kadro));
        JPanel yorumPanel = new JPanel(new BorderLayout(0, 6));
        yorumPanel.add(Tema.kaydir(yorumlar), BorderLayout.CENTER);
        if (oturum.yoneticiMi()) {
            JButton yorumSil = Tema.buton("Seçili Değerlendirmeyi Sil", Tema.KIRMIZI);
            yorumSil.addActionListener(e -> seciliYorumuSil());
            JPanel p = new JPanel(new FlowLayout(FlowLayout.RIGHT));
            p.add(yorumSil);
            yorumPanel.add(p, BorderLayout.SOUTH);
        }
        sekmeler.addTab("Kullanıcı Değerlendirmeleri", yorumPanel);
        orta.add(sekmeler, BorderLayout.CENTER);
        kok.add(orta, BorderLayout.CENTER);

        // --- Alt: puan ver ---
        JPanel puanKart = Tema.kart();
        puanKart.setBorder(BorderFactory.createCompoundBorder(
                BorderFactory.createTitledBorder(BorderFactory.createLineBorder(Tema.CIZGI), "Puanım ve Yorumum"),
                new EmptyBorder(6, 10, 6, 10)));
        JPanel pSol = new JPanel(new FlowLayout(FlowLayout.LEFT, 8, 0));
        pSol.setOpaque(false);
        pSol.add(new JLabel("Puan (1-10):"));
        pSol.add(puan);
        yorum.setLineWrap(true); yorum.setWrapStyleWord(true);
        JButton kaydet = Tema.buton("Kaydet", Tema.YESIL);
        kaydet.addActionListener(e -> puanKaydet());
        btnSil.addActionListener(e -> puanSil());
        JPanel pSag = new JPanel(new FlowLayout(FlowLayout.RIGHT, 6, 0));
        pSag.setOpaque(false);
        pSag.add(btnSil); pSag.add(kaydet);
        JPanel pIc = new JPanel(new BorderLayout(10, 0));
        pIc.setOpaque(false);
        pIc.add(pSol, BorderLayout.WEST);
        pIc.add(new JScrollPane(yorum), BorderLayout.CENTER);
        pIc.add(pSag, BorderLayout.EAST);
        puanKart.add(pIc);
        JPanel altSar = new JPanel(new BorderLayout());
        altSar.setOpaque(false);
        altSar.setBorder(new EmptyBorder(0, 18, 0, 18));
        altSar.add(puanKart);
        kok.add(altSar, BorderLayout.SOUTH);

        setContentPane(kok);
        setSize(900, 720);
        setLocationRelativeTo(getOwner());
        yukle();
    }

    private void bilgi(String etiket, Object deger) {
        JLabel e = new JLabel(etiket);
        e.setForeground(Tema.SOLUK);
        JLabel d = new JLabel(deger == null ? "-" : deger.toString());
        d.setFont(Tema.KALIN);
        JPanel p = new JPanel(new BorderLayout(8, 0));
        p.setOpaque(false);
        p.add(e, BorderLayout.WEST);
        p.add(d, BorderLayout.CENTER);
        bilgiler.add(p);
    }

    private void yukle() {
        try {
            Film f = filmDao.getir(filmId);
            setTitle("Film Detayı - " + f.baslik());
            lblBaslik.setText(f.baslik());
            lblAlt.setText((f.orijinalBaslik() != null && !f.orijinalBaslik().equals(f.baslik()) ? f.orijinalBaslik() + "  •  " : "")
                    + f.yayinYili() + (f.sureDk() != null ? "  •  " + f.sureDk() + " dk" : ""));
            lblPuan.setText(f.degerlendirmeSayisi() == 0 ? "—" : String.format("★ %.1f", f.ortalamaPuan()));
            lblOy.setText(f.degerlendirmeSayisi() + " değerlendirme");

            bilgiler.removeAll();
            bilgi("Yönetmen:", f.yonetmen());
            bilgi("Türler:", f.turler());
            bilgi("Yapım Şirketi:", f.sirketAdi());
            bilgi("Dil:", f.dil());
            ozet.setText(f.ozet() == null ? "" : f.ozet());
            bilgiler.revalidate();

            kadro.setModel(filmDao.kadro(filmId));
            if (kadro.getColumnCount() > 0) kadro.removeColumn(kadro.getColumnModel().getColumn(0));
            yorumlar.setModel(degDao.filmeGore(filmId));
            Tema.idSutunuDaralt(yorumlar);
            if (yorumlar.getColumnCount() > 3) yorumlar.getColumnModel().getColumn(3).setPreferredWidth(360);

            Map<String, Object> benim = degDao.kullaniciPuani(filmId, oturum.id());
            if (benim != null) {
                benimDegerlendirmeId = ((Number) benim.get("degerlendirme_id")).intValue();
                puan.setValue(((Number) benim.get("puan")).intValue());
                yorum.setText(benim.get("yorum") == null ? "" : benim.get("yorum").toString());
            } else {
                benimDegerlendirmeId = null;
            }
            btnSil.setVisible(benimDegerlendirmeId != null);
        } catch (Exception e) {
            Mesaj.hata(this, e);
        }
    }

    private void puanKaydet() {
        try {
            degDao.kaydet(filmId, oturum.id(), (Integer) puan.getValue(), yorum.getText());
            yukle();   // trigger yeni ortalamayı hesapladı
            Mesaj.bilgi(this, "Değerlendirmeniz kaydedildi.");
        } catch (Exception e) { Mesaj.hata(this, e); }
    }

    private void puanSil() {
        if (benimDegerlendirmeId == null || !Mesaj.onay(this, "Değerlendirmeniz silinsin mi?")) return;
        try {
            degDao.sil(benimDegerlendirmeId, oturum.id());
            yorum.setText("");
            yukle();
        } catch (Exception e) { Mesaj.hata(this, e); }
    }

    private void seciliYorumuSil() {
        int r = yorumlar.getSelectedRow();
        if (r < 0) { Mesaj.hata(this, "Silinecek değerlendirmeyi seçin."); return; }
        int id = ((Number) yorumlar.getModel().getValueAt(yorumlar.convertRowIndexToModel(r), 0)).intValue();
        if (!Mesaj.onay(this, "Seçili değerlendirme silinsin mi?")) return;
        try { degDao.sil(id, oturum.id()); yukle(); } catch (Exception e) { Mesaj.hata(this, e); }
    }
}
