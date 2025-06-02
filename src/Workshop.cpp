#include "Workshop.h"

QVariantList Workshop::list(const QString &sql, const QVariantList &values)
{
    try {
        return db.rows(sql, values);
    } catch (const std::exception &error) {
        emit failed(QString::fromUtf8(error.what()));
        return {};
    }
}

bool Workshop::change(const std::function<void()> &operation)
{
    try {
        db.transact(operation);
    } catch (const std::exception &error) {
        emit failed(QString::fromUtf8(error.what()));
        return false;
    }
    ++generation;
    emit changed();
    return true;
}
