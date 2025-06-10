#include "Workshop.h"

QVariantList Workshop::movements(int productId)
{
    return list("SELECT *,total_cents IS NOT NULL AS has_amount FROM stock_moves WHERE product_id=? ORDER BY id DESC", {productId});
}

void Workshop::moveStock(int productId, int quantity, const QString &reason, qint64 totalCents)
{
    auto product = db.execute("SELECT name,stock FROM product_stock WHERE id=?", {productId});
    if (!product.next())
        throw std::runtime_error("Produto não encontrado.");
    if (product.value(1).toLongLong() + quantity < 0)
        throw std::runtime_error(QString("Estoque insuficiente para %1.").arg(product.value(0).toString()).toStdString());
    db.execute("INSERT INTO stock_moves(product_id,quantity,reason,total_cents) VALUES (?,?,?,?)",
               {productId, quantity, reason.trimmed(), totalCents});
}

bool Workshop::adjustStock(int productId, int quantity, const QString &reason, qint64 amountCents, bool perUnit)
{
    return change([&] {
        if (quantity == 0 || quantity < -999999 || quantity > 999999)
            throw std::runtime_error("Informe uma quantidade entre 1 e 999999 unidades.");
        const qint64 maxAmount = perUnit ? 99999999LL : 99999999999999LL;
        if (amountCents < 0 || amountCents > maxAmount)
            throw std::runtime_error("Informe um valor válido para o movimento.");
        const qint64 total = perUnit ? amountCents * qAbs(quantity) : amountCents;
        const QString note = reason.trimmed();
        const QString movement = quantity > 0 ? "Entrada manual" : "Saída manual";
        moveStock(productId, quantity, note.isEmpty() ? movement : note, total);
    });
}
