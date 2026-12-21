package com.sinemaarsiv.ui;

import com.sinemaarsiv.db.Database;

import javax.swing.*;
import java.awt.*;

/** Kullanıcıya bilgi / hata / onay mesajları. */
public final class Mesaj {
    private Mesaj() {}

    public static void hata(Component parent, Throwable e) {
        JOptionPane.showMessageDialog(parent, Database.hataMesaji(e), "Hata", JOptionPane.ERROR_MESSAGE);
    }

    public static void hata(Component parent, String mesaj) {
        JOptionPane.showMessageDialog(parent, mesaj, "Uyarı", JOptionPane.WARNING_MESSAGE);
    }

    public static void bilgi(Component parent, String mesaj) {
        JOptionPane.showMessageDialog(parent, mesaj, "Bilgi", JOptionPane.INFORMATION_MESSAGE);
    }

    public static boolean onay(Component parent, String mesaj) {
        return JOptionPane.showConfirmDialog(parent, mesaj, "Onay",
                JOptionPane.YES_NO_OPTION, JOptionPane.QUESTION_MESSAGE) == JOptionPane.YES_OPTION;
    }
}
