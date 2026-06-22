#ifndef LICENSEINFO_H
#define LICENSEINFO_H

#include "license-client_global.h"
#include <QString>
#include <QDateTime>
#include <QJsonObject>

class LICENSE_CLIENT_EXPORT LicenseInfo
{
public:
    LicenseInfo();
    
    // Getters
    QString customerName() const { return m_customerName; }
    QString hardwareHash() const { return m_hardwareHash; }
    QString productName() const { return m_productName; }
    QString productVersion() const { return m_productVersion; }
    int productModule() const { return m_productModule; }
    QDateTime expireDate() const { return m_expireDate; }
    int maxConcurrentUsers() const { return m_maxConcurrentUsers; }
    qint64 maxCount() const { return m_maxCount; }
    
    // Setters
    void setCustomerName(const QString &customerName) { m_customerName = customerName; }
    void setHardwareHash(const QString &hardwareHash) { m_hardwareHash = hardwareHash; }
    void setProductName(const QString &productName) { m_productName = productName; }
    void setProductVersion(const QString &productVersion) { m_productVersion = productVersion; }
    void setProductModule(int productModule) { m_productModule = productModule; }
    void setExpireDate(const QDateTime &expireDate) { m_expireDate = expireDate; }
    void setMaxConcurrentUsers(int maxConcurrentUsers) { m_maxConcurrentUsers = maxConcurrentUsers; }
    void setMaxCount(qint64 maxCount) { m_maxCount = maxCount; }
    
    // JSON serialization
    QJsonObject toJson() const;
    static LicenseInfo fromJson(const QJsonObject &json);

private:
    QString m_customerName;
    QString m_hardwareHash;
    QString m_productName;
    QString m_productVersion;
    int m_productModule;
    QDateTime m_expireDate;
    int m_maxConcurrentUsers;
    qint64 m_maxCount;
};

#endif // LICENSEINFO_H
