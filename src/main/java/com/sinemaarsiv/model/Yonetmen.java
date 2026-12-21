package com.sinemaarsiv.model;

import java.time.LocalDate;

public record Yonetmen(int id, String ad, String soyad, LocalDate dogumTarihi,
                       Integer ulkeId, String biyografi) {}
