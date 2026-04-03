#pragma once

#include <QtCore/QJsonObject>
#include <QtCore/QString>
#include <QtCore/QVariantList>
#include <QtCore/QVector>

namespace Ms {

/**
 * @brief 从 ms_parameter_catalog.json / lc_parameter_catalog.json 加载扁平行，用于详情表格。
 */
class TelemetryCatalog
{
public:
    struct Row {
        QString group;
        QString name;
        QString unit;
        QString paramId;
    };

    bool loadMs(const QString &filePath);
    bool loadLc(const QString &filePath);

    const QVector<Row> &msRows() const { return m_msRows; }
    const QVector<Row> &lcRows() const { return m_lcRows; }

    QVariantList msTableRows(const QJsonObject &values) const;
    QVariantList lcTableRows(const QJsonObject &values) const;

private:
    static QString valueToDisplayString(const QJsonValue &v);
    /// @param msDeviceFilter 为 true 时跳过「质谱文件与配置」分组（仅设备连接详情表使用）
    static bool parseGroupsFile(const QString &filePath, QVector<Row> *out, bool msDeviceFilter);
    static void appendGroupRows(const QJsonObject &groupObj, QVector<Row> *out);
    static bool skipMsFileConfigGroup(const QJsonObject &groupObj);

    QVector<Row> m_msRows;
    QVector<Row> m_lcRows;
};

} // namespace Ms
