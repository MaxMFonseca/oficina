#include "Workshop.h"

QVariantList Workshop::orders()
{
    return list("SELECT *,printf('OS %05d · %s',id,client_name) AS name FROM orders ORDER BY id DESC");
}

QVariantList Workshop::employeeOrders(int employeeId)
{
    return list("SELECT o.id,printf('OS %05d',o.id) AS number,o.opened,o.closed,o.client_name,"
                "o.plate,o.model,o.notes,GROUP_CONCAT(i.description, char(10)) AS items, "
                "COALESCE(SUM(i.quantity*i.cents) FILTER (WHERE i.product_id IS NULL),0) AS service_total, "
                "COALESCE(SUM(i.quantity*i.cents) FILTER (WHERE i.product_id IS NOT NULL),0) AS product_total, "
                "COALESCE(SUM(i.quantity*i.cents),0) AS total "
                "FROM orders o LEFT JOIN order_items i ON i.order_id=o.id "
                "WHERE o.employee_id=? GROUP BY o.id ORDER BY o.opened DESC,o.id DESC", {employeeId});
}

bool Workshop::openOrder(int clientId, int vehicleId, int employeeId, const QString &notes)
{
    return change([&] {
        auto query = db.execute(
            "INSERT INTO orders(vehicle_id,employee_id,client_name,client_phone,plate,model,employee_name,notes) "
            "SELECT v.id,e.id,c.name,c.phone,v.plate,v.model,e.name,? "
            "FROM vehicles v JOIN clients c ON c.id=v.client_id JOIN employees e ON e.id=? AND e.active=1 "
            "WHERE v.id=? AND c.id=?", {notes.trimmed(), employeeId, vehicleId, clientId});
        if (!query.numRowsAffected())
            throw std::runtime_error("Selecione um veículo do cliente e um funcionário ativo.");
    });
}

void Workshop::requireOpen(int orderId)
{
    if (db.rows("SELECT id FROM orders WHERE id=? AND closed IS NULL", {orderId}).isEmpty())
        throw std::runtime_error("A ordem de serviço precisa estar aberta.");
}

QVariantList Workshop::orderItems(int orderId)
{
    return list("SELECT *,quantity*cents AS subtotal FROM order_items WHERE order_id=? ORDER BY id", {orderId});
}

bool Workshop::updateNotes(int orderId, const QString &notes)
{
    return change([&] {
        requireOpen(orderId);
        db.execute("UPDATE orders SET notes=? WHERE id=?", {notes.trimmed(), orderId});
    });
}

bool Workshop::addService(int orderId, const QString &description, int quantity, int cents)
{
    return change([&] {
        requireOpen(orderId);
        db.execute("INSERT INTO order_items(order_id,description,quantity,cents) VALUES (?,?,?,?)",
                   {orderId, description.trimmed(), quantity, cents});
    });
}

bool Workshop::removeItem(int orderId, int itemId)
{
    return change([&] {
        requireOpen(orderId);
        db.execute("DELETE FROM order_items WHERE order_id=? AND id=?", {orderId, itemId});
    });
}

bool Workshop::addOrderProduct(int orderId, int productId, int quantity)
{
    return change([&] {
        requireOpen(orderId);
        auto query = db.execute(
            "INSERT INTO order_items(order_id,product_id,description,quantity,cents) "
            "SELECT ?,id,code || ' · ' || name,?,cents FROM products WHERE id=?",
            {orderId, quantity, productId});
        if (!query.numRowsAffected())
            throw std::runtime_error("Produto não encontrado.");
    });
}

bool Workshop::closeOrder(int orderId, const QString &notes)
{
    return change([&] {
        requireOpen(orderId);
        const auto items = db.rows("SELECT product_id,quantity,quantity*cents AS total_cents FROM order_items WHERE order_id=?", {orderId});
        if (items.isEmpty())
            throw std::runtime_error("Inclua um serviço ou produto antes de finalizar.");
        for (const auto &entry : items) {
            const auto row = entry.toMap();
            if (!row.value("product_id").isNull())
                moveStock(row.value("product_id").toInt(), -row.value("quantity").toInt(),
                          QString("OS %1").arg(orderId), row.value("total_cents").toLongLong());
        }
        db.execute("UPDATE orders SET notes=COALESCE(?,notes),closed=datetime('now','localtime') WHERE id=?",
                   {notes.trimmed(), orderId});
    });
}
