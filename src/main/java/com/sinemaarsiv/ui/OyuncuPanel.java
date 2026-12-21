package com.sinemaarsiv.ui;

import com.sinemaarsiv.dao.OyuncuDao;
import com.sinemaarsiv.dao.RaporDao;
import com.sinemaarsiv.dao.UlkeDao;
import com.sinemaarsiv.model.Lookup;
import com.sinemaarsiv.model.Oyuncu;

import javax.swing.*;
import javax.swing.table.DefaultTableModel;
import java.awt.*;
import java.util.List;

/** Oyuncu CRUD ekranı (yönetici) + filmografi görüntüleme. */
public class OyuncuPanel extends CrudPanel {
    private final OyuncuDao dao = new OyuncuDao();
    private final UlkeDao ulkeDao = new UlkeDao();

    private static final List<Lookup> CINSIYET = List.of(Lookup.BOS, new Lookup(1, "Erkek"), new Lookup(2, "Kadın"));

    public OyuncuPanel() {
        super("Oyuncular", true, true, true);
        JButton filmografi = Tema.buton("Filmografi", Tema.ALTIN);
        filmografi.addActionListener(e -> seciliIle(this::filmografiGoster));
        butonlar.add(filmografi);
    }

    @Override protected DefaultTableModel yukle(String f) throws Exception { return dao.listele(f); }
    @Override protected void ekle() throws Exception { form(new Oyuncu(0, "", "", null, null, null, "")); }
    @Override protected void duzenle(int id) throws Exception { form(dao.getir(id)); }
    @Override protected void sil(int id) throws Exception { dao.sil(id); }

    private void form(Oyuncu o) throws Exception {
        FormDialog f = new FormDialog(this, o.id() == 0 ? "Yeni Oyuncu" : "Oyuncu Düzenle");
        JTextField ad = f.metin("Ad *", o.ad());
        JTextField soyad = f.metin("Soyad *", o.soyad());
        JTextField dogum = f.metin("Doğum Tarihi", o.dogumTarihi());
        JComboBox<Lookup> cins = f.lookup("Cinsiyet", CINSIYET, "E".equals(o.cinsiyet()) ? 1 : "K".equals(o.cinsiyet()) ? 2 : 0);
        JComboBox<Lookup> ulke = f.lookup("Ülke", ulkeDao.lookups(), o.ulkeId());
        JTextArea bio = f.alan("Biyografi", o.biyografi(), 4);
        f.not("Tarih biçimi: YYYY-AA-GG");
        f.goster(() -> {
            int c = ((Lookup) cins.getSelectedItem()).id();
            dao.kaydet(new Oyuncu(o.id(), FormDialog.zorunlu(ad, "Ad"), FormDialog.zorunlu(soyad, "Soyad"),
                    FormDialog.tarih(dogum, "Doğum tarihi"), c == 1 ? "E" : c == 2 ? "K" : null,
                    ((Lookup) ulke.getSelectedItem()).idVeyaNull(), FormDialog.bosIseNull(bio.getText())));
        });
    }

    private void filmografiGoster(int id) throws Exception {
        Oyuncu o = dao.getir(id);
        JTable t = Tema.tablo();
        t.setModel(new RaporDao().oyuncuFilmografi(id));
        JScrollPane sp = Tema.kaydir(t);
        sp.setPreferredSize(new Dimension(720, 300));
        JOptionPane.showMessageDialog(this, sp, o.ad() + " " + o.soyad() + " - Filmografi (fn_oyuncu_filmografi)",
                JOptionPane.PLAIN_MESSAGE);
    }
}
