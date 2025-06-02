#include "Workshop.h"

QVariantList Workshop::clients()
{
    return list("SELECT * FROM clients ORDER BY name COLLATE NOCASE, id");
}

bool Workshop::addClient(const QString &name, const QString &phone)
{
    return change([&] {
        db.execute("INSERT INTO clients(name,phone) VALUES (?,?)", {name.trimmed(), phone.trimmed()});
    });
}

bool Workshop::editClient(int id, const QString &name, const QString &phone)
{
    return change([&] {
        db.execute("UPDATE clients SET name=?,phone=? WHERE id=?", {name.trimmed(), phone.trimmed(), id});
    });
}
