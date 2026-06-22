#include "licenseclient.h"
#include "hardwareutils.h"
#include "licenseutils.h"
#include <QFile>
#include <QTextStream>
#include <QDebug>

VerificationResult LicenseClient::verifyLicense(
    const QString &licenseStr,
    const QString &publicKeyPath,
    const QString &customerName,
    const QString &productName,
    const QString &productVersion,
    int productModule,
    const QDateTime &expireDate,
    int maxConcurrentUsers,
    qint64 maxCount)
{
    try {
        // 读取公钥文件
        QFile file(publicKeyPath);
        if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) {
            return VerificationResult(false, QString("无法读取公钥文件: %1").arg(publicKeyPath));
        }
        
        QTextStream in(&file);
        QString publicKeyContent = in.readAll();
        file.close();
        
        QString publicKeyBase64 = extractPublicKeyFromPEM(publicKeyContent);
        if (publicKeyBase64.isEmpty()) {
            return VerificationResult(false, "无法从PEM格式中提取公钥");
        }
        
        // 获取硬件指纹
        QString hardwareHash = HardwareUtils::generateHardwareHash();
        
        // 验证License
        return LicenseUtils::verifyLicense(
            publicKeyBase64,
            licenseStr,
            hardwareHash,
            customerName,
            productName,
            productVersion,
            productModule,
            expireDate,
            maxConcurrentUsers,
            maxCount
        );
        
    } catch (const std::exception &e) {
        return VerificationResult(false, QString("License验证失败: %1").arg(e.what()));
    } catch (...) {
        return VerificationResult(false, "License验证失败: 未知错误");
    }
}

VerificationResult LicenseClient::verifyLicenseWithKey(
    const QString &licenseStr,
    const QString &publicKeyBase64,
    const QString &customerName,
    const QString &productName,
    const QString &productVersion,
    int productModule,
    const QDateTime &expireDate,
    int maxConcurrentUsers,
    qint64 maxCount)
{
    try {
        // 获取硬件指纹
        QString hardwareHash = HardwareUtils::generateHardwareHash();
        
        // 验证License
        return LicenseUtils::verifyLicense(
            publicKeyBase64,
            licenseStr,
            hardwareHash,
            customerName,
            productName,
            productVersion,
            productModule,
            expireDate,
            maxConcurrentUsers,
            maxCount
        );
        
    } catch (const std::exception &e) {
        return VerificationResult(false, QString("License验证失败: %1").arg(e.what()));
    } catch (...) {
        return VerificationResult(false, "License验证失败: 未知错误");
    }
}

QString LicenseClient::getHardwareHash()
{
    return HardwareUtils::generateHardwareHash();
}

LicenseInfo LicenseClient::createSampleLicenseInfo(
    const QString &customerName,
    const QString &productName,
    const QString &productVersion,
    int productModule,
    int maxConcurrentUsers,
    qint64 maxCount)
{
    LicenseInfo licenseInfo;
    licenseInfo.setHardwareHash(getHardwareHash());
    licenseInfo.setProductName(productName);
    licenseInfo.setProductVersion(productVersion);
    licenseInfo.setProductModule(productModule);
    licenseInfo.setMaxConcurrentUsers(maxConcurrentUsers);
    licenseInfo.setMaxCount(maxCount);
    licenseInfo.setCustomerName(customerName);
    
    // 设置过期时间为一年后
    QDateTime expireDate = QDateTime::currentDateTime();
    expireDate = expireDate.addYears(1);
    licenseInfo.setExpireDate(expireDate);
    
    return licenseInfo;
}

QString LicenseClient::extractPublicKeyFromPEM(const QString &pemContent)
{
    QStringList lines = pemContent.split('\n', Qt::SkipEmptyParts);
    QString keyBuilder;
    
    bool inKey = false;
    for (const QString &line : lines) {
        if (line.contains("BEGIN PUBLIC KEY")) {
            inKey = true;
            continue;
        }
        if (line.contains("END PUBLIC KEY")) {
            break;
        }
        if (inKey) {
            keyBuilder += line.trimmed();
        }
    }
    
    return keyBuilder;
}
