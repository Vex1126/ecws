#include "EisGoldenJson.h"

#include "EisCdcAst.h"
#include "EisCircuitGraphCore.h"
#include "EisCircuitValidator.h"

#include <QCoreApplication>
#include <QDir>
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <cstdio>
#include <cstdlib>

namespace Ms {

namespace {

QString kindToString(EisGoldenKind k)
{
    switch (k) {
    case EisGoldenKind::CdcParse:
        return QStringLiteral("cdc_parse");
    case EisGoldenKind::GraphRoundtrip:
        return QStringLiteral("graph_roundtrip");
    case EisGoldenKind::ValidateCdc:
        return QStringLiteral("validate_cdc");
    case EisGoldenKind::CdcProbe:
        return QStringLiteral("cdc_probe");
    case EisGoldenKind::All:
        return {};
    }
    return {};
}

bool kindMatches(const QString &kind, EisGoldenKind filter)
{
    if (filter == EisGoldenKind::All)
        return kind == QLatin1String("cdc_parse") || kind == QLatin1String("cdc_parse_file")
               || kind == QLatin1String("graph_roundtrip")
               || kind == QLatin1String("validate_cdc")
               || kind == QLatin1String("cdc_probe");
    if (kind == kindToString(filter))
        return true;
    if (filter == EisGoldenKind::CdcParse && kind == QLatin1String("cdc_parse_file"))
        return true;
    return false;
}

int runCdcParseCase(const QJsonObject &o)
{
    const QString id = o.value(QStringLiteral("id")).toString();
    QString input;
    if (o.value(QStringLiteral("kind")).toString() == QLatin1String("cdc_parse_file")) {
        const QString rel = o.value(QStringLiteral("file")).toString();
        const QString root = o.value(QStringLiteral("_repo_root")).toString();
        QFile f(QDir(root).filePath(QStringLiteral("golden/") + rel));
        if (!f.open(QIODevice::ReadOnly)) {
            std::fprintf(stderr, "[%s] cannot open %s\n", id.toUtf8().constData(),
                         rel.toUtf8().constData());
            return 1;
        }
        input = QString::fromUtf8(f.readAll()).trimmed();
    } else {
        input = o.value(QStringLiteral("input")).toString();
    }

    const bool expectFail = o.value(QStringLiteral("expect_parse_fail")).toBool(false);
    const bool expectEmpty = o.value(QStringLiteral("expect_empty_ast")).toBool(false);
    const QString expectBasic = o.value(QStringLiteral("expect_basic")).toString();
    const QString expectContains = o.value(QStringLiteral("expect_basic_contains")).toString();

    QString err;
    const EisCdcAst ast = parseCdcAstTree(input, &err);
    const bool parsed = err.isEmpty() && (expectEmpty || !ast.children.isEmpty() || !ast.element.isEmpty());

    if (expectFail) {
        if (parsed && !expectEmpty) {
            std::fprintf(stderr, "[%s] expected parse FAIL for %s\n", id.toUtf8().constData(),
                         input.toUtf8().constData());
            return 1;
        }
        std::fprintf(stderr, "[%s] OK fail\n", id.toUtf8().constData());
        return 0;
    }

    if (!parsed) {
        std::fprintf(stderr, "[%s] parse failed: %s err=%s\n", id.toUtf8().constData(),
                     input.toUtf8().constData(), err.toUtf8().constData());
        return 1;
    }

    if (!expectBasic.isEmpty()) {
        const QString basic = astToBasicCdc(ast);
        if (basic != expectBasic) {
            std::fprintf(stderr, "[%s] basic expected %s got %s\n", id.toUtf8().constData(),
                         expectBasic.toUtf8().constData(), basic.toUtf8().constData());
            return 1;
        }
    }
    if (!expectContains.isEmpty()) {
        const QString basic = astToBasicCdc(ast);
        if (!basic.contains(expectContains)) {
            std::fprintf(stderr, "[%s] basic %s expected contains %s\n", id.toUtf8().constData(),
                         basic.toUtf8().constData(), expectContains.toUtf8().constData());
            return 1;
        }
    }

    std::fprintf(stderr, "[%s] OK parse\n", id.toUtf8().constData());
    return 0;
}

int runGraphRoundtripCase(const QJsonObject &o)
{
    const QString id = o.value(QStringLiteral("id")).toString();
    const QString input = o.value(QStringLiteral("input")).toString();
    const bool expectValid = o.value(QStringLiteral("expect_valid")).toBool(true);
    const QString expectBasic = o.value(QStringLiteral("expect_basic")).toString();
    const QString expectContains = o.value(QStringLiteral("expect_basic_contains")).toString();
    const bool rearrange = o.value(QStringLiteral("rearrange")).toBool(false);
    const QString afterContains = o.value(QStringLiteral("expect_contains_after_rearrange")).toString();

    EisCircuitGraphCore graph;
    QString err;
    const bool loaded = graph.loadFromCdc(input, &err);

    if (!expectValid) {
        if (loaded && graph.rebuildCdc().valid) {
            std::fprintf(stderr, "[%s] expected invalid graph\n", id.toUtf8().constData());
            return 1;
        }
        std::fprintf(stderr, "[%s] OK invalid\n", id.toUtf8().constData());
        return 0;
    }

    if (!loaded) {
        std::fprintf(stderr, "[%s] load failed: %s\n", id.toUtf8().constData(),
                     err.toUtf8().constData());
        return 1;
    }

    auto rebuilt = graph.rebuildCdc();
    if (!rebuilt.valid) {
        std::fprintf(stderr, "[%s] rebuild invalid: %s\n", id.toUtf8().constData(),
                     rebuilt.statusMessage.toUtf8().constData());
        return 1;
    }

    if (!expectBasic.isEmpty() && rebuilt.basicCdc != expectBasic) {
        std::fprintf(stderr, "[%s] expected basic %s got %s\n", id.toUtf8().constData(),
                     expectBasic.toUtf8().constData(), rebuilt.basicCdc.toUtf8().constData());
        return 1;
    }
    if (!expectContains.isEmpty() && !rebuilt.basicCdc.contains(expectContains)) {
        std::fprintf(stderr, "[%s] cdc=%s expected contains %s\n", id.toUtf8().constData(),
                     rebuilt.basicCdc.toUtf8().constData(), expectContains.toUtf8().constData());
        return 1;
    }

    if (rearrange) {
        graph.rearrangeFromBasicCdc(rebuilt.basicCdc);
        rebuilt = graph.rebuildCdc();
        if (!rebuilt.valid) {
            std::fprintf(stderr, "[%s] rearrange rebuild invalid\n", id.toUtf8().constData());
            return 1;
        }
        if (!afterContains.isEmpty() && !rebuilt.basicCdc.contains(afterContains)) {
            std::fprintf(stderr, "[%s] after rearrange %s expected %s\n", id.toUtf8().constData(),
                         rebuilt.basicCdc.toUtf8().constData(), afterContains.toUtf8().constData());
            return 1;
        }
    }

    if (o.value(QStringLiteral("double_roundtrip")).toBool(false)) {
        const QString cdc1 = rebuilt.basicCdc;
        EisCircuitGraphCore g2;
        if (!g2.loadFromCdc(cdc1) || !g2.rebuildCdc().valid) {
            std::fprintf(stderr, "[%s] double roundtrip load failed\n", id.toUtf8().constData());
            return 1;
        }
        const QString cdc2 = g2.rebuildCdc().basicCdc;
        if (cdc1 != cdc2) {
            std::fprintf(stderr, "[%s] drift %s -> %s\n", id.toUtf8().constData(),
                         cdc1.toUtf8().constData(), cdc2.toUtf8().constData());
            return 1;
        }
    }

    std::fprintf(stderr, "[%s] OK graph %s\n", id.toUtf8().constData(),
                 rebuilt.basicCdc.toUtf8().constData());
    return 0;
}

int runValidateCase(const QJsonObject &o)
{
    const QString id = o.value(QStringLiteral("id")).toString();
    const QString input = o.value(QStringLiteral("input")).toString();
    const bool expectValid = o.value(QStringLiteral("expect_valid")).toBool(true);

    QString err;
    EisCircuitValidatorOptions opt;
    opt.probeImpedance = o.value(QStringLiteral("probe")).toBool(true);
    const bool ok = EisCircuitValidator::validate(input, &err, opt);
    if (ok != expectValid) {
        std::fprintf(stderr, "[%s] validate %s expected %d err=%s\n", id.toUtf8().constData(),
                     input.toUtf8().constData(), expectValid ? 1 : 0, err.toUtf8().constData());
        return 1;
    }
    std::fprintf(stderr, "[%s] OK validate\n", id.toUtf8().constData());
    return 0;
}

int runCase(const QJsonObject &o, EisGoldenKind filter)
{
    const QString kind = o.value(QStringLiteral("kind")).toString();
    if (!kindMatches(kind, filter))
        return 0;

    if (kind == QLatin1String("cdc_parse") || kind == QLatin1String("cdc_parse_file"))
        return runCdcParseCase(o);
    if (kind == QLatin1String("graph_roundtrip"))
        return runGraphRoundtripCase(o);
    if (kind == QLatin1String("validate_cdc") || kind == QLatin1String("cdc_probe"))
        return runValidateCase(o);
    return 0;
}

} // namespace

QString resolveEisGoldenRepoRoot()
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

int runEisGoldenManifest(const QString &repoRoot, EisGoldenKind filter)
{
    const QString manifestPath = QDir(repoRoot).filePath(QStringLiteral("golden/manifest.json"));
    QFile mf(manifestPath);
    if (!mf.open(QIODevice::ReadOnly)) {
        std::fprintf(stderr, "[golden] missing manifest: %s\n", manifestPath.toUtf8().constData());
        return 1;
    }

    const QJsonObject root = QJsonDocument::fromJson(mf.readAll()).object();
    const QString casesRel = root.value(QStringLiteral("cases")).toString(QStringLiteral("cdc/cases.json"));
    const QString casesPath = QDir(repoRoot).filePath(QStringLiteral("golden/") + casesRel);

    QFile cf(casesPath);
    if (!cf.open(QIODevice::ReadOnly)) {
        std::fprintf(stderr, "[golden] missing cases: %s\n", casesPath.toUtf8().constData());
        return 1;
    }

    const QJsonArray cases = QJsonDocument::fromJson(cf.readAll()).array();
    int failures = 0;
    for (const QJsonValue &v : cases) {
        QJsonObject o = v.toObject();
        o.insert(QStringLiteral("_repo_root"), repoRoot);
        failures += runCase(o, filter);
    }
    return failures;
}

} // namespace Ms
