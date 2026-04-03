#pragma once

#include <QtCore/QByteArray>
#include <QtCore/QObject>

namespace Ms {

/**
 * @brief 数据处理流水线抽象接口（阶段一骨架）
 */
class IDataPipeline : public QObject
{
    Q_OBJECT
public:
    explicit IDataPipeline(QObject *parent = nullptr)
        : QObject(parent)
    {
    }
    ~IDataPipeline() override = default;

    virtual void ingest(const QByteArray &rawPayload) = 0;

signals:
    void resultReady(const QByteArray &resultPayload);
};

} // namespace Ms
