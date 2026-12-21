package com.sinemaarsiv.db;

import javax.swing.table.DefaultTableModel;
import java.io.FileInputStream;
import java.io.InputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.sql.*;
import java.util.*;

/**
 * Veritabanı bağlantısı ve ortak JDBC yardımcıları.
 * Tüm sorgular PreparedStatement ile çalışır (SQL Injection'a karşı güvenli).
 */
public final class Database {

    private static final Properties PROPS = new Properties();

    static {
        try {
            Path harici = Path.of("db.properties");
            if (Files.exists(harici)) {
                try (InputStream in = new FileInputStream(harici.toFile())) { PROPS.load(in); }
            } else {
                try (InputStream in = Database.class.getResourceAsStream("/db.properties")) {
                    if (in != null) PROPS.load(in);
                }
            }
        } catch (Exception e) {
            throw new ExceptionInInitializerError("db.properties okunamadı: " + e.getMessage());
        }
    }

    private Database() {}

    public static Connection getConnection() throws SQLException {
        Connection c = DriverManager.getConnection(
                PROPS.getProperty("db.url", "jdbc:postgresql://localhost:5432/sinema_arsiv"),
                PROPS.getProperty("db.user", "postgres"),
                PROPS.getProperty("db.password", "postgres"));
        try (Statement st = c.createStatement()) {
            st.execute("SET search_path TO " + PROPS.getProperty("db.schema", "sinema") + ", public");
        }
        return c;
    }

    /** Parametreleri PreparedStatement'a bağlar. int[] -> PostgreSQL INTEGER[] */
    static void bind(Connection c, PreparedStatement ps, Object... params) throws SQLException {
        for (int i = 0; i < params.length; i++) {
            Object p = params[i];
            if (p == null) {
                ps.setNull(i + 1, Types.NULL);
            } else if (p instanceof int[] arr) {
                Integer[] boxed = Arrays.stream(arr).boxed().toArray(Integer[]::new);
                ps.setArray(i + 1, c.createArrayOf("integer", boxed));
            } else {
                ps.setObject(i + 1, p);
            }
        }
    }

    /** INSERT / UPDATE / DELETE / CALL çalıştırır. */
    public static int execute(String sql, Object... params) throws SQLException {
        try (Connection c = getConnection(); PreparedStatement ps = c.prepareStatement(sql)) {
            bind(c, ps, params);
            return ps.executeUpdate();
        }
    }

