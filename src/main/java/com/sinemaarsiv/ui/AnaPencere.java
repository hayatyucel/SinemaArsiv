package com.sinemaarsiv.ui;

import com.sinemaarsiv.model.Kullanici;

import javax.swing.*;
import javax.swing.border.EmptyBorder;
import java.awt.*;
import java.util.ArrayList;
import java.util.List;

/**
 * Giriş sonrası ana pencere. Kullanıcı tipine göre farklı menüler gösterir:
 *  - YONETICI: tüm CRUD ekranları, kullanıcı yönetimi, raporlar, işlem günlüğü
 *  - UYE     : film keşfet, puan/yorum, değerlendirmelerim, raporlar, profil
 */
public class AnaPencere extends JFrame {
    private final CardLayout kartDuzeni = new CardLayout();
    private final JPanel icerik = new JPanel(kartDuzeni);
    private final JPanel menu = new JPanel();
    private final List<JButton> menuButonlari = new ArrayList<>();

    public AnaPencere(Kullanici k) {
        super("Sinema Arşiv Yönetim Sistemi - " + k.adSoyad() + (k.yoneticiMi() ? " (Yönetici)" : " (Üye)"));
        setDefaultCloseOperation(EXIT_ON_CLOSE);
        setSize(1280, 800);
        setMinimumSize(new Dimension(1050, 650));
        setLocationRelativeTo(null);

        // --- Sol menü ---
        menu.setLayout(new BoxLayout(menu, BoxLayout.Y_AXIS));
        menu.setBackground(Tema.KOYU);
        menu.setBorder(new EmptyBorder(18, 0, 18, 0));
        menu.setPreferredSize(new Dimension(230, 0));

        JLabel logo = new JLabel("<html><span style='font-size:18px'>🎬 Sinema</span><br>"
                + "<span style='font-size:11px;color:#E5A93C'>ARŞİV YÖNETİM SİSTEMİ</span></html>");
        logo.setForeground(Color.WHITE);
        logo.setFont(new Font("SansSerif", Font.BOLD, 18));
        logo.setBorder(new EmptyBorder(0, 20, 18, 10));
        logo.setAlignmentX(LEFT_ALIGNMENT);
        menu.add(logo);

        JLabel kul = new JLabel("<html>" + k.adSoyad() + "<br><span style='color:#9AA0AE'>"
                + (k.yoneticiMi() ? "Yönetici" : "Üye") + " • @" + k.kullaniciAdi() + "</span></html>");
        kul.setForeground(Color.WHITE);
        kul.setBorder(new EmptyBorder(0, 20, 16, 10));
        kul.setAlignmentX(LEFT_ALIGNMENT);
        menu.add(kul);
        menu.add(ayrac());

        icerik.setBackground(Tema.ZEMIN);

        if (k.yoneticiMi()) {
            ekle("Ana Sayfa", new AnaSayfaPanel(k));
            ekle("Filmler", new FilmYonetimPanel(k));
            ekle("Yönetmenler", new YonetmenPanel());
            ekle("Oyuncular", new OyuncuPanel());
            ekle("Film Türleri", new TurPanel());
            ekle("Yapım Şirketleri", new SirketPanel());
            ekle("Ülkeler", new UlkePanel());
            menu.add(ayrac());
            ekle("Kullanıcılar", new KullaniciPanel());
            ekle("Değerlendirmeler", new DegerlendirmeYonetimPanel(k));
            ekle("Raporlar", new RaporPanel(true));
            ekle("İşlem Günlüğü", new IslemLogPanel());
            ekle("Profilim", new ProfilPanel(k));
        } else {
            ekle("Ana Sayfa", new AnaSayfaPanel(k));
            ekle("Film Keşfet", new FilmKesfetPanel(k));
            ekle("Değerlendirmelerim", new DegerlendirmelerimPanel(k));
            ekle("Raporlar", new RaporPanel(false));
            ekle("Profilim", new ProfilPanel(k));
        }

        menu.add(Box.createVerticalGlue());
        JButton cikis = menuButonu("⎋  Çıkış Yap");
        cikis.addActionListener(e -> {
            if (Mesaj.onay(this, "Oturumu kapatmak istiyor musunuz?")) {
                dispose();
                new GirisEkrani().setVisible(true);
            }
        });
        menu.add(cikis);

        getContentPane().setLayout(new BorderLayout());
        getContentPane().add(menu, BorderLayout.WEST);
        getContentPane().add(icerik, BorderLayout.CENTER);

        if (!menuButonlari.isEmpty()) menuButonlari.get(0).doClick();
    }

    private Component ayrac() {
        JSeparator s = new JSeparator();
        s.setForeground(Tema.KOYU_2);
        s.setMaximumSize(new Dimension(Integer.MAX_VALUE, 1));
        s.setAlignmentX(LEFT_ALIGNMENT);
        JPanel p = new JPanel(new BorderLayout());
        p.setOpaque(false);
        p.setBorder(new EmptyBorder(6, 0, 6, 0));
        p.setMaximumSize(new Dimension(Integer.MAX_VALUE, 14));
        p.setAlignmentX(LEFT_ALIGNMENT);
        p.add(s);
        return p;
    }

    private JButton menuButonu(String yazi) {
        JButton b = new JButton(yazi);
        b.setUI(new javax.swing.plaf.basic.BasicButtonUI());
        b.setHorizontalAlignment(SwingConstants.LEFT);
        b.setForeground(new Color(0xD5, 0xD8, 0xE0));
        b.setBackground(Tema.KOYU);
        b.setFont(Tema.NORMAL.deriveFont(14f));
        b.setBorder(new EmptyBorder(10, 22, 10, 10));
        b.setFocusPainted(false);
        b.setCursor(Cursor.getPredefinedCursor(Cursor.HAND_CURSOR));
        b.setMaximumSize(new Dimension(Integer.MAX_VALUE, 42));
        b.setAlignmentX(LEFT_ALIGNMENT);
        return b;
    }

    private void ekle(String ad, JComponent panel) {
        icerik.add(panel, ad);
        JButton b = menuButonu(ad);
        b.addActionListener(e -> {
            for (JButton x : menuButonlari) {
                x.setBackground(Tema.KOYU);
                x.setForeground(new Color(0xD5, 0xD8, 0xE0));
                x.setBorder(new EmptyBorder(10, 22, 10, 10));
            }
            b.setBackground(Tema.KOYU_2);
            b.setForeground(Tema.ALTIN);
            b.setBorder(BorderFactory.createCompoundBorder(
                    BorderFactory.createMatteBorder(0, 4, 0, 0, Tema.ALTIN), new EmptyBorder(10, 18, 10, 10)));
            kartDuzeni.show(icerik, ad);
            if (panel instanceof Yenilenebilir y) y.yenile();
        });
        menuButonlari.add(b);
        menu.add(b);
    }
}
