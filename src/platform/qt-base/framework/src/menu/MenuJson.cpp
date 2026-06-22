#include "menu/MenuJson.h"

#include <QCoreApplication>
#include <QFile>
#include <QJsonDocument>
#include <QJsonParseError>

namespace MenuJson {

QString defaultFilePath()
{
    return QCoreApplication::applicationDirPath() + QStringLiteral("/config/menu.json");
}

bool loadRoot(QJsonObject* out, QString* errorOut)
{
    const QString path = defaultFilePath();
    QFile f(path);
    if (!f.open(QIODevice::ReadOnly)) {
        if (errorOut)
            *errorOut = QStringLiteral("cannot open %1").arg(path);
        return false;
    }
    QJsonParseError pe;
    const QJsonDocument doc = QJsonDocument::fromJson(f.readAll(), &pe);
    f.close();
    if (pe.error != QJsonParseError::NoError) {
        if (errorOut)
            *errorOut = pe.errorString();
        return false;
    }
    if (!doc.isObject()) {
        if (errorOut)
            *errorOut = QStringLiteral("root must be object");
        return false;
    }
    *out = doc.object();
    return true;
}

} // namespace MenuJson
