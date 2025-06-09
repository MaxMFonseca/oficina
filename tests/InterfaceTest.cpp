#include "Schema.h"
#include "Workshop.h"

#include <QQmlContext>
#include <QQmlEngine>
#include <QtQuickTest>
#include <memory>

class InterfaceSetup : public QObject
{
    Q_OBJECT
public slots:
    void qmlEngineAvailable(QQmlEngine *engine)
    {
        db = std::make_unique<Database>(":memory:");
        prepareWorkshop(*db);
        workshop = std::make_unique<Workshop>(*db);
        engine->rootContext()->setContextProperty("workshop", workshop.get());
    }

private:
    std::unique_ptr<Database> db;
    std::unique_ptr<Workshop> workshop;
};

QUICK_TEST_MAIN_WITH_SETUP(interface, InterfaceSetup)
#include "InterfaceTest.moc"
