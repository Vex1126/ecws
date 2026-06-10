#pragma once

#include <QtCore/QObject>
#include <QtCore/QStringList>
#include <QtCore/QVariantList>
#include <QtCore/QVariantMap>
#include <QtQml/qqmlregistration.h>
#include <QQmlEngine>
#include <QJSEngine>

namespace Ms {

class MethodLibraryStore : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    Q_PROPERTY(QVariantList customMethods READ customMethods NOTIFY customMethodsChanged)
    Q_PROPERTY(QStringList favorites READ favorites NOTIFY favoritesChanged)
    Q_PROPERTY(int systemMethodCount READ systemMethodCount CONSTANT)
    Q_PROPERTY(int customMethodCount READ customMethodCount NOTIFY customMethodsChanged)
    Q_PROPERTY(int favoriteCount READ favoriteCount NOTIFY favoritesChanged)
    Q_PROPERTY(int totalMethodCount READ totalMethodCount NOTIFY customMethodsChanged)

public:
    explicit MethodLibraryStore(QObject *parent = nullptr);

    static MethodLibraryStore *create(QQmlEngine *engine, QJSEngine *jsEngine);

    QVariantList customMethods() const { return m_customMethods; }
    QStringList favorites() const { return m_favorites; }
    int systemMethodCount() const;
    int customMethodCount() const { return m_customMethods.size(); }
    int favoriteCount() const { return m_favorites.size(); }
    int totalMethodCount() const { return systemMethodCount() + customMethodCount(); }

    Q_INVOKABLE QVariantList systemMethods() const;
    Q_INVOKABLE QVariantList filteredMethods(const QString &searchQuery,
                                             const QString &category,
                                             const QString &viewMode) const;
    Q_INVOKABLE QVariantMap methodById(const QString &id) const;
    Q_INVOKABLE bool isFavorite(const QString &id) const;
    Q_INVOKABLE void toggleFavorite(const QString &id);
    Q_INVOKABLE void setViewModeFavorites();
    Q_INVOKABLE bool createCustomMethod(const QString &baseMethodId,
                                        const QString &name,
                                        const QString &nameEn);
    Q_INVOKABLE bool deleteCustomMethod(const QString &id);
    Q_INVOKABLE QVariantMap copyCustomMethod(const QString &id);
    Q_INVOKABLE QVariantList parameterConfig(const QString &methodId,
                                             const QString &methodNameEn) const;

signals:
    void customMethodsChanged();
    void favoritesChanged();

private:
    QVariantMap makeMethod(const QString &id,
                           const QString &name,
                           const QString &nameEn,
                           const QString &category,
                           const QString &type,
                           const QString &description,
                           int parameters,
                           const QString &icon,
                           const QString &createdBy = QString(),
                           const QString &lastModified = QString()) const;

    bool matchesSearch(const QVariantMap &method, const QString &query) const;
    void persistCustomMethods();
    void persistFavorites();
    void loadPersistedData();

    QVariantList m_customMethods;
    QStringList m_favorites;
};

} // namespace Ms
