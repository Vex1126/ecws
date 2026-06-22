#ifndef LICENSECLIENT_H
#define LICENSECLIENT_H

#include "license-client_global.h"
#include "verificationresult.h"
#include "licenseinfo.h"
#include <QString>
#include <QDateTime>

class LICENSE_CLIENT_EXPORT LicenseClient
{
public:
    /**
     * 验证License
     * @param licenseStr License字符串
     * @param publicKeyPath 公钥文件路径
     * @param customerName 客户名称
     * @param productName 产品名称
     * @param productVersion 产品版本
     * @param productModule 产品模块
     * @param expireDate 过期时间
     * @param maxConcurrentUsers 最大并发用户数
     * @param maxCount 最大数量
     * @return 验证结果
     */
    static VerificationResult verifyLicense(
        const QString &licenseStr,
        const QString &publicKeyPath,
        const QString &customerName,
        const QString &productName,
        const QString &productVersion,
        int productModule,
        const QDateTime &expireDate,
        int maxConcurrentUsers,
        qint64 maxCount);
    
    /**
     * 验证License（使用公钥字符串）
     * @param licenseStr License字符串
     * @param publicKeyBase64 Base64编码的公钥字符串
     * @param customerName 客户名称
     * @param productName 产品名称
     * @param productVersion 产品版本
     * @param productModule 产品模块
     * @param expireDate 过期时间
     * @param maxConcurrentUsers 最大并发用户数
     * @param maxCount 最大数量
     * @return 验证结果
     */
    static VerificationResult verifyLicenseWithKey(
        const QString &licenseStr,
        const QString &publicKeyBase64,
        const QString &customerName,
        const QString &productName,
        const QString &productVersion,
        int productModule,
        const QDateTime &expireDate,
        int maxConcurrentUsers,
        qint64 maxCount);
    
    /**
     * 获取当前机器的硬件指纹
     * @return 硬件指纹字符串
     */
    static QString getHardwareHash();
    
    /**
     * 创建示例License信息
     * @param customerName 客户名称
     * @param productName 产品名称
     * @param productVersion 产品版本
     * @param productModule 产品模块
     * @param maxConcurrentUsers 最大并发用户数
     * @param maxCount 最大数量
     * @return LicenseInfo对象
     */
    static LicenseInfo createSampleLicenseInfo(
        const QString &customerName,
        const QString &productName,
        const QString &productVersion,
        int productModule,
        int maxConcurrentUsers,
        qint64 maxCount);

private:
    /**
     * 从PEM格式中提取公钥的Base64部分
     */
    static QString extractPublicKeyFromPEM(const QString &pemContent);
};

#endif // LICENSECLIENT_H
