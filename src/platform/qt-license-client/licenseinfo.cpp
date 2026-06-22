#include "licenseinfo.h"
#include <QJsonObject>
#include <QJsonDocument>

LicenseInfo::LicenseInfo()
    : m_productModule(0)
    , m_maxConcurrentUsers(10)
    , m_maxCount(10)
{
}

QJsonObject LicenseInfo::toJson() const
{
    QJsonObject obj;
    obj["customerName"] = m_customerName;
    obj["hardwareHash"] = m_hardwareHash;
    obj["productName"] = m_productName;
    obj["productVersion"] = m_productVersion;
    obj["productModule"] = m_productModule;
    obj["expireDate"] = m_expireDate.toMSecsSinceEpoch();
    obj["maxConcurrentUsers"] = m_maxConcurrentUsers;
    obj["maxCount"] = m_maxCount;
    return obj;
}

LicenseInfo LicenseInfo::fromJson(const QJsonObject &json)
{
    LicenseInfo info;
    info.m_customerName = json["customerName"].toString();
    info.m_hardwareHash = json["hardwareHash"].toString();
    info.m_productName = json["productName"].toString();
    info.m_productVersion = json["productVersion"].toString();
    info.m_productModule = json["productModule"].toInt();
    info.m_expireDate = QDateTime::fromMSecsSinceEpoch(json["expireDate"].toVariant().toLongLong());
    info.m_maxConcurrentUsers = json["maxConcurrentUsers"].toInt();
    info.m_maxCount = json["maxCount"].toVariant().toLongLong();
    return info;
}
