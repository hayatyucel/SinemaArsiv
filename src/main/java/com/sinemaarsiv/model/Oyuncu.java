package com.sinemaarsiv.model;

import java.time.LocalDate;

public record Oyuncu(int id, String ad, String soyad, LocalDate dogumTarihi,
                     String cinsiyet, Integer ulkeId, String biyografi) {}
