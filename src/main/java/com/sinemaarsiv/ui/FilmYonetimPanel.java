package com.sinemaarsiv.ui;

import com.sinemaarsiv.dao.FilmDao;
import com.sinemaarsiv.dao.SirketDao;
import com.sinemaarsiv.dao.TurDao;
import com.sinemaarsiv.dao.YonetmenDao;
import com.sinemaarsiv.model.Film;
import com.sinemaarsiv.model.Kullanici;
import com.sinemaarsiv.model.Lookup;

import javax.swing.*;
import javax.swing.table.DefaultTableModel;
import java.awt.*;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;

/** Film CRUD ekranı (yönetici). Ekleme/güncelleme/silme stored procedure'lerle yapılır. */
public class FilmYonetimPanel extends CrudPanel {
    private final FilmDao dao = new FilmDao();
    private final Kullanici oturum;

    public FilmYonetimPanel(Kullanici oturum) {
        super("Filmler", true, true, true);
        this.oturum = oturum;

        JButton kadro = Tema.buton("Oyuncu Kadrosu", Tema.ALTIN);
        kadro.addActionListener(e -> seciliIle(id -> { new KadroDialog(this, id).setVisible(true); yenile(); }));
        butonlar.add(kadro);

        JButton detay = Tema.buton("Detay", Tema.KOYU_2);
        detay.addActionListener(e -> seciliIle(id -> { new FilmDetayDialog(this, id, oturum).setVisible(true); yenile(); }));
        butonlar.add(detay);
    }

    @Override protected DefaultTableModel yukle(String f) throws Exception {
        return dao.ara(f, null, null, null, null);
    }

    @Override protected void ekle() throws Exception { form(null); }
    @Override protected void duzenle(int id) throws Exception { form(dao.getir(id)); }
    @Override protected void sil(int id) throws Exception { dao.sil(id); }

    private void form(Film film) throws Exception {
        boolean yeni = film == null;
        FormDialog f = new FormDialog(this, yeni ? "Yeni Film" : "Film Düzenle");
        JTextField baslik = f.metin("Başlık *", yeni ? "" : film.baslik());
        JTextField orj = f.metin("Orijinal Başlık", yeni ? "" : film.orijinalBaslik());
        JTextField yil = f.metin("Yayın Yılı *", yeni ? "" : film.yayinYili());
        JTextField sure = f.metin("Süre (dk)", yeni ? "" : film.sureDk());
        JTextField dil = f.metin("Dil", yeni ? "" : film.dil());
        JComboBox<Lookup> yonetmen = f.lookup("Yönetmen", new YonetmenDao().lookups(), yeni ? null : film.yonetmenId());
        JComboBox<Lookup> sirket = f.lookup("Yapım Şirketi", new SirketDao().lookups(), yeni ? null : film.sirketId());

        // Türler: onay kutuları
        int[] seciliTurler = yeni ? new int[0] : dao.turIdleri(film.id());
        JPanel turPanel = new JPanel(new GridLayout(0, 3, 6, 2));
        turPanel.setOpaque(false);
        List<JCheckBox> kutular = new ArrayList<>();
        List<Lookup> turler = new TurDao().lookups(false);
        for (Lookup t : turler) {
            JCheckBox c = new JCheckBox(t.ad());
            c.setOpaque(false);
            c.setSelected(Arrays.stream(seciliTurler).anyMatch(x -> x == t.id()));
            kutular.add(c);
            turPanel.add(c);
        }
        f.ozel("Türler", turPanel, false);
        JTextArea ozet = f.alan("Özet", yeni ? "" : film.ozet(), 4);

        f.goster(() -> {
            int[] secilen = new int[kutular.stream().filter(JCheckBox::isSelected).toList().size()];
            int k = 0;
            for (int i = 0; i < kutular.size(); i++) if (kutular.get(i).isSelected()) secilen[k++] = turler.get(i).id();
            if (secilen.length == 0) throw new IllegalArgumentException("En az bir tür seçmelisiniz.");

            String b = FormDialog.zorunlu(baslik, "Başlık");
            int y = FormDialog.tamSayi(yil, "Yayın yılı", true);
            Integer s = FormDialog.tamSayi(sure, "Süre", false);
            Integer yId = ((Lookup) yonetmen.getSelectedItem()).idVeyaNull();
            Integer sId = ((Lookup) sirket.getSelectedItem()).idVeyaNull();
            if (yeni) {
                int yeniId = dao.ekle(b, FormDialog.bosIseNull(orj.getText()), y, s, FormDialog.bosIseNull(dil.getText()),
                        FormDialog.bosIseNull(ozet.getText()), yId, sId, secilen);
                if (Mesaj.onay(this, "Film eklendi (ID: " + yeniId + ").\nŞimdi oyuncu kadrosunu eklemek ister misiniz?"))
                    SwingUtilities.invokeLater(() -> new KadroDialog(this, yeniId).setVisible(true));
            } else {
                dao.guncelle(film.id(), b, FormDialog.bosIseNull(orj.getText()), y, s, FormDialog.bosIseNull(dil.getText()),
                        FormDialog.bosIseNull(ozet.getText()), yId, sId, secilen);
            }
        });
    }
}
