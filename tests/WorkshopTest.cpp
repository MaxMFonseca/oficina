#include "Schema.h"
#include "Workshop.h"

#include <QProcess>
#include <QRegularExpression>
#include <QStandardPaths>
#include <QTemporaryDir>
#include <QtTest>

class WorkshopTest : public QObject
{
    Q_OBJECT

private slots:
    void migratesOrderStatuses()
    {
        Database db(":memory:");
        db.execute("CREATE TABLE clients(id INTEGER PRIMARY KEY)");
        db.execute("CREATE TABLE vehicles(id INTEGER PRIMARY KEY,client_id INTEGER NOT NULL REFERENCES clients(id))");
        db.execute("CREATE TABLE orders(id INTEGER PRIMARY KEY,vehicle_id INTEGER NOT NULL REFERENCES vehicles(id),closed TEXT)");
        db.execute("CREATE TABLE order_items(order_id INTEGER REFERENCES orders(id),product_id INTEGER,quantity INTEGER)");
        db.execute("INSERT INTO clients VALUES (8)");
        db.execute("INSERT INTO vehicles VALUES (3,8)");
        db.execute("INSERT INTO orders VALUES (1,3,NULL),(2,3,'2026-01-15 12:00:00')");
        db.execute("INSERT INTO order_items VALUES (1,NULL,2),(2,1,3)");
        db.execute("PRAGMA user_version = 17");
        prepareWorkshop(db);
        const auto orders = db.rows("SELECT * FROM orders ORDER BY id");
        QCOMPARE(orders.first().toMap().value("stage").toString(), "Em aberto");
        QCOMPARE(orders.last().toMap().value("stage").toString(), "Finalizada");
        for (const auto &order : orders) {
            QCOMPARE(order.toMap().value("payment_status").toString(), "Não informado");
            QCOMPARE(order.toMap().value("vehicle_id").toInt(), 3);
            QCOMPARE(order.toMap().value("client_id").toInt(), 8);
        }
        QVERIFY(db.rows("PRAGMA foreign_key_check").isEmpty());
        QCOMPARE(orders.last().toMap().value("closed").toString(), "2026-01-15 12:00:00");
        QCOMPARE(db.rows("SELECT * FROM order_items WHERE is_external=0").size(), 2);
    }

    void externalChargesBelongToTheirOrder()
    {
        Database db(":memory:");
        prepareWorkshop(db);
        Workshop shop(db);
        QVERIFY(shop.addClient("Ana", ""));
        QVERIFY(shop.addVehicle(1, "ABC1234", "Ka"));
        QVERIFY(shop.saveEmployee(0, "Rui", ""));
        QVERIFY(shop.saveProduct(0, "P1", "Filtro", 500));
        QVERIFY(shop.openOrder(1, 1, 1, ""));
        QVERIFY(!shop.addExternalCharge(1, "  ", 900));
        QVERIFY(!shop.addExternalCharge(1, "Guincho", -1));
        QVERIFY(!shop.addExternalCharge(2, "Guincho", 900));
        QVERIFY(shop.addExternalCharge(1, " Guincho\nTerceirizado ", 905));
        const auto item = shop.orderItems(1).first().toMap();
        QCOMPARE(item.value("description").toString(), "Guincho\nTerceirizado");
        QCOMPARE(item.value("subtotal").toInt(), 905);
        QVERIFY(item.value("is_external").toBool());
        QVERIFY(shop.addExternalCharge(1, "Pedágio", 110));
        QVERIFY(shop.removeItem(1, shop.orderItems(1).last().toMap().value("id").toInt()));
        QVERIFY(shop.closeOrder(1));
        QVERIFY(!shop.addExternalCharge(1, "Frete", 100));
        QVERIFY(!shop.removeItem(1, item.value("id").toInt()));
        QVERIFY(shop.movements(1).isEmpty());

        QVERIFY(shop.openOrder(1, 1, 1, ""));
        QVERIFY(shop.addService(2, "Instalação", 2, 300));
        QVERIFY(shop.addOrderProduct(2, 1, 3));
        QVERIFY(shop.addExternalCharge(2, "Guincho", 405));
        for (const auto &orders : {shop.orders(), shop.employeeOrders(1)}) {
            const auto mixed = orders.first().toMap();
            QCOMPARE(mixed.value("service_total").toInt(), 600);
            QCOMPARE(mixed.value("product_total").toInt(), 1500);
            QCOMPARE(mixed.value("external_total").toInt(), 405);
            QCOMPARE(mixed.value("total").toInt(), 2505);
            const auto externalOnly = orders.last().toMap();
            QCOMPARE(externalOnly.value("service_total").toInt(), 0);
            QCOMPARE(externalOnly.value("product_total").toInt(), 0);
            QCOMPARE(externalOnly.value("total").toInt(), 905);
        }
    }

