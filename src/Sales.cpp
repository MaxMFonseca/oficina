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
            moveStock(productId, -quantity, QString("Venda %1").arg(saleId));
        }
    });
}
