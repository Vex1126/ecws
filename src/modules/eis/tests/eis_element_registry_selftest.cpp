#include "EisElementRegistry.h"

#include "EisCdcAst.h"

#include <QtCore/QCoreApplication>
#include <QtCore/QDir>
#include <cstdio>
#include <cstdlib>

using namespace Ms;

static QString resolveRepoRoot()
{
    const QByteArray env = qgetenv("EC_EIS_GOLDEN_DIR");
    if (!env.isEmpty()) {
        const QDir d(QString::fromUtf8(env));
        if (d.exists(QStringLiteral("golden/manifest.json")))
            return d.absolutePath();
    }
    QDir d(QCoreApplication::applicationDirPath());
    for (int i = 0; i < 8; ++i) {
        if (d.exists(QStringLiteral("golden/manifest.json")))
            return d.absolutePath();
        if (!d.cdUp())
            break;
    }
    return {};
}

int main(int argc, char *argv[])
{
    QCoreApplication app(argc, argv);

    int failures = 0;
    const QString repoRoot = resolveRepoRoot();
    if (!repoRoot.isEmpty()) {
        const QString userJson =
            repoRoot + QStringLiteral("/src/modules/eis/scripts/user_defined_elements.json.example");
        qputenv("EC_HOST_USER_ELEMENTS", userJson.toUtf8());
    }

    EisElementRegistry &reg = EisElementRegistry::instance();
    reg.reloadUserDefined();

    if (reg.paletteSymbols().size() < 22) {
        std::fprintf(stderr, "[count] expected >=22 builtins, got %d\n",
                     reg.paletteSymbols().size());
        ++failures;
    }

    if (!reg.isTlmFamily(QStringLiteral("Tlm"))
        || !reg.isTlmFamily(QStringLiteral("Tlmbo"))) {
        std::fprintf(stderr, "[tlm] isTlmFamily failed\n");
        ++failures;
    }

    for (const QString &sym : reg.tlmVariantSymbols()) {
        if (!reg.isBuiltinTlmVariant(sym) || reg.tlmVariantHelp(sym).isEmpty()) {
            std::fprintf(stderr, "[tlm] variant %s missing help\n", sym.toUtf8().constData());
            ++failures;
        }
    }

    const auto ud = reg.reloadUserDefined();
    if (ud.message.isEmpty()) {
        std::fprintf(stderr, "[user] reload message empty\n");
        ++failures;
    } else {
        std::fprintf(stderr, "[user] %s\n", ud.message.toUtf8().constData());
    }

    EisElementRegistry::ElementDef ctr;
    if (!reg.lookup(QStringLiteral("Ctr"), &ctr) || !ctr.isContainer
        || ctr.innerCdc.isEmpty()) {
        std::fprintf(stderr, "[Ctr] container def missing\n");
        ++failures;
    }

    if (!reg.lookup(QStringLiteral("R"), &ctr) || !ctr.cppImpedance) {
        std::fprintf(stderr, "[R] basic element missing\n");
        ++failures;
    }

    const QVariantList entries = reg.paletteEntries();
    bool hasTlmCategory = false;
    for (const QVariant &v : entries) {
        const QVariantMap m = v.toMap();
        if (m.value(QStringLiteral("category")).toString() == QLatin1String("tlm"))
            hasTlmCategory = true;
    }
    if (!hasTlmCategory) {
        std::fprintf(stderr, "[palette] no tlm category entries\n");
        ++failures;
    }

    if (repoRoot.isEmpty()) {
        std::fprintf(stderr, "[user] skip parse test (EC_EIS_GOLDEN_DIR unset)\n");
    } else if (!reg.isKnownSymbol(QStringLiteral("MyRC"))
               || !reg.isKnownSymbol(QStringLiteral("MyR"))) {
        std::fprintf(stderr, "[user] MyRC/MyR not registered\n");
        ++failures;
    } else {
        QString parseErr;
        const EisCdcAst ast = parseCdcAstTree(QStringLiteral("[MyRC]"), &parseErr);
        QString parsedSym;
        if (ast.kind == EisCdcAstKind::Element)
            parsedSym = ast.element;
        else if (!ast.children.isEmpty() && ast.children.first().kind == EisCdcAstKind::Element)
            parsedSym = ast.children.first().element;
        if (!parseErr.isEmpty() || parsedSym != QStringLiteral("MyRC")) {
            std::fprintf(stderr, "[user-parse] [MyRC] failed: %s sym=%s\n",
                         parseErr.toUtf8().constData(), parsedSym.toUtf8().constData());
            ++failures;
        } else {
            std::fprintf(stderr, "[user-parse] OK [MyRC]\n");
        }
    }

    if (failures == 0)
        std::fprintf(stderr, "[registry] OK elements=%d\n", reg.allElements().size());

    return failures == 0 ? EXIT_SUCCESS : EXIT_FAILURE;
}
