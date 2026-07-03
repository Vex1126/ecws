#include "EisElementRegistry.h"

#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QProcessEnvironment>
#include <QStandardPaths>

namespace Ms {

namespace {

EisElementRegistry::ElementDef makeDef(const QString &sym, const QString &name,
                                       const QString &desc, const QString &cat,
                                       bool container = false, bool cpp = true,
                                       const QString &inner = QString())
{
    EisElementRegistry::ElementDef d;
    d.symbol = sym;
    d.name = name;
    d.description = desc;
    d.category = cat;
    d.isContainer = container;
    d.cppImpedance = cpp;
    d.innerCdc = inner;
    return d;
}

} // namespace

EisElementRegistry &EisElementRegistry::instance()
{
    static EisElementRegistry reg;
    return reg;
}

EisElementRegistry::EisElementRegistry()
{
    initBuiltins();
    reloadUserDefined();
}

void EisElementRegistry::refreshUserDefinedStatus()
{
    m_userStatus.count = m_userDefined.size();
    if (m_userStatus.count > 0) {
        QString src;
        if (!m_userStatus.envPath.isEmpty() && QFile::exists(m_userStatus.envPath))
            src = m_userStatus.envPath;
        else if (!m_userStatus.configPath.isEmpty())
            src = m_userStatus.configPath;
        m_userStatus.message =
            QStringLiteral("已加载 %1 个用户元件：%2").arg(m_userStatus.count).arg(src);
        return;
    }
    const QString hintPath = m_userStatus.configPath.isEmpty()
                                 ? QStringLiteral("<AppConfig>/user_defined_elements.json")
                                 : m_userStatus.configPath;
    m_userStatus.message =
        QStringLiteral("未找到用户元件配置。可将 JSON 放到 %1，或设置环境变量 EC_HOST_USER_ELEMENTS。")
            .arg(hintPath);
}

void EisElementRegistry::initBuiltins()
{
    m_builtins = {
        makeDef(QStringLiteral("C"), QStringLiteral("C"), QStringLiteral("Capacitor"),
                QStringLiteral("basic")),
        makeDef(QStringLiteral("G"), QStringLiteral("G"), QStringLiteral("Gerischer"),
                QStringLiteral("basic")),
        makeDef(QStringLiteral("Ga"), QStringLiteral("Ga"), QStringLiteral("Gerischer, alt."),
                QStringLiteral("basic")),
        makeDef(QStringLiteral("H"), QStringLiteral("H"), QStringLiteral("Havriliak-Negami"),
                QStringLiteral("basic")),
        makeDef(QStringLiteral("Ha"), QStringLiteral("Ha"), QStringLiteral("Havriliak-Negami, alt."),
                QStringLiteral("basic")),
        makeDef(QStringLiteral("L"), QStringLiteral("L"), QStringLiteral("Inductor"),
                QStringLiteral("basic")),
        makeDef(QStringLiteral("La"), QStringLiteral("La"), QStringLiteral("Modified inductor"),
                QStringLiteral("basic")),
        makeDef(QStringLiteral("Ls"), QStringLiteral("Ls"), QStringLiteral("de Levie"),
                QStringLiteral("basic")),
        makeDef(QStringLiteral("Q"), QStringLiteral("Q"), QStringLiteral("CPE"),
                QStringLiteral("basic")),
        makeDef(QStringLiteral("R"), QStringLiteral("R"), QStringLiteral("Resistor"),
                QStringLiteral("basic")),
        makeDef(QStringLiteral("W"), QStringLiteral("W"), QStringLiteral("Warburg"),
                QStringLiteral("basic")),
        makeDef(QStringLiteral("Wo"), QStringLiteral("Wo"), QStringLiteral("Warburg (open)"),
                QStringLiteral("basic")),
        makeDef(QStringLiteral("Ws"), QStringLiteral("Ws"), QStringLiteral("Warburg (short)"),
                QStringLiteral("basic")),
        makeDef(QStringLiteral("Zarc"), QStringLiteral("Zarc"), QStringLiteral("Zarc (R||CPE)"),
                QStringLiteral("basic")),
        makeDef(QStringLiteral("Tlm"), QStringLiteral("Tlm"),
                QStringLiteral("传输线 TLM（通用，非 Container）"), QStringLiteral("tlm"), false,
                true),
        makeDef(QStringLiteral("Tlmbo"), QStringLiteral("Tlmbo"),
                QStringLiteral("多孔电极 TLM：blocking，开路边界"), QStringLiteral("tlm"), false,
                true),
        makeDef(QStringLiteral("Tlmbq"), QStringLiteral("Tlmbq"),
                QStringLiteral("多孔电极 TLM：blocking，开路 + CPE"), QStringLiteral("tlm"), false,
                true),
        makeDef(QStringLiteral("Tlmbs"), QStringLiteral("Tlmbs"),
                QStringLiteral("多孔电极 TLM：blocking，短路边界"), QStringLiteral("tlm"), false,
                true),
        makeDef(QStringLiteral("Tlmno"), QStringLiteral("Tlmno"),
                QStringLiteral("多孔电极 TLM：non-blocking，开路"), QStringLiteral("tlm"), false,
                true),
        makeDef(QStringLiteral("Tlmnq"), QStringLiteral("Tlmnq"),
                QStringLiteral("多孔电极 TLM：non-blocking，开路 + CPE"), QStringLiteral("tlm"),
                false, true),
        makeDef(QStringLiteral("Tlmns"), QStringLiteral("Tlmns"),
                QStringLiteral("多孔电极 TLM：non-blocking，短路"), QStringLiteral("tlm"), false,
                true),
        makeDef(QStringLiteral("Ctr"), QStringLiteral("Container"),
                QStringLiteral("Sub-circuit container (nested CDC)"), QStringLiteral("container"),
                true, true, QStringLiteral("R")),
    };
}

EisElementRegistry::UserDefinedStatus EisElementRegistry::reloadUserDefined()
{
    m_userDefined.clear();
    m_userStatus = {};

    const QByteArray envPath = qgetenv("EC_HOST_USER_ELEMENTS");
    if (!envPath.isEmpty()) {
        m_userStatus.envPath = QString::fromUtf8(envPath);
        loadUserDefinedFile(m_userStatus.envPath);
    }
    const QString configDir = QStandardPaths::writableLocation(QStandardPaths::AppConfigLocation);
    if (!configDir.isEmpty()) {
        m_userStatus.configPath = configDir + QStringLiteral("/user_defined_elements.json");
        if (m_userDefined.isEmpty())
            loadUserDefinedFile(m_userStatus.configPath);
    }

    refreshUserDefinedStatus();
    return m_userStatus;
}

bool EisElementRegistry::loadUserDefinedFile(const QString &path)
{
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly))
        return false;
    const QJsonDocument doc = QJsonDocument::fromJson(file.readAll());
    if (!doc.isObject())
        return false;
    const QJsonArray arr = doc.object().value(QStringLiteral("elements")).toArray();
    for (const QJsonValue &v : arr) {
        const QJsonObject o = v.toObject();
        const QString sym = o.value(QStringLiteral("symbol")).toString().trimmed();
        if (sym.isEmpty())
            continue;
        EisElementRegistry::ElementDef d;
        d.symbol = sym;
        d.name = o.value(QStringLiteral("name")).toString(sym);
        d.description = o.value(QStringLiteral("description")).toString(d.name);
        d.category = QStringLiteral("user");
        d.isContainer = o.value(QStringLiteral("is_container")).toBool(false);
        d.innerCdc = o.value(QStringLiteral("inner_cdc")).toString(
            o.value(QStringLiteral("cdc")).toString(QStringLiteral("R")));
        d.cppImpedance = !d.isContainer;
        m_userDefined.append(d);
    }
    return !m_userDefined.isEmpty();
}

