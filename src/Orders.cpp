#include "Workshop.h"

QStringList Workshop::openStages() const
{
    return {"Não iniciada", "Em diagnóstico", "Em execução"};
}

QStringList Workshop::closedStages() const
{
    return {"Finalizada", "Entregue"};
}

QStringList Workshop::paymentStatuses() const
{
    return {"Pendente", "Pagando parcelado", "Pago", "Não informado"};
}

bool Workshop::setOrderStage(int orderId, const QString &stage)
{
    return change([&] {
        const bool closed = closedStages().contains(stage);
        if (!closed && !openStages().contains(stage))
            throw std::runtime_error("Etapa de atendimento inválida.");
        auto query = db.execute("UPDATE orders SET stage=? WHERE id=? AND (closed IS NOT NULL)=?",
                                {stage, orderId, closed});
        if (!query.numRowsAffected())
            throw std::runtime_error("Essa etapa não está disponível para a OS.");
    });
}

bool Workshop::setOrderPaymentStatus(int orderId, const QString &status)
{
    return change([&] {
        if (!paymentStatuses().contains(status))
            throw std::runtime_error("Situação de pagamento inválida.");
        auto query = db.execute("UPDATE orders SET payment_status=? WHERE id=?", {status, orderId});
        if (!query.numRowsAffected())
            throw std::runtime_error("Ordem não encontrada.");
    });
}

static const QString orderTotals = QStringLiteral(
    "COALESCE(SUM(i.quantity*i.cents) FILTER (WHERE i.product_id IS NULL AND i.is_external=0),0) AS service_total,"
    "COALESCE(SUM(i.quantity*i.cents) FILTER (WHERE i.product_id IS NOT NULL),0) AS product_total,"
    "COALESCE(SUM(i.cents) FILTER (WHERE i.is_external=1),0) AS external_total,"
    "COALESCE(SUM(i.quantity*i.cents),0) AS total "
    "FROM orders o LEFT JOIN order_items i ON i.order_id=o.id ");

QVariantList Workshop::orders()
{
    return list("SELECT o.*,printf('OS %05d · %s',o.id,o.client_name) AS name,"
                "CASE WHEN o.vehicle_id IS NULL THEN '' ELSE o.plate || char(10) END "
                "|| o.stage || ' · ' || o.payment_status AS summary,"
                + orderTotals + "GROUP BY o.id ORDER BY o.id DESC");
}

QVariantList Workshop::clientOrders(int clientId)
{
    return orderHistory("o.client_id", clientId);
}

QVariantList Workshop::employeeOrders(int employeeId)
{
    return orderHistory("o.employee_id", employeeId);
}

QVariantList Workshop::orderHistory(const QString &contactColumn, int contactId)
{
    return list("SELECT o.id,printf('OS %05d',o.id) AS number,o.opened,o.closed,o.stage,o.payment_status,o.client_name,"
                "o.employee_name,o.plate,o.model,o.notes,GROUP_CONCAT(i.description, char(10)) AS items,"
                + orderTotals + "WHERE " + contactColumn + "=? GROUP BY o.id ORDER BY o.opened DESC,o.id DESC", {contactId});
}

bool Workshop::openOrder(int clientId, int vehicleId, int employeeId, const QString &notes)
{
    return change([&] {
        auto query = db.execute(
            "INSERT INTO orders(client_id,vehicle_id,employee_id,client_name,client_phone,plate,model,employee_name,notes) "
            "SELECT c.id,v.id,e.id,c.name,c.phone,COALESCE(v.plate,''),COALESCE(v.model,''),e.name,? "
            "FROM clients c JOIN employees e ON e.id=? AND e.active=1 "
            "LEFT JOIN vehicles v ON v.id=? AND v.client_id=c.id "
            "WHERE c.id=? AND (?=0 OR v.id IS NOT NULL)", {notes.trimmed(), employeeId, vehicleId, clientId, vehicleId});
        if (!query.numRowsAffected())
            throw std::runtime_error("Selecione um cliente e um funcionário ativo. Se informar um veículo, ele deve pertencer ao cliente.");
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

bool Workshop::addExternalCharge(int orderId, const QString &description, int cents)
{
    return change([&] {
        requireOpen(orderId);
        db.execute("INSERT INTO order_items(order_id,description,quantity,cents,is_external) VALUES (?,?,1,?,1)",
                   {orderId, description.trimmed(), cents});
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
            throw std::runtime_error("Inclua pelo menos um item antes de finalizar a OS.");
        for (const auto &entry : items) {
            const auto row = entry.toMap();
            if (!row.value("product_id").isNull())
                moveStock(row.value("product_id").toInt(), -row.value("quantity").toInt(),
                          QString("OS %1").arg(orderId), row.value("total_cents").toLongLong());
        }
        db.execute("UPDATE orders SET stage='Finalizada',notes=COALESCE(?,notes),closed=datetime('now','localtime') WHERE id=?",
                   {notes.trimmed(), orderId});
    });
}
