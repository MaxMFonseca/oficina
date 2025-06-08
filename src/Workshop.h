#pragma once

#include "Database.h"
#include <QObject>
#include <QUrl>

class Workshop : public QObject
{
    Q_OBJECT
    Q_PROPERTY(int revision READ revision NOTIFY changed)

public:
    explicit Workshop(Database &database) : db(database) {}
    int revision() const { return generation; }
    Q_INVOKABLE QVariantList clients();
    Q_INVOKABLE bool addClient(const QString &name, const QString &phone);

    Q_INVOKABLE bool editClient(int id, const QString &name, const QString &phone);

    Q_INVOKABLE QVariantList vehicles(int clientId);
    Q_INVOKABLE bool addVehicle(int clientId, const QString &plate, const QString &model);

    Q_INVOKABLE bool editVehicle(int id, const QString &plate, const QString &model);

    Q_INVOKABLE QVariantList employees();
    Q_INVOKABLE bool saveEmployee(int id, const QString &name, const QString &phone);

    Q_INVOKABLE bool setEmployeeActive(int id, bool active);

    Q_INVOKABLE QVariantList distributors();
    Q_INVOKABLE bool saveDistributor(int id, const QString &name, const QString &phone);

    Q_INVOKABLE QVariantList products();
    Q_INVOKABLE bool saveProduct(int id, const QString &code, const QString &name, int cents, int distributorId);

    Q_INVOKABLE QVariantList movements(int productId);
    Q_INVOKABLE bool adjustStock(int productId, int quantity, const QString &reason);

    Q_INVOKABLE QVariantList orders();
    Q_INVOKABLE bool openOrder(int clientId, int vehicleId, int employeeId, const QString &notes);

    Q_INVOKABLE QVariantList orderItems(int orderId);
    Q_INVOKABLE bool updateNotes(int orderId, const QString &notes);
    Q_INVOKABLE bool addService(int orderId, const QString &description, int quantity, int cents);
    Q_INVOKABLE bool removeItem(int orderId, int itemId);

    Q_INVOKABLE bool addOrderProduct(int orderId, int productId, int quantity);

    Q_INVOKABLE bool closeOrder(int orderId, const QString &notes = {});

    Q_INVOKABLE bool sell(int clientId, const QVariantList &cart);

    Q_INVOKABLE QVariantList sales();
    Q_INVOKABLE QVariantList saleItems(int saleId);

    Q_INVOKABLE bool exportOrder(int orderId, const QUrl &destination);

signals:
    void changed();
    void failed(const QString &message);

private:
    void requireOpen(int orderId);
    void moveStock(int productId, int quantity, const QString &reason);
    Database &db;
    int generation = 0;
    QVariantList list(const QString &sql, const QVariantList &values = {});
    bool change(const std::function<void()> &operation);
};
