#pragma once

#include <QtCore/QByteArray>
#include <QtCore/QMetaType>
#include <QtCore/QObject>

namespace Ms {

/**
 * @brief CAN 帧数据结构
 * 总长度 13 字节：1 字节帧头 + 4 字节 ID + 8 字节数据
 * 源自 ICP-MS Team-Net-MEF Frame.cs
 */
class CANFrame
{
public:
    enum class FFType { Standard, Extend };
    enum class RTRType { Remote, Data };

    static constexpr int TTLength = 13;
    static constexpr int IDLength = 4;
    static constexpr int DTLength = 8;
    static constexpr uint32_t MaxStandardID = 0x7FF;
    static constexpr uint32_t MaxExtendID = 0x1FFFFFFF;

    CANFrame();
    explicit CANFrame(const QByteArray &data, bool full = true);

    bool isValid() const;

    FFType ff() const;
    void setFf(FFType v);

    RTRType rtr() const;
    void setRtr(RTRType v);

    int dataLength() const;
    void setDataLength(int len);

    uint32_t frameId() const;
    void setFrameId(uint32_t id);

    QByteArray frameData() const;
    void setFrameData(const QByteArray &data);

    QByteArray canFrameDatas() const;
    void setCanFrameDatas(const QByteArray &data);

private:
    QByteArray m_canFrameDatas;
};

} // namespace Ms

Q_DECLARE_METATYPE(Ms::CANFrame)
