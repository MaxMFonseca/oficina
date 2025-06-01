#include "Database.h"

#include <QSqlError>
#include <QSqlRecord>
#include <QUuid>

static std::runtime_error failure(const QSqlError &error)
{
    return std::runtime_error(error.text().toStdString());
}

Database::Database(const QString &path)
    : db(QSqlDatabase::addDatabase("QSQLITE", QUuid::createUuid().toString()))
{
    db.setDatabaseName(path);
    if (!db.open())
        throw failure(db.lastError());
    execute("PRAGMA foreign_keys = ON");
}

Database::~Database()
{
    const QString name = db.connectionName();
    db = QSqlDatabase();
    QSqlDatabase::removeDatabase(name);
}

QSqlQuery Database::execute(const QString &sql, const QVariantList &values) const
{
    QSqlQuery query(db);
    if (!query.prepare(sql))
        throw failure(query.lastError());
    for (const auto &value : values)
        query.addBindValue(value);
    if (!query.exec())
        throw failure(query.lastError());
    return query;
}

QVariantList Database::rows(const QString &sql, const QVariantList &values) const
{
    auto query = execute(sql, values);
    const auto record = query.record();
    QVariantList result;
    while (query.next()) {
        QVariantMap row;
        for (int i = 0; i < record.count(); ++i)
            row.insert(record.fieldName(i), query.value(i));
        result.append(row);
    }
    return result;
}

void Database::transact(const std::function<void()> &operation)
{
    execute("BEGIN IMMEDIATE");
    try {
        operation();
        execute("COMMIT");
    } catch (...) {
        execute("ROLLBACK");
        throw;
    }
}
