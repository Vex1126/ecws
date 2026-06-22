#include "licenseclient.h"
#include <QCoreApplication>
#include <QDebug>
#include <QDateTime>

int main(int argc, char *argv[])
{
    QCoreApplication app(argc, argv);
    
    // 示例1: 获取硬件指纹
    qDebug() << "=== 获取硬件指纹 ===";
    QString hardwareHash = LicenseClient::getHardwareHash();
    qDebug() << "硬件指纹:" << hardwareHash;
    
    // 示例2: 创建示例License信息
    qDebug() << "\n=== 创建示例License信息 ===";
    LicenseInfo sampleInfo = LicenseClient::createSampleLicenseInfo(
        "测试客户1", "MyProduct", "1.0.0", 1, 100, 10L
    );
    qDebug() << "客户名称:" << sampleInfo.customerName();
    qDebug() << "产品名称:" << sampleInfo.productName();
    qDebug() << "产品版本:" << sampleInfo.productVersion();
    qDebug() << "产品模块:" << sampleInfo.productModule();
    qDebug() << "硬件指纹:" << sampleInfo.hardwareHash();
    qDebug() << "最大并发数:" << sampleInfo.maxConcurrentUsers();
    qDebug() << "最大数量:" << sampleInfo.maxCount();
    qDebug() << "过期时间:" << sampleInfo.expireDate().toString(Qt::ISODate);
    
    // 示例3: 验证License（需要实际的License字符串和公钥）
    qDebug() << "\n=== License验证示例 ===";
    qDebug() << "请使用以下方法验证License:";
    qDebug() << "QDateTime expireDate = QDateTime::currentDateTime().addYears(1);";
    qDebug() << "VerificationResult result = LicenseClient::verifyLicense(";
    qDebug() << "    licenseStr,           // License字符串";
    qDebug() << "    \"public_key.pem\",     // 公钥文件路径";
    qDebug() << "    \"MyCustomer\",         // 客户名称";
    qDebug() << "    \"MyProduct\",          // 产品名称";
    qDebug() << "    \"1.0.0\",             // 产品版本";
    qDebug() << "    1,                   // 产品模块";
    qDebug() << "    expireDate,          // 过期时间";
    qDebug() << "    100,                 // 最大并发用户数";
    qDebug() << "    10L                  // 最大数量";
    qDebug() << ");";
    qDebug() << "";
    qDebug() << "或者使用公钥字符串:";
    qDebug() << "VerificationResult result = LicenseClient::verifyLicenseWithKey(";
    qDebug() << "    licenseStr,           // License字符串";
    qDebug() << "    publicKeyBase64,      // Base64编码的公钥";
    qDebug() << "    \"MyCustomer\",         // 客户名称";
    qDebug() << "    \"MyProduct\",          // 产品名称";
    qDebug() << "    \"1.0.0\",             // 产品版本";
    qDebug() << "    1,                   // 产品模块";
    qDebug() << "    expireDate,          // 过期时间";
    qDebug() << "    100,                 // 最大并发用户数";
    qDebug() << "    10L                  // 最大数量";
    qDebug() << ");";
    
    return 0;
}
