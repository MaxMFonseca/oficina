#include "Workshop.h"

QVariantList Workshop::products()
{
    return list("SELECT * FROM product_stock ORDER BY name COLLATE NOCASE, id");
}

bool Workshop::saveProduct(int id, const QString &code, const QString &name, int cents, int distributorId)
{
    return change([&] {
        if (!db.rows("SELECT id FROM products WHERE code=? AND id<>?", {code.trimmed(), id}).isEmpty())
            throw std::runtime_error("Este código de produto já está cadastrado.");
        QVariantList values{code.trimmed(), name.trimmed(), cents, distributorId ? QVariant(distributorId) : QVariant()};
        if (id) {
            values.append(id);
            db.execute("UPDATE products SET code=?,name=?,cents=?,distributor_id=? WHERE id=?", values);
        } else {
            db.execute("INSERT INTO products(code,name,cents,distributor_id) VALUES (?,?,?,?)", values);
        }
    });
}
