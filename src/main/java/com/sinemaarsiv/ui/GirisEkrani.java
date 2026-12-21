package com.sinemaarsiv.ui;

import com.sinemaarsiv.dao.KullaniciDao;
import com.sinemaarsiv.model.Kullanici;

import javax.swing.*;
import javax.swing.border.EmptyBorder;
import java.awt.*;

/** Kullanıcı giriş paneli (fn_giris) ve yeni üye kaydı. */
public class GirisEkrani extends JFrame {
    private final JTextField kullaniciAdi = new JTextField(20);
    private final JPasswordField sifre = new JPasswordField(20);
    private final KullaniciDao dao = new KullaniciDao();

    public GirisEkrani() {
        super("Sinema Arşiv Yönetim Sistemi - Giriş");
        setDefaultCloseOperation(EXIT_ON_CLOSE);
        setResizable(false);

        JPanel kok = new JPanel(new GridLayout(1, 2));

        // Sol: tanıtım bandı
        JPanel sol = new JPanel(new GridBagLayout()) {
            @Override protected void paintComponent(Graphics g) {
                Graphics2D g2 = (Graphics2D) g.create();
                g2.setPaint(new GradientPaint(0, 0, Tema.KOYU, getWidth(), getHeight(), new Color(0x3A, 0x22, 0x18)));
                g2.fillRect(0, 0, getWidth(), getHeight());
                // film şeridi delikleri
                g2.setColor(new Color(255, 255, 255, 25));
                for (int y = 10; y < getHeight(); y += 28) {
                    g2.fillRoundRect(12, y, 14, 16, 4, 4);
                    g2.fillRoundRect(getWidth() - 26, y, 14, 16, 4, 4);
                }
                g2.dispose();
            }
        };
        JLabel tanitim = new JLabel("<html><div style='text-align:center'>"
                + "<span style='font-size:44px'>🎬</span><br><br>"
                + "<span style='font-size:22px;color:white'><b>Sinema Arşiv</b></span><br>"
                + "<span style='font-size:13px;color:#E5A93C'>YÖNETİM SİSTEMİ</span><br><br>"
                + "<span style='font-size:11px;color:#B8BCC8'>Filmler • Yönetmenler • Oyuncular<br>Türler • Yapım Şirketleri • Değerlendirmeler</span>"
                + "</div></html>");
        sol.add(tanitim);
        kok.add(sol);

        // Sağ: form
        JPanel sag = new JPanel(new GridBagLayout());
        sag.setBackground(Color.WHITE);
        sag.setBorder(new EmptyBorder(30, 36, 30, 36));
        GridBagConstraints c = new GridBagConstraints();
        c.gridx = 0; c.fill = GridBagConstraints.HORIZONTAL; c.insets = new Insets(4, 0, 4, 0);

        JLabel b = Tema.baslik("Giriş Yap");
        c.gridy = 0; sag.add(b, c);
        JLabel alt = new JLabel("Hesabınızla oturum açın");
        alt.setForeground(Tema.SOLUK);
        c.gridy = 1; c.insets = new Insets(0, 0, 18, 0); sag.add(alt, c);
        c.insets = new Insets(4, 0, 4, 0);
        c.gridy = 2; sag.add(new JLabel("Kullanıcı Adı"), c);
        c.gridy = 3; sag.add(kullaniciAdi, c);
        c.gridy = 4; sag.add(new JLabel("Şifre"), c);
        c.gridy = 5; sag.add(sifre, c);

        JButton giris = Tema.buton("Giriş Yap", Tema.ALTIN);
        c.gridy = 6; c.insets = new Insets(16, 0, 6, 0); sag.add(giris, c);
        JButton kayit = Tema.buton("Yeni Üye Kaydı", Tema.KOYU_2);
        c.gridy = 7; c.insets = new Insets(4, 0, 4, 0); sag.add(kayit, c);

        JLabel demo = new JLabel("<html><span style='color:#6B707C;font-size:10px'>Deneme hesapları:<br>"
                + "Yönetici → admin / admin123<br>Üye → ahmet / uye123</span></html>");
        c.gridy = 8; c.insets = new Insets(18, 0, 0, 0); sag.add(demo, c);
        kok.add(sag);

        giris.addActionListener(e -> girisYap());
        sifre.addActionListener(e -> girisYap());
        kayit.addActionListener(e -> kayitOl());

        setContentPane(kok);
        setSize(760, 460);
        setLocationRelativeTo(null);
    }

    private void girisYap() {
        String k = kullaniciAdi.getText().trim();
        String s = new String(sifre.getPassword());
        if (k.isEmpty() || s.isEmpty()) { Mesaj.hata(this, "Kullanıcı adı ve şifre giriniz."); return; }
        setCursor(Cursor.getPredefinedCursor(Cursor.WAIT_CURSOR));
        try {
            Kullanici kullanici = dao.giris(k, s);
            if (kullanici == null) {
                Mesaj.hata(this, "Kullanıcı adı veya şifre hatalı ya da hesap pasif.");
                sifre.setText("");
                return;
            }
            dispose();
            new AnaPencere(kullanici).setVisible(true);
        } catch (Exception ex) {
            Mesaj.hata(this, ex);
        } finally {
            setCursor(Cursor.getDefaultCursor());
        }
    }

    private void kayitOl() {
        FormDialog f = new FormDialog(this, "Yeni Üye Kaydı");
        JTextField kadi = f.metin("Kullanıcı Adı *", "");
        JTextField ad = f.metin("Ad *", "");
        JTextField soyad = f.metin("Soyad *", "");
        JTextField email = f.metin("E-posta *", "");
        JPasswordField s1 = f.sifre("Şifre *");
        JPasswordField s2 = f.sifre("Şifre (Tekrar) *");
        f.not("Şifre en az 4 karakter olmalıdır. Yeni hesaplar 'Üye' tipinde açılır.");
        boolean ok = f.goster(() -> {
            String sifre1 = new String(s1.getPassword());
            if (!sifre1.equals(new String(s2.getPassword()))) throw new IllegalArgumentException("Şifreler eşleşmiyor.");
            dao.ekle(FormDialog.zorunlu(kadi, "Kullanıcı adı"), sifre1, FormDialog.zorunlu(ad, "Ad"),
                    FormDialog.zorunlu(soyad, "Soyad"), FormDialog.zorunlu(email, "E-posta"), "UYE");
        });
        if (ok) {
            kullaniciAdi.setText(kadi.getText().trim());
            sifre.requestFocus();
            Mesaj.bilgi(this, "Kaydınız oluşturuldu. Şimdi giriş yapabilirsiniz.");
        }
    }
}
