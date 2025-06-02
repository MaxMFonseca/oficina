#include "Workshop.h"

static QString availablePlate(Database &db, const QString &plate, int vehicleId)
{
    const QString normalized = plate.trimmed().toUpper().remove(' ').remove('-');
    if (normalized.isEmpty())
        throw std::runtime_error("Informe a placa do veículo.");
    if (!db.rows("SELECT id FROM vehicles WHERE plate=? AND id<>?", {normalized, vehicleId}).isEmpty())
        throw std::runtime_error("Esta placa já está cadastrada.");
    return normalized;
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
                   {clientId, availablePlate(db, plate, 0), model.trimmed()});
    });
}

bool Workshop::editVehicle(int id, const QString &plate, const QString &model)
{
    return change([&] {
        db.execute("UPDATE vehicles SET plate=?,model=? WHERE id=?", {availablePlate(db, plate, id), model.trimmed(), id});
    });
}
