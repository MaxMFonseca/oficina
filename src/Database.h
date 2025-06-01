#pragma once

#include <QSqlDatabase>
#include <QSqlQuery>
#include <QVariant>
#include <functional>
#include <stdexcept>

class Database
{
public:
    explicit Database(const QString &path);
    ~Database();
    Q_DISABLE_COPY_MOVE(Database)

    QSqlQuery execute(const QString &sql, const QVariantList &values = {}) const;
    QVariantList rows(const QString &sql, const QVariantList &values = {}) const;
    void transact(const std::function<void()> &operation);

private:
    QSqlDatabase db;
};
