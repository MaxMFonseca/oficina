#include "Workshop.h"

QVariantList Workshop::orders()
{
    return list("SELECT *,printf('OS %05d · %s',id,client_name) AS name FROM orders ORDER BY id DESC");
}

bool Workshop::openOrder(int clientId, int vehicleId, int employeeId, const QString &notes)
{
    return change([&] {
        auto query = db.execute(
            "INSERT INTO orders(vehicle_id,employee_id,client_name,client_phone,plate,model,employee_name,notes) "
            "SELECT v.id,e.id,c.name,c.phone,v.plate,v.model,e.name,? "
            "FROM vehicles v JOIN clients c ON c.id=v.client_id JOIN employees e ON e.id=? AND e.active=1 "
            "WHERE v.id=? AND c.id=?", {notes.trimmed(), employeeId, vehicleId, clientId});
        if (!query.numRowsAffected())
            throw std::runtime_error("Selecione um veículo do cliente e um funcionário ativo.");
    });
}
