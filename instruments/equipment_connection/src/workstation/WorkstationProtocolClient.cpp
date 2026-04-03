#include "WorkstationProtocolClient.h"

#include <QtCore/QLoggingCategory>

#if defined(MS_EC_HAS_OPENSSL)
#include <openssl/evp.h>
#endif

Q_LOGGING_CATEGORY(ecWsProto, "ec.workstation.protocol")

namespace Ms {

namespace {
constexpr char kDefaultAesKey[] = "INESA Scientific";
constexpr char kDefaultAesIv[] = "0123456789abcdef";
}

WorkstationProtocolClient::WorkstationProtocolClient(QObject *parent)
    : QObject(parent)
    , m_key(kDefaultAesKey)
    , m_iv(kDefaultAesIv)
{
}

void WorkstationProtocolClient::setAesKeyIv(const QByteArray &key, const QByteArray &iv)
{
    m_key = key;
    m_iv = iv;
}

void WorkstationProtocolClient::setCryptoEnabled(bool enabled)
{
    m_cryptoEnabled = enabled;
}

QByteArray WorkstationProtocolClient::packMessage(const Workstation::Message &message) const
{
    QByteArray payload;
    payload.resize(static_cast<int>(message.ByteSizeLong()));
    message.SerializeToArray(payload.data(), payload.size());
    payload.append(static_cast<char>(xorSum(payload)));

    QString err;
    const QByteArray cipher = m_cryptoEnabled ? encryptAesCbc(payload, &err) : payload;
    if (m_cryptoEnabled && !err.isEmpty()) {
        qCWarning(ecWsProto) << "packMessage encrypt failed:" << err;
        return {};
    }
    return hdlcEncode(cipher);
}

bool WorkstationProtocolClient::unpackFrame(const QByteArray &framedPacket, Workstation::Message &message,
                                            QString *error) const
{
    QByteArray decoded;
    int consumed = 0;
    if (!hdlcDecodeFirstFrame(framedPacket, decoded, consumed)) {
        if (error)
            *error = QStringLiteral("No complete HDLC frame");
        return false;
    }

    QString err;
    const QByteArray plain = m_cryptoEnabled ? decryptAesCbc(decoded, &err) : decoded;
    if (m_cryptoEnabled && !err.isEmpty()) {
        if (error)
            *error = err;
        return false;
    }
    if (plain.size() < 2) {
        if (error)
            *error = QStringLiteral("Plain payload too short");
        return false;
    }
    if (xorSum(plain) != 0) {
        if (error)
            *error = QStringLiteral("XOR checksum failed");
        return false;
    }

    const QByteArray pbData = plain.left(plain.size() - 1);
    if (!message.ParseFromArray(pbData.constData(), pbData.size())) {
        if (error)
            *error = QStringLiteral("Protobuf parse failed");
        return false;
    }
    Q_UNUSED(consumed);
    return true;
}

QList<Workstation::Message> WorkstationProtocolClient::feed(const QByteArray &bytes, QString *error)
{
    QList<Workstation::Message> out;

    // 逐字节解码，行为对齐 Workstation.py::decode/parser：
    // - 以 0x7E 为帧边界
    // - 处理 0x7D 转义
    // - 支持拆包/粘包/连续分隔符
    for (const char ch : bytes) {
        const quint8 c = static_cast<quint8>(ch);

        if (c == 0x7E) {
            if (m_inFrame && !m_frameBuffer.isEmpty()) {
                QString err;
                const QByteArray plain = m_cryptoEnabled ? decryptAesCbc(m_frameBuffer, &err) : m_frameBuffer;
                if (m_cryptoEnabled && !err.isEmpty()) {
                    if (error)
                        *error = err;
                } else if (plain.size() < 2) {
                    if (error)
                        *error = QStringLiteral("Plain payload too short");
                } else if (xorSum(plain) != 0) {
                    if (error)
                        *error = QStringLiteral("XOR checksum failed");
                } else {
                    Workstation::Message msg;
                    const QByteArray pbData = plain.left(plain.size() - 1);
                    if (msg.ParseFromArray(pbData.constData(), pbData.size()))
                        out.push_back(msg);
                    else if (error)
                        *error = QStringLiteral("Protobuf parse failed");
                }
            }

            // 0x7E 同时也是下一帧起始
            m_inFrame = true;
            m_escaped = false;
            m_frameBuffer.clear();
            continue;
        }

        if (!m_inFrame)
            continue;

        if (m_escaped) {
            m_frameBuffer.push_back(static_cast<char>(c ^ 0x20));
            m_escaped = false;
            continue;
        }

        if (c == 0x7D) {
            m_escaped = true;
            continue;
        }

        m_frameBuffer.push_back(static_cast<char>(c));
    }

    return out;
}

Workstation::Message WorkstationProtocolClient::makeSimpleRequest(Workstation::MessageType type) const
{
    Workstation::Message message;
    message.set_type(type);
    return message;
}

Workstation::Message WorkstationProtocolClient::makeCommandRequest(const QString &command) const
{
    Workstation::Message message;
    message.set_type(Workstation::TypeCommandRequest);
    message.mutable_commandrequest()->set_request(command.toStdString());
    return message;
}

Workstation::Message WorkstationProtocolClient::makeDataRequest(int start, int length) const
{
    (void) start;
    // workstation_.proto: DataRequest 仅含 length（无 start 字段）
    Workstation::Message message;
    message.set_type(Workstation::TypeDataRequest);
    message.mutable_datarequest()->set_length(static_cast<quint32>(length));
    return message;
}

QByteArray WorkstationProtocolClient::hdlcEncode(const QByteArray &input)
{
    QByteArray out;
    out.reserve(input.size() * 2 + 2);
    out.push_back(static_cast<char>(0x7E));
    for (const auto b : input) {
        const quint8 c = static_cast<quint8>(b);
        if (c == 0x7D) {
            out.push_back(static_cast<char>(0x7D));
            out.push_back(static_cast<char>(0x5D));
        } else if (c == 0x7E) {
            out.push_back(static_cast<char>(0x7D));
            out.push_back(static_cast<char>(0x5E));
        } else {
            out.push_back(static_cast<char>(c));
        }
    }
    out.push_back(static_cast<char>(0x7E));
    return out;
}

bool WorkstationProtocolClient::hdlcDecodeFirstFrame(const QByteArray &input, QByteArray &decoded, int &consumedBytes)
{
    decoded.clear();
    consumedBytes = 0;

    int start = input.indexOf(static_cast<char>(0x7E));
    if (start < 0)
        return false;

    bool escaped = false;
    for (int i = start + 1; i < input.size(); ++i) {
        const quint8 c = static_cast<quint8>(input.at(i));
        if (escaped) {
            decoded.push_back(static_cast<char>(c ^ 0x20));
            escaped = false;
            continue;
        }
        if (c == 0x7D) {
            escaped = true;
            continue;
        }
        if (c == 0x7E) {
            consumedBytes = i + 1;
            return !decoded.isEmpty();
        }
        decoded.push_back(static_cast<char>(c));
    }
    return false;
}

quint8 WorkstationProtocolClient::xorSum(const QByteArray &data)
{
    quint8 x = 0;
    for (char c : data)
        x ^= static_cast<quint8>(c);
    return x;
}

QByteArray WorkstationProtocolClient::encryptAesCbc(const QByteArray &plain, QString *error) const
{
#if defined(MS_EC_HAS_OPENSSL)
    if (m_key.size() != 16 || m_iv.size() != 16) {
        if (error)
            *error = QStringLiteral("AES-128-CBC requires 16-byte key and 16-byte IV");
        return {};
    }

    EVP_CIPHER_CTX *ctx = EVP_CIPHER_CTX_new();
    if (!ctx) {
        if (error)
            *error = QStringLiteral("EVP_CIPHER_CTX_new failed");
        return {};
    }

    QByteArray out;
    out.resize(plain.size() + 16);
    int outLen1 = 0;
    int outLen2 = 0;

    const int ok1 = EVP_EncryptInit_ex(ctx, EVP_aes_128_cbc(), nullptr,
                                       reinterpret_cast<const unsigned char *>(m_key.constData()),
                                       reinterpret_cast<const unsigned char *>(m_iv.constData()));
    const int ok2 = ok1 ? EVP_EncryptUpdate(ctx, reinterpret_cast<unsigned char *>(out.data()), &outLen1,
                                            reinterpret_cast<const unsigned char *>(plain.constData()),
                                            plain.size())
                        : 0;
    const int ok3 = ok2 ? EVP_EncryptFinal_ex(ctx, reinterpret_cast<unsigned char *>(out.data() + outLen1), &outLen2)
                        : 0;
    EVP_CIPHER_CTX_free(ctx);

    if (!ok3) {
        if (error)
            *error = QStringLiteral("AES encrypt failed");
        return {};
    }
    out.resize(outLen1 + outLen2);
    return out;
#else
    Q_UNUSED(plain);
    if (error)
        *error = QStringLiteral("OpenSSL not enabled");
    return {};
#endif
}

QByteArray WorkstationProtocolClient::decryptAesCbc(const QByteArray &cipher, QString *error) const
{
#if defined(MS_EC_HAS_OPENSSL)
    if (m_key.size() != 16 || m_iv.size() != 16) {
        if (error)
            *error = QStringLiteral("AES-128-CBC requires 16-byte key and 16-byte IV");
        return {};
    }

    EVP_CIPHER_CTX *ctx = EVP_CIPHER_CTX_new();
    if (!ctx) {
        if (error)
            *error = QStringLiteral("EVP_CIPHER_CTX_new failed");
        return {};
    }

    QByteArray out;
    out.resize(cipher.size());
    int outLen1 = 0;
    int outLen2 = 0;

    const int ok1 = EVP_DecryptInit_ex(ctx, EVP_aes_128_cbc(), nullptr,
                                       reinterpret_cast<const unsigned char *>(m_key.constData()),
                                       reinterpret_cast<const unsigned char *>(m_iv.constData()));
    const int ok2 = ok1 ? EVP_DecryptUpdate(ctx, reinterpret_cast<unsigned char *>(out.data()), &outLen1,
                                            reinterpret_cast<const unsigned char *>(cipher.constData()),
                                            cipher.size())
                        : 0;
    const int ok3 = ok2 ? EVP_DecryptFinal_ex(ctx, reinterpret_cast<unsigned char *>(out.data() + outLen1), &outLen2)
                        : 0;
    EVP_CIPHER_CTX_free(ctx);

    if (!ok3) {
        if (error)
            *error = QStringLiteral("AES decrypt failed");
        return {};
    }
    out.resize(outLen1 + outLen2);
    return out;
#else
    Q_UNUSED(cipher);
    if (error)
        *error = QStringLiteral("OpenSSL not enabled");
    return {};
#endif
}

} // namespace Ms
