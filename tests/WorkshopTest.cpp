#include "Schema.h"
#include "Workshop.h"

#include <QTemporaryDir>
#include <QtTest>

class WorkshopTest : public QObject
{
    Q_OBJECT

private slots:
    void orderRequiresMatchingVehicleAndActiveEmployee()
    {
        Database db(":memory:");
        prepareWorkshop(db);
        Workshop shop(db);
        QVERIFY(shop.addClient("Ana", ""));
        QVERIFY(shop.addClient("Beto", ""));
        QVERIFY(shop.addVehicle(1, "ABC1234", "Uno"));
        QVERIFY(shop.saveEmployee(0, "Rui", ""));
        QVERIFY(!shop.openOrder(2, 1, 1, ""));
        QVERIFY(!shop.openOrder(1, 1, 0, ""));
        QVERIFY(shop.openOrder(1, 1, 1, "Inspeção"));
        QVERIFY(shop.setEmployeeActive(1, false));
        QVERIFY(!shop.openOrder(1, 1, 1, ""));
        QCOMPARE(shop.orders().front().toMap().value("employee_name").toString(), "Rui");
    }

    void stockCannotBecomeNegative()
    {
        Database db(":memory:");
        prepareWorkshop(db);
        Workshop shop(db);
        QVERIFY(shop.saveProduct(0, "A", "Arruela", 25, 0));
        QVERIFY(shop.adjustStock(1, 4, "Entrada"));
        QVERIFY(!shop.adjustStock(1, -5, "Ajuste"));
        QCOMPARE(shop.movements(1).size(), 1);
        QCOMPARE(shop.products().front().toMap().value("stock").toInt(), 4);
    }

    void productCodesAreUnique()
    {
        Database db(":memory:");
        prepareWorkshop(db);
        Workshop shop(db);
        QVERIFY(shop.saveProduct(0, "F01", "Filtro", 1799, 0));
        QVERIFY(!shop.saveProduct(0, "f01", "Filtro extra", 1700, 0));
        QCOMPARE(shop.products().front().toMap().value("cents").toInt(), 1799);
    }

    void employeeCanBeReactivated()
    {
        Database db(":memory:");
        prepareWorkshop(db);
        Workshop shop(db);
        QVERIFY(shop.saveEmployee(0, "Luís", ""));
        QVERIFY(shop.setEmployeeActive(1, false));
        QCOMPARE(shop.employees().front().toMap().value("active").toInt(), 0);
        QVERIFY(shop.setEmployeeActive(1, true));
        QCOMPARE(shop.employees().size(), 1);
    }

    void multipleVehicles()
    {
        Database db(":memory:");
        prepareWorkshop(db);
        Workshop shop(db);
        QVERIFY(shop.addClient("Ana", ""));
        QVERIFY(shop.addVehicle(1, "abc-1234", "Uno"));
        QVERIFY(shop.addVehicle(1, "bcd-2345", "Ka"));
        QVERIFY(!shop.addVehicle(1, "ABC1234", "Uno"));
        QVERIFY(!shop.addVehicle(42, "ZZZ0001", "Fox"));
        QCOMPARE(shop.vehicles(1).size(), 2);
    }

    void clientsPersist()
    {
        Database db(":memory:");
        prepareWorkshop(db);
        Workshop shop(db);
        QVERIFY(shop.addClient("  Ana  ", "123"));
        QCOMPARE(shop.clients().front().toMap().value("name").toString(), "Ana");
        QVERIFY(!shop.addClient(" ", ""));
    }

    void migrationIsAtomic()
    {
        QTemporaryDir dir;
        const QString path = dir.filePath("test.sqlite");
        const QStringList first{"CREATE TABLE sample (id INTEGER PRIMARY KEY)"};
        {
            Database db(path);
            migrate(db, {first});
            QVERIFY_THROWS_EXCEPTION(std::runtime_error,
                migrate(db, {first, {"INSERT INTO sample VALUES (1)", "INVALID SQL"}}));
        }
        Database reopened(path);
        migrate(reopened, {first});
        QVERIFY(reopened.rows("SELECT * FROM sample").isEmpty());
        QCOMPARE(reopened.rows("PRAGMA user_version").front().toMap().value("user_version").toInt(), 1);
    }
};

QTEST_GUILESS_MAIN(WorkshopTest)
#include "WorkshopTest.moc"
