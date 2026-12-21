package com.sinemaarsiv.model;

/** Sisteme giriş yapmış / listelenen kullanıcı. rolAdi: YONETICI veya UYE */
public record Kullanici(int id, String kullaniciAdi, String ad, String soyad,
                        String email, String rolAdi, boolean aktif) {
    public boolean yoneticiMi() { return "YONETICI".equals(rolAdi); }
    public String adSoyad() { return ad + " " + soyad; }
}
