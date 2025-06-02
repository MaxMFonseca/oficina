#include "Workshop.h"

static QString normalizePlate(QString plate)
{
    return plate.trimmed().toUpper().remove(' ').remove('-');
}

QVariantList Workshop::vehicles(int clientId)
{
    return list("SELECT id,client_id,plate,model,plate || ' · ' || model AS name "
                "FROM vehicles WHERE client_id=? ORDER BY plate", {clientId});
}

bool Workshop::addVehicle(int clientId, const QString &plate, const QString &model)
{
    return change([&] {
        db.execute("INSERT INTO vehicles(client_id,plate,model) VALUES (?,?,?)",
                   {clientId, normalizePlate(plate), model.trimmed()});
    });
}
