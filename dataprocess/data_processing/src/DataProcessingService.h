#pragma once

#include <QList>
#include <QObject>
#include <QPair>
#include <QString>
#include <QVariant>
#include <QVariantList>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>

namespace Ms {

class DataProcessingService : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

public:
    explicit DataProcessingService(QObject *parent = nullptr);

    Q_INVOKABLE QVariantList projects() const;
    Q_INVOKABLE QVariantList allFiles() const;
    Q_INVOKABLE QVariant fileById(const QString &fileId) const;
    Q_INVOKABLE QString extensionColor(const QString &ext) const;
    Q_INVOKABLE QVariantMap buildDataset(const QVariantMap &file) const;
    Q_INVOKABLE QVariantList applyProcessing(const QVariantList &points, const QVariantList &chain) const;
    Q_INVOKABLE QVariantList detectPeaks(const QVariantList &points, double minX, double maxX) const;

private:
    QVariantMap plotMeta(const QString &methodId) const;
    QVariantList rows(const QList<QPair<QString, QString>> &items) const;
};

} // namespace Ms