    /** Tek bir değer döndüren sorgu (ör. INOUT parametreli CALL, COUNT). */
    public static Object scalar(String sql, Object... params) throws SQLException {
        try (Connection c = getConnection(); PreparedStatement ps = c.prepareStatement(sql)) {
            bind(c, ps, params);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? rs.getObject(1) : null;
            }
        }
    }

    /** Satırları Map listesi olarak döndürür. */
    public static List<Map<String, Object>> query(String sql, Object... params) throws SQLException {
        try (Connection c = getConnection(); PreparedStatement ps = c.prepareStatement(sql)) {
            bind(c, ps, params);
            try (ResultSet rs = ps.executeQuery()) {
                List<Map<String, Object>> list = new ArrayList<>();
                ResultSetMetaData md = rs.getMetaData();
                while (rs.next()) {
                    Map<String, Object> row = new LinkedHashMap<>();
                    for (int i = 1; i <= md.getColumnCount(); i++) row.put(md.getColumnLabel(i), rs.getObject(i));
                    list.add(row);
                }
                return list;
            }
        }
    }

    /** Sorgu sonucunu doğrudan JTable'a verilebilecek salt-okunur modele çevirir. */
    public static DefaultTableModel queryModel(String sql, Object... params) throws SQLException {
        try (Connection c = getConnection(); PreparedStatement ps = c.prepareStatement(sql)) {
            bind(c, ps, params);
            try (ResultSet rs = ps.executeQuery()) {
                ResultSetMetaData md = rs.getMetaData();
                int n = md.getColumnCount();
                String[] cols = new String[n];
                Class<?>[] types = new Class<?>[n];
                for (int i = 0; i < n; i++) {
                    cols[i] = baslikYap(md.getColumnLabel(i + 1));
                    types[i] = javaTipi(md.getColumnType(i + 1));
                }
                DefaultTableModel model = new DefaultTableModel(cols, 0) {
                    @Override public boolean isCellEditable(int r, int col) { return false; }
                    @Override public Class<?> getColumnClass(int col) { return types[col]; }
                };
                while (rs.next()) {
                    Object[] row = new Object[n];
                    for (int i = 0; i < n; i++) {
                        Object v = rs.getObject(i + 1);
                        if (v instanceof Timestamp ts) v = ts.toLocalDateTime().withNano(0).toString().replace('T', ' ');
                        if (v instanceof java.sql.Date d) v = d.toString();
                        row[i] = v;
                    }
                    model.addRow(row);
                }
                return model;
            }
        }
    }

    private static Class<?> javaTipi(int sqlType) {
        return switch (sqlType) {
            case Types.INTEGER, Types.SMALLINT, Types.TINYINT -> Integer.class;
            case Types.BIGINT -> Long.class;
            case Types.NUMERIC, Types.DECIMAL, Types.DOUBLE, Types.FLOAT, Types.REAL -> java.math.BigDecimal.class;
            default -> Object.class;
        };
    }

    /** "ortalama_puan" -> "Ortalama Puan" */
    static String baslikYap(String kolon) {
        Map<String, String> ozel = Map.of("film_id", "ID", "yonetmen_id", "ID", "oyuncu_id", "ID",
                "tur_id", "ID", "sirket_id", "ID", "kullanici_id", "ID", "ulke_id", "ID",
                "degerlendirme_id", "ID", "log_id", "ID", "sure_dk", "Süre (dk)");
        if (ozel.containsKey(kolon)) return ozel.get(kolon);
        Locale tr = Locale.forLanguageTag("tr");
        StringBuilder sb = new StringBuilder();
        for (String p : kolon.split("_")) {
            if (p.isEmpty()) continue;
            if (sb.length() > 0) sb.append(' ');
            String w = TR_KELIME.getOrDefault(p, p);
            sb.append(w.substring(0, 1).toUpperCase(tr)).append(w.substring(1));
        }
        return sb.toString();
    }

    /** Sütun adlarındaki ASCII kelimelerin Türkçe karakterli karşılıkları. */
    private static final Map<String, String> TR_KELIME = Map.ofEntries(
            Map.entry("baslik", "başlık"), Map.entry("yayin", "yayın"), Map.entry("yili", "yılı"),
            Map.entry("yonetmen", "yönetmen"), Map.entry("kullanici", "kullanıcı"), Map.entry("degerlendirme", "değerlendirme"),
            Map.entry("sayisi", "sayısı"), Map.entry("sira", "sıra"), Map.entry("ulke", "ülke"), Map.entry("sirket", "şirket"),
            Map.entry("tur", "tür"), Map.entry("turler", "türler"), Map.entry("adi", "adı"), Map.entry("dogum", "doğum"),
            Map.entry("yapim", "yapım"), Map.entry("kurulus", "kuruluş"), Map.entry("aciklama", "açıklama"),
            Map.entry("islem", "işlem"), Map.entry("giris", "giriş"), Map.entry("kayit", "kayıt"), Map.entry("verdigi", "verdiği"),
            Map.entry("ort", "ort."), Map.entry("donem", "dönem"), Map.entry("sure", "süre"), Map.entry("db", "DB"),
            Map.entry("id", "ID"), Map.entry("oy", "oy"), Map.entry("soyad", "soyad"));

    /** PostgreSQL hata mesajını kullanıcıya gösterilecek sade metne çevirir. */
    public static String hataMesaji(Throwable e) {
        String m = e.getMessage();
        if (m == null) return e.getClass().getSimpleName();
        if (m.contains("Connection refused") || m.contains("Bağlantı reddedildi"))
            return "Veritabanına bağlanılamadı. PostgreSQL sunucusunun çalıştığından ve db.properties ayarlarının doğru olduğundan emin olun.";
        if (m.contains("password authentication failed"))
            return "Veritabanı şifresi hatalı. db.properties dosyasındaki db.password değerini kontrol edin.";
        int nl = m.indexOf('\n');
        if (nl > 0) m = m.substring(0, nl);
        m = m.replaceFirst("^(ERROR|HATA):\\s*", "");
        if (m.contains("violates foreign key constraint"))
            return "Bu kayıt başka kayıtlar tarafından kullanıldığı için işlem yapılamadı.";
        if (m.contains("duplicate key value"))
            return "Bu değer zaten kayıtlı (tekrarlanan kayıt).";
        return m;
    }
}