    void historyFollowsClientId()
    {
        Database db(":memory:");
        prepareWorkshop(db);
        Workshop shop(db);
        QVERIFY(shop.addClient("Ana", "123"));
        QVERIFY(shop.addClient("Ana", "456"));
        QVERIFY(shop.addVehicle(1, "AAA1234", "Uno"));
        QVERIFY(shop.addVehicle(1, "BBB1234", "Ka"));
        QVERIFY(shop.saveEmployee(0, "Rui", ""));
        QVERIFY(shop.openOrder(1, 1, 1, "Revisão"));
        QVERIFY(shop.addService(1, "Diagnóstico", 1, 1250));
        QVERIFY(shop.closeOrder(1));
        QVERIFY(shop.openOrder(2, 0, 1, "Pedido separado"));
        QVERIFY(shop.openOrder(1, 2, 1, "Pneus"));
        QVERIFY(shop.openOrder(1, 0, 1, "Guincho"));
        QVERIFY(shop.editClient(1, "Ana Silva", "123"));
        const auto history = shop.clientOrders(1);
        QCOMPARE(history.size(), 3);
        QCOMPARE(history.at(0).toMap().value("id").toInt(), 4);
        QVERIFY(history.at(0).toMap().value("plate").toString().isEmpty());
        QCOMPARE(history.at(1).toMap().value("plate").toString(), "BBB1234");
        const auto closed = history.at(2).toMap();
        QCOMPARE(closed.value("id").toInt(), 1);
        QCOMPARE(closed.value("total").toInt(), 1250);
        QCOMPARE(closed.value("employee_name").toString(), "Rui");
        QCOMPARE(closed.value("stage").toString(), "Finalizada");
        const auto other = shop.clientOrders(2);
        QCOMPARE(other.size(), 1);
        QCOMPARE(other.first().toMap().value("id").toInt(), 2);
        QVERIFY(shop.clientOrders(0).isEmpty());
    }

    void historyFollowsEmployeeId()
    {
        Database db(":memory:");
        prepareWorkshop(db);
        Workshop shop(db);
        QVERIFY(shop.addClient("Ana", ""));
        QVERIFY(shop.addVehicle(1, "AAA1234", "Uno"));
        QVERIFY(shop.saveEmployee(0, "Rui", ""));
        QVERIFY(shop.saveEmployee(0, "Rui", ""));
        QVERIFY(shop.openOrder(1, 1, 1, "Revisão"));
        QVERIFY(shop.addService(1, "Inspeção", 2, 1250));
        QVERIFY(shop.closeOrder(1));
        QVERIFY(shop.openOrder(1, 1, 2, "Suspensão"));
        QVERIFY(shop.openOrder(1, 1, 1, "Freios"));
        QVERIFY(shop.saveEmployee(1, "Rui Silva", ""));
        QVERIFY(shop.setEmployeeActive(1, false));
        const auto history = shop.employeeOrders(1);
        QCOMPARE(history.size(), 2);
        const auto open = history.first().toMap();
        QCOMPARE(open.value("id").toInt(), 3);
        QVERIFY(open.value("closed").isNull());
        QCOMPARE(open.value("total").toInt(), 0);
        const auto closed = history.last().toMap();
        QCOMPARE(closed.value("id").toInt(), 1);
        QVERIFY(!closed.value("closed").isNull());
        QCOMPARE(closed.value("total").toInt(), 2500);
        QCOMPARE(shop.employeeOrders(2).size(), 1);
        QVERIFY(shop.employeeOrders(0).isEmpty());
    }

