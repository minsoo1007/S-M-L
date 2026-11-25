package wadiz.member.dao;

import java.sql.*;
import java.util.*;
import wadiz.common.DBManager;

public class ShippingAddressDAO {
    private static final String TABLE = "wadiz_shipping_address";
    private static final String[] FIELDS = {"address_name","receiver_name","receiver_phone","address","detail_address","zipcode","delivery_request"};

    public List<Map<String,String>> list(String user, boolean onlyDefault) throws Exception {
        String sql = "SELECT address_id,is_default," + String.join(",", FIELDS) + " FROM " + TABLE
                + " WHERE user_id=?" + (onlyDefault ? " AND is_default=1" : "") + " ORDER BY is_default DESC,address_id";
        List<Map<String,String>> addresses = new ArrayList<>();
        try (Connection c = DBManager.getConnection(); PreparedStatement p = c.prepareStatement(sql)) {
            p.setString(1,user);
            try (ResultSet rs = p.executeQuery()) {
                while (rs.next()) {
                    Map<String,String> row = new HashMap<>();
                    row.put("address_id", rs.getString("address_id"));
                    row.put("is_default", rs.getBoolean("is_default") ? "1" : "0");
                    for (String field : FIELDS) row.put(field, Objects.toString(rs.getString(field),""));
                    addresses.add(row);
                }
            }
        }
        return addresses;
    }

    private int update(Connection c, String sql, Object... values) throws SQLException {
        try (PreparedStatement p = c.prepareStatement(sql)) {
            for (int i=0; i<values.length; i++) p.setObject(i+1, values[i]);
            return p.executeUpdate();
        }
    }

    public void change(String user, String mode, int id, boolean makeDefault, Map<String,String> values) throws Exception {
        try (Connection c = DBManager.getConnection()) {
            c.setAutoCommit(false);
            try {
                try (PreparedStatement p = c.prepareStatement("SELECT user_id FROM wadiz_user WHERE user_id=? FOR UPDATE")) {
                    p.setString(1,user);
                    try (ResultSet rs = p.executeQuery()) {
                        if (!rs.next()) throw new IllegalArgumentException("회원 정보를 확인하세요.");
                    }
                }
                List<Integer> ids = new ArrayList<>();
                int current = 0;
                try (PreparedStatement p = c.prepareStatement("SELECT address_id,is_default FROM " + TABLE + " WHERE user_id=? ORDER BY address_id FOR UPDATE")) {
                    p.setString(1,user);
                    try (ResultSet rs = p.executeQuery()) {
                        while (rs.next()) {
                            ids.add(rs.getInt(1));
                            if (rs.getBoolean(2)) current = rs.getInt(1);
                        }
                    }
                }
                if (!(id == 0 && "shippingSave".equals(mode)) && !ids.contains(id))
                    throw new IllegalArgumentException("해당 배송지를 찾을 수 없습니다.");
                String where = " WHERE user_id=? AND address_id=?";
                if ("shippingDelete".equals(mode)) {
                    update(c,"DELETE FROM " + TABLE + where,user,id);
                    ids.remove(Integer.valueOf(id));
                    if (id == current && !ids.isEmpty())
                        update(c,"UPDATE " + TABLE + " SET is_default=1" + where,user,ids.get(0));
                } else {
                    boolean selected = ids.isEmpty() || current == id && id != 0 || makeDefault || "shippingDefault".equals(mode);
                    if (selected && current != 0 && current != id)
                        update(c,"UPDATE " + TABLE + " SET is_default=0" + where,user,current);
                    if ("shippingDefault".equals(mode)) {
                        update(c,"UPDATE " + TABLE + " SET is_default=1" + where,user,id);
                    } else {
                        List<Object> args = new ArrayList<>();
                        for (String field : FIELDS) args.add(values.get(field));
                        args.add(selected ? 1 : 0);
                        args.add(user);
                        String sql;
                        if (id == 0) {
                            sql = "INSERT INTO " + TABLE + " (" + String.join(",",FIELDS) + ",is_default,user_id) VALUES (?,?,?,?,?,?,?,?,?)";
                        } else {
                            args.add(id);
                            sql = "UPDATE " + TABLE + " SET " + String.join("=?,",FIELDS) + "=?,is_default=?" + where;
                        }
                        update(c,sql,args.toArray());
                    }
                }
                c.commit();
            } catch (Exception e) {
                c.rollback();
                throw e;
            }
        }
    }
}
