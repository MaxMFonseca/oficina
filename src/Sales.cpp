#include "Workshop.h"

bool Workshop::sell(int clientId, const QVariantList &cart)
{
    return change([&] {
        if (cart.isEmpty())
            throw std::runtime_error("Inclua um produto na venda.");
        const QVariant client = clientId ? QVariant(clientId) : QVariant();
        auto sale = db.execute("INSERT INTO sales(client_id,client_name) VALUES (?, "
                               "COALESCE((SELECT name FROM clients WHERE id=?),'Venda avulsa'))", {client, client});
        const int saleId = sale.lastInsertId().toInt();
        for (const auto &entry : cart) {
            const auto item = entry.toMap();
            const int productId = item.value("product_id").toInt();
            const int quantity = item.value("quantity").toInt();
            auto line = db.execute("INSERT INTO sale_items(sale_id,product_id,description,quantity,cents) "
                                   "SELECT ?,id,code || ' · ' || name,?,cents FROM products WHERE id=? AND cents=?",
                                   {saleId, quantity, productId, item.value("cents")});
            if (!line.numRowsAffected())
                throw std::runtime_error("O produto ou preço mudou. Inclua o item novamente.");
            moveStock(productId, -quantity, QString("Venda %1").arg(saleId),
                      quantity * item.value("cents").toLongLong());
        }
    });
}

QVariantList Workshop::sales()
{
    return list("SELECT s.*,printf('Venda %05d · %s',s.id,s.client_name) AS name, "
                "SUM(i.quantity*i.cents) AS total FROM sales s JOIN sale_items i ON i.sale_id=s.id "
                "GROUP BY s.id ORDER BY s.id DESC");
}

QVariantList Workshop::saleItems(int saleId)
{
    return list("SELECT *,quantity*cents AS subtotal FROM sale_items WHERE sale_id=? ORDER BY id", {saleId});
}
