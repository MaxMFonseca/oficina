#include "Schema.h"

#include <QDir>
#include <QQmlContext>
#include <QStandardPaths>
#include <memory>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQuickStyle>

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    app.setApplicationName("Oficina");
    QQuickStyle::setStyle("Fusion");
    std::unique_ptr<Database> db;
    QQmlApplicationEngine engine;
    try {
        const QDir directory(QStandardPaths::writableLocation(QStandardPaths::AppDataLocation));
        if (!directory.mkpath("."))
            throw std::runtime_error("Falha ao criar a pasta de dados.");
        db = std::make_unique<Database>(directory.filePath("oficina.sqlite"));
        prepareWorkshop(*db);
        engine.load(QUrl("qrc:/qml/Main.qml"));
    } catch (const std::exception &error) {
        engine.rootContext()->setContextProperty("startupError", QString::fromUtf8(error.what()));
        engine.load(QUrl("qrc:/qml/StartupError.qml"));
    }
    if (engine.rootObjects().isEmpty())
        return 1;
    return app.exec();
}
