package com.sinemaarsiv.dao;

import com.sinemaarsiv.db.Database;
import com.sinemaarsiv.model.Lookup;

import java.sql.SQLException;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

/** DAO sınıflarının ortak dönüşüm yardımcıları. */
final class DaoUtil {
    private DaoUtil() {}

    static Integer intOrNull(Object o) { return o == null ? null : ((Number) o).intValue(); }
    static int intVal(Object o) { return o == null ? 0 : ((Number) o).intValue(); }
    static double dblVal(Object o) { return o == null ? 0 : ((Number) o).doubleValue(); }
    static String str(Object o) { return o == null ? null : o.toString(); }
    static LocalDate date(Object o) {
        if (o == null) return null;
        if (o instanceof java.sql.Date d) return d.toLocalDate();
        if (o instanceof LocalDate l) return l;
        return LocalDate.parse(o.toString());
    }
    static java.sql.Date sqlDate(LocalDate d) { return d == null ? null : java.sql.Date.valueOf(d); }

    /** "SELECT id, ad ..." sorgusunu Lookup listesine çevirir. */
    static List<Lookup> lookups(String sql, boolean bosEkle) throws SQLException {
        List<Lookup> list = new ArrayList<>();
        if (bosEkle) list.add(Lookup.BOS);
        for (Map<String, Object> r : Database.query(sql)) {
            Object[] v = r.values().toArray();
            list.add(new Lookup(intVal(v[0]), str(v[1])));
        }
        return list;
    }

    static Map<String, Object> tek(List<Map<String, Object>> rows, String ne) {
        if (rows.isEmpty()) throw new IllegalStateException(ne + " bulunamadı.");
        return rows.get(0);
    }
}