    void workshopReopensWithOrderAndStockHistory()
    {
        QTemporaryDir directory;
        const QString path = directory.filePath("oficina.sqlite");
        {
            Database db(path);
            prepareWorkshop(db);
            Workshop shop(db);
            QVERIFY(shop.addClient("Ana", "123"));
            QVERIFY(shop.addVehicle(1, "AAA1234", "Uno"));
            QVERIFY(shop.addVehicle(1, "BBB1234", "Ka"));
            QVERIFY(shop.saveEmployee(0, "Rui", ""));
            QVERIFY(shop.saveProduct(0, "F01", "Filtro", 1150));
            QVERIFY(shop.adjustStock(1, 5, "Entrada", 100, true));
            QVERIFY(shop.openOrder(1, 2, 1, "Revisão"));
            QVERIFY(shop.addOrderProduct(1, 1, 2));
            QVERIFY(shop.setOrderStage(1, "Em diagnóstico"));
            QVERIFY(shop.setOrderStage(1, "Em execução"));
            QVERIFY(!shop.setOrderStage(1, "Entregue"));
            QVERIFY(!shop.setOrderStage(1, "inexistente"));
            QVERIFY(!shop.setOrderStage(2, "Em execução"));
            QVERIFY(shop.setOrderPaymentStatus(1, "Pagando parcelado"));
            QVERIFY(!shop.setOrderPaymentStatus(1, "inexistente"));
            QVERIFY(!shop.setOrderPaymentStatus(2, "Pago"));
            QVERIFY(shop.closeOrder(1));
            QCOMPARE(shop.orders().first().toMap().value("stage").toString(), "Finalizada");
            QVERIFY(!shop.setOrderStage(1, "Em diagnóstico"));
            QVERIFY(shop.setOrderStage(1, "Entregue"));
            QVERIFY(shop.editClient(1, "Ana Silva", "456"));
            QVERIFY(shop.saveProduct(1, "F01", "Filtro", 1200));
        }
        Database db(path);
        prepareWorkshop(db);
        Workshop reopened(db);
        QCOMPARE(reopened.vehicles(1).size(), 2);
        const auto order = reopened.orders().first().toMap();
        QCOMPARE(order.value("client_name").toString(), "Ana");
        QCOMPARE(order.value("plate").toString(), "BBB1234");
        QCOMPARE(order.value("stage").toString(), "Entregue");
        QCOMPARE(order.value("payment_status").toString(), "Pagando parcelado");
        QVERIFY(reopened.setOrderPaymentStatus(1, "Pago"));
        const auto paid = reopened.orders().first().toMap();
        QCOMPARE(paid.value("stage").toString(), "Entregue");
        QCOMPARE(paid.value("payment_status").toString(), "Pago");
        QCOMPARE(paid.value("closed"), order.value("closed"));
        QVERIFY(!order.value("closed").isNull());
        QCOMPARE(reopened.orderItems(1).first().toMap().value("subtotal").toInt(), 2300);
        const auto moves = reopened.movements(1);
        QCOMPARE(moves.size(), 2);
        QCOMPARE(moves.first().toMap().value("total_cents").toLongLong(), 2300LL);
        QCOMPARE(reopened.products().first().toMap().value("stock").toInt(), 3);
    }

    void longOrderPdfIsPaginated()
    {
        const QString extractor = QStandardPaths::findExecutable("pdftotext");
        if (extractor.isEmpty())
            QSKIP("pdftotext indisponível");
        Database db(":memory:");
        prepareWorkshop(db);
        Workshop shop(db);
        QVERIFY(shop.addClient("João & Filhos", "123"));
        QVERIFY(shop.addVehicle(1, "ABC1234", "Ka"));
        QVERIFY(shop.saveEmployee(0, "Luís", ""));
        QVERIFY(shop.openOrder(1, 1, 1, "Inspeção <inicial>"));
        for (int i = 1; i <= 120; ++i)
            QVERIFY(shop.addService(1, QString("Revisão %1").arg(i), 2, 100));
        QVERIFY(shop.saveProduct(0, "F01", "Filtro\nTipo A", 799));
        QVERIFY(shop.addOrderProduct(1, 1, 3));
        QVERIFY(shop.addExternalCharge(1, "Guincho & pedágio", 811));
        QVERIFY(shop.adjustStock(1, 3, "Entrada", 123, true));
        QVERIFY(shop.closeOrder(1));
        QVERIFY(shop.setOrderStage(1, "Entregue"));
        QVERIFY(shop.setOrderPaymentStatus(1, "Pagando parcelado"));
        QTemporaryDir output;
        const QString path = output.filePath("ordem.pdf");
        QVERIFY(shop.exportOrder(1, QUrl::fromLocalFile(path)));
        QProcess reader;
        reader.start(extractor, {"-layout", path, "-"});
        QVERIFY(reader.waitForFinished());
        QCOMPARE(reader.exitCode(), 0);
        const QString content = QString::fromUtf8(reader.readAllStandardOutput()).replace(QChar(0xa0), ' ');
        QVERIFY(content.count('\f') > 1);
        QVERIFY(content.contains("Etapa: Entregue"));
        QVERIFY(content.contains("Pagamento: Pagando parcelado"));
        QVERIFY(content.contains("Finalizada em " + shop.orders().first().toMap().value("closed").toString()));
        QVERIFY(content.contains("João & Filhos"));
        QVERIFY(content.contains("Veículo · ABC1234 · Ka"));
        QVERIFY(content.contains("Inspeção <inicial>"));
        QVERIFY(content.contains("Revisão 120"));
        QVERIFY(content.contains(QRegularExpression("F01 · Filtro[^\n]*\n[^\n]*Tipo A")));
        QVERIFY(content.contains(QRegularExpression("Externo\\s+Guincho & pedágio[^\n]*8,11")));
        QVERIFY(content.contains("Serviços: R$ 240,00"));
        QVERIFY(content.contains("Produtos: R$ 23,97"));
        QVERIFY(content.contains("Valores externos: R$ 8,11"));
        QVERIFY(content.contains("Total: R$ 272,08"));
        QVERIFY(content.count("Subtotal") > 1);
    }

