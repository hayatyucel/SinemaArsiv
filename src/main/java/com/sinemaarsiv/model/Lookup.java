package com.sinemaarsiv.model;

/** ComboBox / liste elemanları için (id, görünen ad) çifti. id = 0 -> seçim yok */
public record Lookup(int id, String ad) {
    public static final Lookup BOS = new Lookup(0, "— Seçiniz —");
    public Integer idVeyaNull() { return id == 0 ? null : id; }
    @Override public String toString() { return ad; }
}
