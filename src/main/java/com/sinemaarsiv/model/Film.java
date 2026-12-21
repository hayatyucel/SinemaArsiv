package com.sinemaarsiv.model;

public record Film(int id, String baslik, String orijinalBaslik, int yayinYili, Integer sureDk,
                   String dil, String ozet, Integer yonetmenId, String yonetmen,
                   Integer sirketId, String sirketAdi, String turler,
                   double ortalamaPuan, int degerlendirmeSayisi) {}
