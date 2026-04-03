#pragma once

#include <QtCore/QByteArray>
#include <QtCore/QList>
#include <QtCore/QObject>
#include <QtCore/QString>

#include "workstation_.pb.h"

namespace Ms {

/**
 * @brief Workstation 协议客户端（C++ 版基础能力）
 * 对应 Python Workstation.py 的核心链路：
 * protobuf 序列化 -> XOR -> AES(CBC) -> HDLC 封包，以及反向解包。
 */
class WorkstationProtocolClient : public QObject
{
    Q_OBJECT
public:
    explicit WorkstationProtocolClient(QObject *parent = nullptr);

    void setAesKeyIv(const QByteArray &key, const QByteArray &iv);
    void setCryptoEnabled(bool enabled);

    QByteArray packMessage(const Workstation::Message &message) const;
    bool unpackFrame(const QByteArray &framedPacket, Workstation::Message &message, QString *error = nullptr) const;

    QList<Workstation::Message> feed(const QByteArray &bytes, QString *error = nullptr);

    Workstation::Message makeSimpleRequest(Workstation::MessageType type) const;
    Workstation::Message makeCommandRequest(const QString &command) const;
    Workstation::Message makeDataRequest(int start, int length) const;

private:
    static QByteArray hdlcEncode(const QByteArray &input);
    static bool hdlcDecodeFirstFrame(const QByteArray &input, QByteArray &decoded, int &consumedBytes);
    static quint8 xorSum(const QByteArray &data);

    QByteArray encryptAesCbc(const QByteArray &plain, QString *error) const;
    QByteArray decryptAesCbc(const QByteArray &cipher, QString *error) const;

    QByteArray m_key;
    QByteArray m_iv;
    bool m_cryptoEnabled = true;
    // 与 pyWorkshop/Workstation.py 的 parser 对齐：逐字节状态机解帧
    bool m_inFrame = false;
    bool m_escaped = false;
    QByteArray m_frameBuffer;
};

} // namespace Ms
