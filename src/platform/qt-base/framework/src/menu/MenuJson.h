#ifndef MENU_JSON_H
#define MENU_JSON_H

#include "qtbase_export.h"

#include <QString>
#include <QJsonObject>

namespace MenuJson {

/// `<applicationDir>/config/menu.json`
QT_BASE_EXPORT QString defaultFilePath();

/// 读取并校验根为 JSON object。失败时 `errorOut` 含原因。
QT_BASE_EXPORT bool loadRoot(QJsonObject* out, QString* errorOut);

} // namespace MenuJson

#endif