    void exportOrderPdf()
    {
        Database db(":memory:");
        prepareWorkshop(db);
        Workshop shop(db);
        QVERIFY(shop.addClient("João & Filhos", "123"));
        QVERIFY(shop.saveEmployee(0, "Rui", ""));
        QVERIFY(shop.openOrder(1, 0, 1, "Revisão"));
        QTemporaryDir output;
        const QString path = output.filePath("ordem.pdf");
        QVERIFY(shop.exportOrder(1, QUrl::fromLocalFile(path)));
        QFile pdf(path);
        QVERIFY(pdf.open(QIODevice::ReadOnly));
        QCOMPARE(pdf.read(5), QByteArray("%PDF-"));
        QVERIFY(!shop.exportOrder(1, QUrl::fromLocalFile(output.filePath("inexistente/os.pdf"))));
        const QString extractor = QStandardPaths::findExecutable("pdftotext");
        if (!extractor.isEmpty()) {
            QProcess reader;
            reader.start(extractor, {"-layout", path, "-"});
            QVERIFY(reader.waitForFinished());
            QCOMPARE(reader.exitCode(), 0);
            const QString content = QString::fromUtf8(reader.readAllStandardOutput());
            QVERIFY(content.contains("João & Filhos"));
            QVERIFY(content.contains("Rui"));
            QVERIFY(!content.contains("Veículo"));
        }
    }

    void closingOrderIsAtomic()
    {
        Database db(":memory:");
        prepareWorkshop(db);
        Workshop shop(db);
        QVERIFY(shop.addClient("Ana", ""));
        QVERIFY(shop.addVehicle(1, "ABC1234", "Uno"));
        QVERIFY(shop.saveEmployee(0, "Rui", ""));
        QVERIFY(shop.openOrder(1, 1, 1, ""));
        QVERIFY(!shop.closeOrder(1));
        QVERIFY(shop.saveProduct(0, "A", "Filtro", 2500));
        QVERIFY(shop.adjustStock(1, 2, "Entrada", 100, true));
        QVERIFY(shop.addOrderProduct(1, 1, 2));
        QVERIFY(shop.addOrderProduct(1, 1, 1));
        QVERIFY(shop.setOrderStage(1, "Em execução"));
        QVERIFY(!shop.closeOrder(1));
        QCOMPARE(shop.orders().first().toMap().value("stage").toString(), "Em execução");
        QCOMPARE(shop.movements(1).size(), 1);
        QVERIFY(shop.adjustStock(1, 1, "Reposição", 100, true));
        QVERIFY(shop.closeOrder(1));
        QVERIFY(!shop.closeOrder(1));
        QVERIFY(!shop.removeItem(1, 1));
        QVERIFY(!shop.addService(1, "Extra", 1, 100));
        QCOMPARE(shop.products().front().toMap().value("stock").toInt(), 0);
    }

    void orderKeepsQuotedPrices()
    {
        Database db(":memory:");
        prepareWorkshop(db);
        Workshop shop(db);
        QVERIFY(shop.addClient("Ana", ""));
        QVERIFY(shop.addVehicle(1, "ABC1234", "Uno"));
        QVERIFY(shop.saveEmployee(0, "Rui", ""));
        QVERIFY(shop.openOrder(1, 1, 1, ""));
        QVERIFY(shop.saveProduct(0, "A", "Filtro", 2500));
        QVERIFY(shop.addOrderProduct(1, 1, 2));
        QVERIFY(shop.addService(1, "Instalação", 1, 500));
        QVERIFY(shop.saveProduct(1, "A", "Filtro novo", 4200));
        const auto items = shop.orderItems(1);
        QCOMPARE(items.first().toMap().value("subtotal").toInt(), 5000);
        QCOMPARE(items.last().toMap().value("subtotal").toInt(), 500);
    }