QVector<EisElementRegistry::ElementDef> EisElementRegistry::allElements() const
{
    QVector<ElementDef> out = m_builtins;
    out += m_userDefined;
    return out;
}

QStringList EisElementRegistry::paletteSymbols() const
{
    QStringList out;
    for (const ElementDef &d : m_builtins)
        out.append(d.symbol);
    for (const ElementDef &d : m_userDefined)
        out.append(d.symbol);
    return out;
}

QVariantList EisElementRegistry::paletteEntries() const
{
    QVariantList out;
    for (const ElementDef &d : allElements()) {
        QVariantMap m;
        m.insert(QStringLiteral("symbol"), d.symbol);
        m.insert(QStringLiteral("name"), d.name);
        m.insert(QStringLiteral("description"), d.description);
        m.insert(QStringLiteral("category"), d.category);
        m.insert(QStringLiteral("is_container"), d.isContainer);
        m.insert(QStringLiteral("inner_cdc"), d.innerCdc);
        m.insert(QStringLiteral("is_user_defined"), d.category == QLatin1String("user"));
        out.append(m);
    }
    return out;
}

bool EisElementRegistry::isKnownSymbol(const QString &symbol) const
{
    if (symbol == QLatin1String("RQ") || symbol == QLatin1String("RL")
        || symbol == QLatin1String("RW") || symbol == QLatin1String("RC"))
        return true;
    ElementDef tmp;
    return lookup(symbol, &tmp);
}

