#include "PasswordHasher.h"
#include <QRandomGenerator>
#include <QByteArray>
#include <QCryptographicHash>
#include <QMessageAuthenticationCode>
#include <QRandomGenerator>
#include <QStringList>

namespace {

constexpr int kIterations = 120000;
constexpr int kDerivedKeyBytes = 32;

QByteArray int32BigEndian(int i)
{
    QByteArray b(4, 0);
    b[0] = char((i >> 24) & 0xff);
    b[1] = char((i >> 16) & 0xff);
    b[2] = char((i >> 8) & 0xff);
    b[3] = char(i & 0xff);
    return b;
}

QByteArray hmacSha256(const QByteArray& key, const QByteArray& data)
{
    QMessageAuthenticationCode mac(QCryptographicHash::Sha256, key);
    mac.addData(data);
    return mac.result();
}

QByteArray pbkdf2_hmac_sha256(const QByteArray& password, const QByteArray& salt, int iterations, int dkLen)
{
    QByteArray result;
    const int hLen = 32;
    int blockIndex = 1;
    while (result.size() < dkLen) {
        QByteArray u = hmacSha256(password, salt + int32BigEndian(blockIndex));
        QByteArray t = u;
        QByteArray uj = u;
        for (int j = 1; j < iterations; ++j) {
            uj = hmacSha256(password, uj);
            for (int k = 0; k < t.size(); ++k)
                t[k] = char(quint8(t[k]) ^ quint8(uj[k]));
        }
        result += t;
        ++blockIndex;
    }
    return result.left(dkLen);
}

bool slowEquals(const QByteArray& a, const QByteArray& b)
{
    if (a.size() != b.size())
        return false;
    quint8 diff = 0;
    for (int i = 0; i < a.size(); ++i)
        diff |= quint8(a[i]) ^ quint8(b[i]);
    return diff == 0;
}

} // namespace

namespace PasswordHasher {

bool isModernHash(const QString& storedHash)
{
    return storedHash.startsWith(QStringLiteral("pbkdf2$"));
}

QString hashPassword(const QString& plainPassword)
{
    QByteArray salt(16, 0);
    for (int i = 0; i < salt.size(); ++i)
        salt[i] = char(QRandomGenerator::global()->bounded(256));

    const QByteArray dk = pbkdf2_hmac_sha256(plainPassword.toUtf8(), salt, kIterations, kDerivedKeyBytes);
    return QStringLiteral("pbkdf2$%1$%2$%3")
        .arg(kIterations)
        .arg(QString::fromLatin1(salt.toHex()))
        .arg(QString::fromLatin1(dk.toHex()));
}

bool verifyPassword(const QString& storedHash, const QString& plainPassword)
{
    if (storedHash.startsWith(QStringLiteral("pbkdf2$"))) {
        const QStringList parts = storedHash.split(QLatin1Char('$'));
        if (parts.size() != 4)
            return false;
        bool ok = false;
        const int iterations = parts.at(1).toInt(&ok);
        if (!ok || iterations < 1000)
            return false;
        const QByteArray salt = QByteArray::fromHex(parts.at(2).toLatin1());
        const QByteArray expect = QByteArray::fromHex(parts.at(3).toLatin1());
        if (salt.isEmpty() || expect.isEmpty())
            return false;
        const QByteArray got = pbkdf2_hmac_sha256(plainPassword.toUtf8(), salt, iterations, expect.size());
        return slowEquals(got, expect);
    }
    return storedHash == plainPassword;
}

} // namespace PasswordHasher
