#include "Schema.h"
#include "Workshop.h"

#include <QTemporaryDir>
#include <QtTest>

class WorkshopTest : public QObject
{
    Q_OBJECT

private slots:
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
