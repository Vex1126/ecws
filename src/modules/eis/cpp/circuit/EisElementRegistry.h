#pragma once

#include <QString>
#include <QStringList>
#include <QVariantList>
#include <QVector>

namespace Ms {

/** Built-in 21 + user-defined / container metadata (DearEIS elements registry). */
class EisElementRegistry
{
public:
    struct ElementDef {
        QString symbol;
        QString name;
        QString description;
        QString category;
        bool isContainer = false;
        bool cppImpedance = true;
        QString innerCdc;
    };

    struct UserDefinedStatus {
        int count = 0;
        QString message;
        QString envPath;
        QString configPath;
    };

    static EisElementRegistry &instance();

    UserDefinedStatus reloadUserDefined();
    UserDefinedStatus userDefinedStatus() const { return m_userStatus; }
    QVector<ElementDef> allElements() const;
    QStringList paletteSymbols() const;
    QVariantList paletteEntries() const;
    bool isKnownSymbol(const QString &symbol) const;
    bool lookup(const QString &symbol, ElementDef *out) const;
    bool isTlmFamily(const QString &symbol) const;
    /** All built-in Tlm variant symbols (pyimpspec 7 kinds). */
    QStringList tlmVariantSymbols() const;
    /** Short UI help; empty if not a Tlm symbol. */
    QString tlmVariantHelp(const QString &symbol) const;
    /** True when symbol is a known built-in Tlm variant (not user-defined). */
    bool isBuiltinTlmVariant(const QString &symbol) const;

private:
    EisElementRegistry();

    void initBuiltins();
    bool loadUserDefinedFile(const QString &path);

    void refreshUserDefinedStatus();

    QVector<ElementDef> m_builtins;
    QVector<ElementDef> m_userDefined;
    UserDefinedStatus m_userStatus;
};

} // namespace Ms
