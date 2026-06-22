#include "licenseutils.h"
#include <QJsonDocument>
#include <QJsonObject>
#include <QByteArray>
#include <QDebug>
#include <QRegularExpression>

// OpenSSL headers
#include <openssl/rsa.h>
#include <openssl/pem.h>
#include <openssl/evp.h>
#include <openssl/sha.h>
#include <openssl/err.h>
#include <openssl/bio.h>

VerificationResult LicenseUtils::verifyLicense(
    const QString &publicKeyBase64,
    const QString &licenseStr,
    const QString &expectedHardwareHash,
    const QString &expectedCustomerName,
    const QString &expectedProductName,
    const QString &expectedProductVersion,
    int expectedProductModule,
    const QDateTime &expectedExpireDate,
    int expectedMaxConcurrentUsers,
    qint64 expectedMaxCount)
{
    try {
        // 分割License信息和签名
        QStringList parts = licenseStr.split('#');
        if (parts.size() != 2) {
            return VerificationResult(false, "无效的License格式");
        }
        
        QString licenseJson = parts[0];
        QString signStr = parts[1];
        
        // 解码Base64公钥
        QByteArray publicKeyBytes = QByteArray::fromBase64(publicKeyBase64.toUtf8());
        
        // 解码Base64签名
        QByteArray signBytes = QByteArray::fromBase64(signStr.toUtf8());
        
        // 验证签名
        QByteArray licenseJsonBytes = licenseJson.toUtf8();
        if (!verifyRSASignature(publicKeyBytes, licenseJsonBytes, signBytes)) {
            return VerificationResult(false, "签名验证失败，License可能被篡改");
        }
        
        // 解析License信息
        QJsonParseError error;
        QJsonDocument doc = QJsonDocument::fromJson(licenseJsonBytes, &error);
        if (error.error != QJsonParseError::NoError) {
            return VerificationResult(false, QString("License JSON解析失败: %1").arg(error.errorString()));
        }
        
        if (!doc.isObject()) {
            return VerificationResult(false, "License格式错误：不是有效的JSON对象");
        }
        
        LicenseInfo licenseInfo = LicenseInfo::fromJson(doc.object());
        
        // 验证硬件哈希
        if (licenseInfo.hardwareHash() != expectedHardwareHash) {
            return VerificationResult(false, "硬件不匹配，License无效");
        }
        
        // 验证客户名称
        if (!expectedCustomerName.isEmpty() && 
            expectedCustomerName != licenseInfo.customerName()) {
            return VerificationResult(false, "客户名称不匹配");
        }
        
        // 验证产品名称
        if (licenseInfo.productName() != expectedProductName) {
            return VerificationResult(false, "产品名称不匹配");
        }
        
        // 验证产品版本
        if (licenseInfo.productVersion() != expectedProductVersion) {
            return VerificationResult(false, "产品版本不匹配");
        }
        
        // 验证产品模块
        if (licenseInfo.productModule() != expectedProductModule) {
            return VerificationResult(false, "产品模块不匹配");
        }
        
        // 验证过期时间
        if (expectedExpireDate.isValid() && 
            expectedExpireDate > licenseInfo.expireDate()) {
            return VerificationResult(false, "过期时间未验证通过");
        }
        
        QDateTime now = QDateTime::currentDateTime();
        if (now > licenseInfo.expireDate()) {
            return VerificationResult(false, "License已过期");
        }
        
        // 验证最大并发用户数
        if (licenseInfo.maxConcurrentUsers() < expectedMaxConcurrentUsers) {
            return VerificationResult(false, "最大并发用户数超限制");
        }
        
        // 验证最大数量
        if (licenseInfo.maxCount() < expectedMaxCount) {
            return VerificationResult(false, "最大数量超限制");
        }
        
        // 所有验证通过
        QString message = QString("License验证通过，过期时间: %1, 最大并发数: %2, 最大数量: %3")
                          .arg(licenseInfo.expireDate().toString(Qt::ISODate))
                          .arg(licenseInfo.maxConcurrentUsers())
                          .arg(licenseInfo.maxCount());
        
        return VerificationResult(true, message);
        
    } catch (const std::exception &e) {
        return VerificationResult(false, QString("License验证失败: %1").arg(e.what()));
    } catch (...) {
        return VerificationResult(false, "License验证失败: 未知错误");
    }
}

bool LicenseUtils::verifyRSASignature(const QByteArray &publicKeyDer,
                                      const QByteArray &data,
                                      const QByteArray &signature)
{
    EVP_PKEY *pkey = nullptr;
    EVP_MD_CTX *mdctx = nullptr;
    BIO *bio = nullptr;
    bool result = false;
    int verifyResult = 0;
    
    // 尝试从DER格式的公钥创建EVP_PKEY
    const unsigned char *keyData = reinterpret_cast<const unsigned char *>(publicKeyDer.constData());
    const unsigned char *keyDataCopy = keyData; // d2i函数会修改指针
    pkey = d2i_PUBKEY(nullptr, &keyDataCopy, publicKeyDer.size());
    
    // 如果DER格式失败，尝试PEM格式
    if (!pkey) {
        // 创建BIO从内存读取
        bio = BIO_new_mem_buf(publicKeyDer.constData(), publicKeyDer.size());
        if (bio) {
            // 尝试读取PEM格式的公钥
            pkey = PEM_read_bio_PUBKEY(bio, nullptr, nullptr, nullptr);
            BIO_free(bio);
            bio = nullptr;
        }
    }
    
    if (!pkey) {
        qWarning() << "[LicenseUtils] 无法解析公钥（DER或PEM格式）";
        goto cleanup;
    }
    
    // 创建验证上下文
    mdctx = EVP_MD_CTX_new();
    if (!mdctx) {
        qWarning() << "[LicenseUtils] 无法创建MD上下文";
        goto cleanup;
    }
    
    // 初始化验证操作
    if (EVP_DigestVerifyInit(mdctx, nullptr, EVP_sha256(), nullptr, pkey) != 1) {
        qWarning() << "[LicenseUtils] 无法初始化验证操作";
        goto cleanup;
    }
    
    // 添加要验证的数据
    if (EVP_DigestVerifyUpdate(mdctx, data.constData(), data.size()) != 1) {
        qWarning() << "[LicenseUtils] 无法更新验证数据";
        goto cleanup;
    }
    
    // 验证签名
    verifyResult = EVP_DigestVerifyFinal(mdctx,
                                        reinterpret_cast<const unsigned char *>(signature.constData()),
                                        signature.size());
    
    result = (verifyResult == 1);
    
cleanup:
    if (mdctx) {
        EVP_MD_CTX_free(mdctx);
    }
    if (pkey) {
        EVP_PKEY_free(pkey);
    }
    if (bio) {
        BIO_free(bio);
    }
    
    return result;
}