    void openOrderWithoutVehicle()
    {
        Database db(":memory:");
        prepareWorkshop(db);
        Workshop shop(db);
        QVERIFY(shop.addClient("Beto", "456"));
        QVERIFY(shop.saveEmployee(0, "Rui", ""));
        QVERIFY(!shop.openOrder(0, 0, 1, ""));
        QVERIFY(!shop.openOrder(1, 0, 0, ""));
        QVERIFY(!shop.openOrder(1, 99, 1, ""));
        QVERIFY(shop.openOrder(1, 0, 1, "Peças"));
        const auto order = shop.orders().first().toMap();
        QCOMPARE(order.value("client_id").toInt(), 1);
        QCOMPARE(order.value("client_name").toString(), "Beto");
        QCOMPARE(order.value("client_phone").toString(), "456");
        QVERIFY(order.value("vehicle_id").isNull());
        QVERIFY(order.value("plate").toString().isEmpty());
        QVERIFY(order.value("model").toString().isEmpty());
        QCOMPARE(order.value("summary").toString(), "Não iniciada · Pendente");
        QVERIFY(shop.setEmployeeActive(1, false));
        QVERIFY(!shop.openOrder(1, 0, 1, ""));
        QCOMPARE(shop.orders().size(), 1);
    }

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
        const auto order = shop.orders().first().toMap();
        QCOMPARE(order.value("stage").toString(), "Não iniciada");
        QCOMPARE(order.value("payment_status").toString(), "Pendente");
        QVERIFY(shop.setEmployeeActive(1, false));
        QVERIFY(!shop.openOrder(1, 1, 1, ""));
        QCOMPARE(shop.orders().front().toMap().value("employee_name").toString(), "Rui");
    }

    void recordStockAmounts()
    {
        Database db(":memory:");
        prepareWorkshop(db);
        Workshop shop(db);
        QVERIFY(shop.saveProduct(0, "A", "Arruela", 500));
        db.execute("INSERT INTO stock_moves(product_id,quantity,reason) VALUES (1,1,'Antigo')");
        QVERIFY(shop.adjustStock(1, 3, "", 1000, false));
        QVERIFY(shop.adjustStock(1, 2, "Reposição", 125, true));
        QVERIFY(shop.adjustStock(1, -2, "Uso", 350, true));
        QVERIFY(shop.adjustStock(1, -3, "", 1100, false));
        QVERIFY(!shop.adjustStock(1, 0, "", 100, false));
        QVERIFY(!shop.adjustStock(1, 1, "", -1, true));
        QVERIFY(!shop.adjustStock(1, -2, "", 100, false));
        const auto history = shop.movements(1);
        QCOMPARE(history.size(), 5);
        QCOMPARE(history.at(0).toMap().value("total_cents").toLongLong(), 1100LL);
        QCOMPARE(history.at(1).toMap().value("total_cents").toLongLong(), 700LL);
        QCOMPARE(history.at(2).toMap().value("total_cents").toLongLong(), 250LL);
        QCOMPARE(history.at(3).toMap().value("total_cents").toLongLong(), 1000LL);
        QVERIFY(history.last().toMap().value("total_cents").isNull());
        QCOMPARE(shop.products().first().toMap().value("stock").toInt(), 1);
        QVERIFY(shop.adjustStock(1, 999999, "", 99999999, true));
        QCOMPARE(shop.movements(1).first().toMap().value("total_cents").toLongLong(), 999999LL * 99999999);
        QVERIFY(shop.adjustStock(1, -999999, "", 999999LL * 99999999, false));
        QVERIFY(shop.adjustStock(1, 1, "", 0, true));
        QCOMPARE(shop.movements(1).first().toMap().value("total_cents").toLongLong(), 0LL);
    }

    void stockCannotBecomeNegative()
    {
        Database db(":memory:");
        prepareWorkshop(db);
        Workshop shop(db);
        QVERIFY(shop.saveProduct(0, "A", "Arruela", 25));
        QVERIFY(shop.adjustStock(1, 4, "Entrada", 100, true));
        QVERIFY(!shop.adjustStock(1, -5, "Ajuste", 100, true));
        QCOMPARE(shop.movements(1).size(), 1);
        QCOMPARE(shop.products().front().toMap().value("stock").toInt(), 4);
    }

    void productCodesAreUnique()
    {
        Database db(":memory:");
        prepareWorkshop(db);
        Workshop shop(db);
        QVERIFY(shop.saveProduct(0, "F01", "Filtro", 1799));
        QVERIFY(!shop.saveProduct(0, "f01", "Filtro extra", 1700));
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

QTEST_MAIN(WorkshopTest)
#include "WorkshopTest.moc"