bool EisElementRegistry::lookup(const QString &symbol, ElementDef *out) const
{
    for (const ElementDef &d : m_builtins) {
        if (d.symbol == symbol) {
            if (out)
                *out = d;
            return true;
        }
    }
    for (const ElementDef &d : m_userDefined) {
        if (d.symbol == symbol) {
            if (out)
                *out = d;
            return true;
        }
    }
    return false;
}

bool EisElementRegistry::isTlmFamily(const QString &symbol) const
{
    return symbol.startsWith(QLatin1String("Tlm"), Qt::CaseInsensitive);
}

QStringList EisElementRegistry::tlmVariantSymbols() const
{
    return {QStringLiteral("Tlm"),  QStringLiteral("Tlmbo"), QStringLiteral("Tlmbq"),
            QStringLiteral("Tlmbs"), QStringLiteral("Tlmno"), QStringLiteral("Tlmnq"),
            QStringLiteral("Tlmns")};
}

bool EisElementRegistry::isBuiltinTlmVariant(const QString &symbol) const
{
    return tlmVariantSymbols().contains(symbol, Qt::CaseInsensitive);
}

QString EisElementRegistry::tlmVariantHelp(const QString &symbol) const
{
    if (!isBuiltinTlmVariant(symbol))
        return {};
    if (symbol == QLatin1String("Tlm"))
        return QStringLiteral(
            "通用传输线 Container：X_1（液相）、Zeta（界面 CPE）、Z_B/Z_A 边界。"
            "默认 X_1=[R], Zeta=[Q]；Z_B=short/open 或 [Q] 子电路。");
    if (symbol == QLatin1String("Tlmbo"))
        return QStringLiteral("Blocking 多孔电极，开路边界（Bisquert model b）。");
    if (symbol == QLatin1String("Tlmbq"))
        return QStringLiteral("Blocking 多孔电极，开路 + CPE 分支（bq）。");
    if (symbol == QLatin1String("Tlmbs"))
        return QStringLiteral("Blocking 多孔电极，短路边界（bs）。");
    if (symbol == QLatin1String("Tlmno"))
        return QStringLiteral("Non-blocking 多孔电极，开路（no）。");
    if (symbol == QLatin1String("Tlmnq"))
        return QStringLiteral("Non-blocking 多孔电极，开路 + CPE（nq）。");
    if (symbol == QLatin1String("Tlmns"))
        return QStringLiteral("Non-blocking 多孔电极，短路（Bisquert model g, Z_B=0）。");
    return QStringLiteral("传输线族元件（pyimpspec 5.x 公式）。");
}

} // namespace Ms
