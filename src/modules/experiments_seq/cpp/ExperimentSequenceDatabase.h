#pragma once

#include <QtCore/QHash>
#include <QtCore/QString>
#include <QtCore/QVariantList>
#include <QtCore/QVariantMap>

namespace Ms {

class ExperimentSequenceDatabase
{
public:
    static constexpr const char *kDefaultUserId = "default";

    bool openUserDatabase(const QString &bundleDbPath);
    bool isOpen() const;
    QString lastError() const;
    QString dbPath() const;

    bool loadWorkspace(int *activeChannelOut,
                       QHash<int, QString> *selectedSequenceIdsOut,
                       int *totalChannelsOut,
                       int *availableChannelsOut,
                       QString *deviceSerialOut,
                       QString *deviceNameOut) const;

    bool saveWorkspace(int activeChannel,
                     const QHash<int, QString> &selectedSequenceIds,
                     int totalChannels,
                     int availableChannels,
                     const QString &deviceSerial,
                     const QString &deviceName);

    QHash<int, QVariantList> loadChannelSequences() const;
    bool upsertSequence(const QVariantMap &sequence);
    bool softDeleteSequence(const QString &sequenceUid);

private:
    static QString jsonCompact(const QVariant &value);
    static QVariant jsonParse(const QString &text);
    bool execSql(const QString &sql, const QVariantMap &binds = {});

    QString m_connectionName;
    QString m_dbPath;
    QString m_lastError;
};

} // namespace Ms
