#pragma once

#include <QtCore/QString>
#include <QtCore/QVariantList>
#include <QtCore/QVariantMap>

namespace Ms {

class MethodLibraryDatabase
{
public:
    bool openUserDatabase(const QString &bundleDbPath);
    bool isOpen() const;
    QString lastError() const;
    QString dbPath() const;

    QString methodCodeForUid(const QString &methodUid) const;
    QString methodCodeForUserUid(const QString &methodUid) const;
    qint64 systemMethodIdForUid(const QString &methodUid) const;
    qint64 systemMethodIdForCode(const QString &methodCode) const;
    qint64 userMethodSourceIdForUid(const QString &methodUid) const;
    bool userMethodExists(const QString &methodUid) const;

    QVariantList loadSystemMethodCards() const;
    QVariantList loadCustomMethodCards(const QString &ownerUserId = QStringLiteral("default")) const;
    QStringList loadFavorites(const QString &userId = QStringLiteral("default")) const;

    bool insertUserMethod(const QString &methodUid,
                          const QString &nameCn,
                          const QString &nameEn,
                          const QString &description,
                          int paramCount,
                          qint64 sourceMethodId,
                          const QString &creator,
                          const QString &ownerUserId = QStringLiteral("default"));
    bool softDeleteUserMethod(const QString &methodUid,
                              const QString &ownerUserId = QStringLiteral("default"));
    bool setFavorite(const QString &methodRef,
                     bool favorited,
                     const QString &userId = QStringLiteral("default"));

    QVariantList loadParameterConfig(const QString &methodCode) const;
    QVariantMap validateMethodParameters(const QString &methodCode,
                                         const QVariantMap &valuesByCode) const;
    bool saveUserMethodParamValues(const QString &methodUid,
                                   const QVariantMap &valuesByCode,
                                   const QString &ownerUserId = QStringLiteral("default"));
    QVariantMap loadUserMethodParamValues(const QString &methodUid,
                                          const QString &ownerUserId = QStringLiteral("default")) const;

private:
    QVariantList validateByParameterConstraints(const QString &methodCode,
                                                const QVariantMap &valuesByCode) const;
    QVariantList validateBySubmitRules(const QString &methodCode,
                                       const QVariantMap &valuesByCode) const;
    QStringList paramCodesForRule(qint64 ruleId) const;
    static QVariant normalizeValueForRule(const QVariant &raw, const QString &uiType);
    static QString valueToStorageText(const QVariant &value);
    static QString formatParamName(const QString &nameCn, const QString &suffix);
    static QString uiTypeForParam(const QString &dataType, const QString &uiComponent, int optionCount);
    static QVariant parseDefaultValue(const QString &uiType,
                                      const QString &dataType,
                                      const QString &defaultText,
                                      const QVariantList &options);
    QString m_connectionName;
    QString m_dbPath;
    QString m_lastError;
};

} // namespace Ms
