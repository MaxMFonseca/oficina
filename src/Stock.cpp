#include "Workshop.h"

QVariantList Workshop::movements(int productId)
{
    return list("SELECT * FROM stock_moves WHERE product_id=? ORDER BY id DESC", {productId});
}

void Workshop::moveStock(int productId, int quantity, const QString &reason, const QVariant &totalCents)
{
    auto product = db.execute("SELECT name,stock FROM product_stock WHERE id=?", {productId});
    if (!product.next())
        throw std::runtime_error("Produto não encontrado.");
    if (product.value(1).toLongLong() + quantity < 0)
        throw std::runtime_error(QString("Estoque insuficiente para %1.").arg(product.value(0).toString()).toStdString());
    db.execute("INSERT INTO stock_moves(product_id,quantity,reason,total_cents) VALUES (?,?,?,?)",
               {productId, quantity, reason.trimmed(), totalCents});
}

bool Workshop::adjustStock(int productId, int quantity, const QString &reason)
{
    return change([&] { moveStock(productId, quantity, reason); });
}
