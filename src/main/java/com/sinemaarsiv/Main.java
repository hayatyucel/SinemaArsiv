package com.sinemaarsiv;

import com.sinemaarsiv.ui.GirisEkrani;
import com.sinemaarsiv.ui.Tema;

import javax.swing.*;

/**
 * Sinema Arşiv Yönetim Sistemi
 * Java Swing masaüstü uygulaması + PostgreSQL
 */
public class Main {
    public static void main(String[] args) {
        System.setProperty("awt.useSystemAAFontSettings", "on");
        SwingUtilities.invokeLater(() -> {
            Tema.uygula();
            new GirisEkrani().setVisible(true);
        });
    }
}
