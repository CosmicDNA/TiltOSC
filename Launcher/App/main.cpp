// Copyright (C) 2024 The Qt Company Ltd.
// SPDX-License-Identifier: LicenseRef-Qt-Commercial OR GPL-3.0-only

#include <QApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQml.h>
#include "Dependencies/Components/imports/application/quickstudioapplication.h"
#include <QQmlEngine>
#include <QQmlError>
#include "BackendManager.h"
#include "autogen/environment.h"
#include <QIcon>
#include <QDebug>
#include <QFileInfo>
#include <QFile>
#include <QTextStream>

int main(int argc, char *argv[])
{
    set_qt_environment();
    QApplication app(argc, argv);
    const QString logPath = QCoreApplication::applicationDirPath()
        + "/launcher.log";
    auto writeLog = [logPath](const QString &message) {
        QFile logFile(logPath);
        if (logFile.open(QIODevice::WriteOnly | QIODevice::Append | QIODevice::Text)) {
            QTextStream stream(&logFile);
            stream << message << "\n";
        }
    };

    const int studioApplicationTypeId =
        qmlRegisterType<QuickStudioApplication>("QtQuick.Studio.Application",
                                                 1, 2, "StudioApplication");
    if (studioApplicationTypeId < 0) {
        writeLog("Failed to register QtQuick.Studio.Application");
        return -1;
    }
    app.setWindowIcon(QIcon(":/icon.ico"));
    BackendManager backendManager; // Create instance
    backendManager.loadSettings();
    backendManager.startBackend();

    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty("backendManager", &backendManager); // Register class within QML engine
                                                                                    // so it can be pointed to via a function

    QObject::connect(&engine, &QQmlEngine::warnings,
                     [writeLog](const QList<QQmlError> &warnings) {
        for (const QQmlError &warning : warnings) {
            const QString message = warning.toString();
            qCritical() << message;
            writeLog(message);
        }
    });

    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed,
                     [writeLog](const QUrl &url) {
        const QString message = "QML object creation failed: " + url.toString();
        qCritical() << message;
        writeLog(message);
    });

    engine.addImportPath(QCoreApplication::applicationDirPath() + "/qml");
    engine.addImportPath(":/");

    engine.loadFromModule("LauncherContent", "App");

    const QUrl resourceUrl(mainQmlFile);
    if (engine.rootObjects().isEmpty()) {
        engine.load(resourceUrl);
    }
    if (engine.rootObjects().isEmpty()) {
        const QString sourcePath = QCoreApplication::applicationDirPath()
            + "/qml/LauncherContent/App.qml";
        if (QFileInfo::exists(sourcePath)) {
            writeLog("Static launcher resource failed; loading source QML: "
                     + sourcePath);
            engine.load(QUrl::fromLocalFile(sourcePath));
        }
    }
    if (engine.rootObjects().isEmpty()) {
        writeLog("Failed to load launcher QML from resource or source.");
        return -1;
    }
    return app.exec();
}
