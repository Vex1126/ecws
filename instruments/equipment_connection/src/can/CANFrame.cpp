#include "CANFrame.h"

namespace Ms {

CANFrame::CANFrame()
{
    m_canFrameDatas.resize(TTLength);
    m_canFrameDatas.fill(0);
    setDataLength(0);
}

CANFrame::CANFrame(const QByteArray &data, bool full)
{
    m_canFrameDatas.resize(TTLength);
    m_canFrameDatas.fill(0);
    if (full && data.size() == TTLength) {
        m_canFrameDatas = data;
    } else if (!full && data.size() <= DTLength) {
        setFrameData(data);
    }
}

bool CANFrame::isValid() const
{
    if (m_canFrameDatas.size() != TTLength)
        return false;
    quint8 b0 = static_cast<quint8>(m_canFrameDatas[0]);
    int len = dataLength();
    return (b0 & 0x20) == 0 && (b0 & 0x10) == 0 && len > 0 && len <= 8;
}

CANFrame::FFType CANFrame::ff() const
{
    if (m_canFrameDatas.size() < 1)
        return FFType::Standard;
    return (static_cast<quint8>(m_canFrameDatas[0]) & 0x80) ? FFType::Extend : FFType::Standard;
}

void CANFrame::setFf(FFType v)
{
    if (m_canFrameDatas.size() < 1)
        return;
    quint8 &b = reinterpret_cast<quint8 &>(m_canFrameDatas.data()[0]);
    if (v == FFType::Extend)
        b |= 0x80;
    else
        b &= 0x7F;
}

CANFrame::RTRType CANFrame::rtr() const
{
    if (m_canFrameDatas.size() < 1)
        return RTRType::Data;
    return (static_cast<quint8>(m_canFrameDatas[0]) & 0x40) ? RTRType::Remote : RTRType::Data;
}

void CANFrame::setRtr(RTRType v)
{
    if (m_canFrameDatas.size() < 1)
        return;
    quint8 &b = reinterpret_cast<quint8 &>(m_canFrameDatas.data()[0]);
    if (v == RTRType::Remote)
        b |= 0x40;
    else
        b &= 0xBF;
}

int CANFrame::dataLength() const
{
    if (m_canFrameDatas.size() < 1)
        return 0;
    return static_cast<quint8>(m_canFrameDatas[0]) & 0x0F;
}

void CANFrame::setDataLength(int len)
{
    if (m_canFrameDatas.size() < 1)
        return;
    int l = qBound(0, len, 8);
    quint8 &b = reinterpret_cast<quint8 &>(m_canFrameDatas.data()[0]);
    b = (b & 0xF0) | static_cast<quint8>(l);
}

uint32_t CANFrame::frameId() const
{
    if (m_canFrameDatas.size() < IDLength + 1)
        return 0;
    uint32_t id = 0;
    for (int i = 0; i < IDLength; ++i) {
        id = (id << 8) | static_cast<quint8>(m_canFrameDatas[i + 1]);
    }
    return ff() == FFType::Standard ? (id & MaxStandardID) : (id & MaxExtendID);
}

void CANFrame::setFrameId(uint32_t id)
{
    if (m_canFrameDatas.size() < IDLength + 1)
        return;
    setFf(id > MaxStandardID ? FFType::Extend : FFType::Standard);
    for (int i = 0; i < IDLength; ++i) {
        m_canFrameDatas[IDLength - i] = static_cast<char>(id & 0xFF);
        id >>= 8;
    }
}

QByteArray CANFrame::frameData() const
{
    int len = dataLength();
    if (len <= 0)
        return {};
    return m_canFrameDatas.mid(IDLength + 1, len);
}

void CANFrame::setFrameData(const QByteArray &data)
{
    if (data.size() > DTLength || m_canFrameDatas.size() < TTLength)
        return;
    for (int i = 0; i < data.size(); ++i)
        m_canFrameDatas[IDLength + 1 + i] = data[i];
    setDataLength(data.size());
}

QByteArray CANFrame::canFrameDatas() const
{
    return m_canFrameDatas;
}

void CANFrame::setCanFrameDatas(const QByteArray &data)
{
    if (data.size() == TTLength)
        m_canFrameDatas = data;
}

} // namespace Ms
