package com.sinemaarsiv.ui;

import com.sinemaarsiv.dao.FilmDao;
import com.sinemaarsiv.dao.OyuncuDao;
import com.sinemaarsiv.model.Film;
import com.sinemaarsiv.model.Lookup;

import javax.swing.*;
import javax.swing.border.EmptyBorder;
import java.awt.*;

/** Bir filmin oyuncu kadrosunu (film_oyuncu ilişki tablosu) yönetir. */
public class KadroDialog extends JDialog {
    private final FilmDao dao = new FilmDao();
    private final int filmId;
    private final JTable tablo = Tema.tablo();

    public KadroDialog(Component owner, int filmId) {
        super(SwingUtilities.getWindowAncestor(owner), "Oyuncu Kadrosu", ModalityType.APPLICATION_MODAL);
        this.filmId = filmId;

        JPanel kok = new JPanel(new BorderLayout(0, 12));
        kok.setBorder(new EmptyBorder(16, 18, 16, 18));
        kok.setBackground(Tema.ZEMIN);

        String baslik;
        try {
            Film f = dao.getir(filmId);
            baslik = f.baslik() + " (" + f.yayinYili() + ")";
        } catch (Exception e) { baslik = "Film #" + filmId; }
        kok.add(Tema.baslik("Kadro: " + baslik), BorderLayout.NORTH);
        kok.add(Tema.kaydir(tablo), BorderLayout.CENTER);

        // Ekleme formu
        JComboBox<Lookup> oyuncu = new JComboBox<>();
        try { new OyuncuDao().lookups().forEach(oyuncu::addItem); } catch (Exception e) { Mesaj.hata(owner, e); }
        JTextField karakter = new JTextField(16);
        JComboBox<String> rolTipi = new JComboBox<>(new String[]{"Başrol", "Yardımcı", "Konuk"});
        JButton ekle = Tema.buton("Ekle / Güncelle", Tema.YESIL);
        JButton cikar = Tema.buton("Seçiliyi Çıkar", Tema.KIRMIZI);
        JButton kapat = Tema.buton("Kapat", Tema.SOLUK);

        ekle.addActionListener(e -> {
            try {
                Lookup o = (Lookup) oyuncu.getSelectedItem();
                if (o == null) throw new IllegalArgumentException("Oyuncu seçin.");
                dao.kadroKaydet(filmId, o.id(), FormDialog.bosIseNull(karakter.getText()), (String) rolTipi.getSelectedItem());
                karakter.setText("");
                yenile();
            } catch (Exception ex) { Mesaj.hata(this, ex); }
        });
        cikar.addActionListener(e -> {
            int r = tablo.getSelectedRow();
            if (r < 0) { Mesaj.hata(this, "Çıkarılacak oyuncuyu seçin."); return; }
            int oyuncuId = ((Number) tablo.getModel().getValueAt(tablo.convertRowIndexToModel(r), 0)).intValue();
            try { dao.kadroCikar(filmId, oyuncuId); yenile(); } catch (Exception ex) { Mesaj.hata(this, ex); }
        });
        kapat.addActionListener(e -> dispose());

        JPanel form = new JPanel(new FlowLayout(FlowLayout.LEFT, 8, 4));
        form.setOpaque(false);
        form.add(new JLabel("Oyuncu:")); form.add(oyuncu);
        form.add(new JLabel("Karakter:")); form.add(karakter);
        form.add(new JLabel("Rol:")); form.add(rolTipi);
        form.add(ekle);

        JPanel alt = new JPanel(new BorderLayout());
        alt.setOpaque(false);
        alt.add(form, BorderLayout.CENTER);
        JPanel sag = new JPanel(new FlowLayout(FlowLayout.RIGHT, 8, 4));
        sag.setOpaque(false);
        sag.add(cikar); sag.add(kapat);
        alt.add(sag, BorderLayout.SOUTH);
        kok.add(alt, BorderLayout.SOUTH);

        setContentPane(kok);
        setSize(860, 520);
        setLocationRelativeTo(getOwner());
        yenile();
    }

    private void yenile() {
        try {
            tablo.setModel(dao.kadro(filmId));
            Tema.idSutunuDaralt(tablo);
        } catch (Exception e) { Mesaj.hata(this, e); }
    }
}
