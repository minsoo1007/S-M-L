package wadiz.delivery.dao;

import java.sql.*;
import wadiz.common.DBManager;

public class DeliveryDAO {
    public String[] find(int orderId, String userId) throws Exception {
        return lookup(orderId, userId, false);
    }

    public String[] findForAdmin(int orderId) throws Exception {
        return lookup(orderId, null, true);
    }

    private String[] lookup(int orderId, String userId, boolean adminView) throws Exception {
        String sql = "SELECT d.carrier_code, d.tracking_number FROM wadiz_orders o "
                + "LEFT JOIN wadiz_delivery d ON d.order_id = o.order_id "
                + "WHERE o.order_id = ?" + (adminView ? "" : " AND o.user_id = ?");
        try (Connection con = DBManager.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {
            ps.setInt(1, orderId);
            if (!adminView) ps.setString(2, userId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? new String[]{rs.getString(1), rs.getString(2)} : null;
            }
        }
    }
}

