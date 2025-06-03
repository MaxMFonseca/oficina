#include "Workshop.h"

QVariantList Workshop::employees()
{
    return list("SELECT * FROM employees ORDER BY name COLLATE NOCASE, id");
}

bool Workshop::saveEmployee(int id, const QString &name, const QString &phone)
{
    return change([&] {
        if (id)
            db.execute("UPDATE employees SET name=?,phone=? WHERE id=?", {name.trimmed(), phone.trimmed(), id});
        else
            db.execute("INSERT INTO employees(name,phone) VALUES (?,?)", {name.trimmed(), phone.trimmed()});
    });
}

bool Workshop::setEmployeeActive(int id, bool active)
{
    return change([&] {
        db.execute("UPDATE employees SET active=? WHERE id=?", {active, id});
    });
}

QVariantList Workshop::distributors()
{
    return list("SELECT * FROM distributors ORDER BY name COLLATE NOCASE, id");
}

bool Workshop::saveDistributor(int id, const QString &name, const QString &phone)
{
    return change([&] {
        if (id)
            db.execute("UPDATE distributors SET name=?,phone=? WHERE id=?", {name.trimmed(), phone.trimmed(), id});
        else
            db.execute("INSERT INTO distributors(name,phone) VALUES (?,?)", {name.trimmed(), phone.trimmed()});
    });
}
