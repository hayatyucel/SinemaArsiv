package com.sinemaarsiv.ui;

import com.sinemaarsiv.dao.KullaniciDao;
import com.sinemaarsiv.model.Kullanici;

import javax.swing.*;
import javax.swing.border.EmptyBorder;
import java.awt.*;

/** Oturum bilgileri ve şifre değiştirme (sp_sifre_degistir). */
public class ProfilPanel extends JPanel {

    public ProfilPanel(Kullanici k) {
        super(new BorderLayout(0, 14));
        setBackground(Tema.ZEMIN);
        setBorder(new EmptyBorder(20, 22, 20, 22));
        add(Tema.baslik("Profilim"), BorderLayout.NORTH);

        JPanel kart = Tema.kart();
        JPanel g = new JPanel(new GridBagLayout());
        g.setOpaque(false);
        GridBagConstraints c = new GridBagConstraints();
        c.anchor = GridBagConstraints.WEST;
        c.insets = new Insets(6, 0, 6, 16);
        String[][] satirlar = {
                {"Kullanıcı Adı", k.kullaniciAdi()}, {"Ad Soyad", k.adSoyad()},
                {"E-posta", k.email()}, {"Kullanıcı Tipi", k.yoneticiMi() ? "Yönetici" : "Üye"}};
        for (int i = 0; i < satirlar.length; i++) {
            c.gridy = i; c.gridx = 0;
            JLabel e = new JLabel(satirlar[i][0]); e.setForeground(Tema.SOLUK); g.add(e, c);
            c.gridx = 1;
            JLabel d = new JLabel(satirlar[i][1]); d.setFont(Tema.KALIN); g.add(d, c);
        }

        JPasswordField eski = new JPasswordField(18), yeni = new JPasswordField(18), tekrar = new JPasswordField(18);
        c.gridy = 10; c.gridx = 0; c.gridwidth = 2; c.insets = new Insets(22, 0, 6, 0);
        JLabel sb = new JLabel("Şifre Değiştir"); sb.setFont(Tema.KALIN); g.add(sb, c);
        c.gridwidth = 1; c.insets = new Insets(6, 0, 6, 16);
        Object[][] alanlar = {{"Mevcut Şifre", eski}, {"Yeni Şifre", yeni}, {"Yeni Şifre (Tekrar)", tekrar}};
        for (int i = 0; i < alanlar.length; i++) {
            c.gridy = 11 + i; c.gridx = 0; g.add(new JLabel((String) alanlar[i][0]), c);
            c.gridx = 1; g.add((Component) alanlar[i][1], c);
        }
        JButton degistir = Tema.buton("Şifreyi Değiştir", Tema.MAVI);
        c.gridy = 20; c.gridx = 1; g.add(degistir, c);
        degistir.addActionListener(e -> {
            String y = new String(yeni.getPassword());
            if (!y.equals(new String(tekrar.getPassword()))) { Mesaj.hata(this, "Yeni şifreler eşleşmiyor."); return; }
            try {
                new KullaniciDao().sifreDegistir(k.id(), new String(eski.getPassword()), y);
                eski.setText(""); yeni.setText(""); tekrar.setText("");
                Mesaj.bilgi(this, "Şifreniz değiştirildi.");
            } catch (Exception ex) { Mesaj.hata(this, ex); }
        });

        kart.add(g, BorderLayout.WEST);
        JPanel sar = new JPanel(new BorderLayout());
        sar.setOpaque(false);
        sar.add(kart, BorderLayout.NORTH);
        add(sar, BorderLayout.CENTER);
    }
}
