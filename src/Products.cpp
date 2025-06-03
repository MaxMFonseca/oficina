#include "Workshop.h"

QVariantList Workshop::products()
{
    return list("SELECT * FROM products ORDER BY name COLLATE NOCASE, id");
}

bool Workshop::addProduct(const QString &code, const QString &name, int cents)
{
    return change([&] {
        db.execute("INSERT INTO products(code,name,cents) VALUES (?,?,?)",
                   {code.trimmed(), name.trimmed(), cents});
    });
}
