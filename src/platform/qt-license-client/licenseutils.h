#ifndef LICENSEUTILS_H
#define LICENSEUTILS_H

#include "license-client_global.h"
#include "verificationresult.h"
#include "licenseinfo.h"
#include <QString>
#include <QDateTime>

class LICENSE_CLIENT_EXPORT LicenseUtils
{
public:
    /**
     * 验证License
     * @param publicKeyBase64 Base64编码的公钥字符串
     * @param licenseStr 包含License信息和签名的字符串
     * @param expectedHardwareHash 期望的硬件哈希值
     * @param expectedCustomerName 期望的客户名称
     * @param expectedProductName 期望的产品名称
     * @param expectedProductVersion 期望的产品版本
     * @param expectedProductModule 期望的产品模块
     * @param expectedExpireDate 期望的过期时间
     * @param expectedMaxConcurrentUsers 期望的最大并发用户数
     * @param expectedMaxCount 期望的最大数量
     * @return 验证结果
     */
    static VerificationResult verifyLicense(
        const QString &publicKeyBase64,
        const QString &licenseStr,
        const QString &expectedHardwareHash,
        const QString &expectedCustomerName,
        const QString &expectedProductName,
        const QString &expectedProductVersion,
        int expectedProductModule,
        const QDateTime &expectedExpireDate,
        int expectedMaxConcurrentUsers,
        qint64 expectedMaxCount);

private:
    /**
     * 验证RSA签名
     */
    static bool verifyRSASignature(const QByteArray &publicKeyDer,
                                   const QByteArray &data,
                                   const QByteArray &signature);
};

#endif // LICENSEUTILS_H
