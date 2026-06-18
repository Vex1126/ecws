#include "DataProcessingService.h"

#include <algorithm>
#include <cmath>

namespace Ms {
namespace {

QVariantMap file(const QString &id, int ns, const QString &name, const QString &ext,
                 const QString &methodId, const QString &methodName)
{
    return {{QStringLiteral("id"), id}, {QStringLiteral("ns"), ns}, {QStringLiteral("name"), name},
            {QStringLiteral("ext"), ext}, {QStringLiteral("methodId"), methodId},
            {QStringLiteral("methodName"), methodName}};
}

QVariantMap project(const QString &id, const QString &name, const QString &createdAt,
                    const QVariantList &files)
{
    return {{QStringLiteral("id"), id}, {QStringLiteral("name"), name},
            {QStringLiteral("createdAt"), createdAt}, {QStringLiteral("files"), files}};
}

double gauss(double x, double c, double s)
{
    return std::exp(-std::pow(x - c, 2.0) / (2.0 * s * s));
}

double rnd(int seed, int i)
{
    const double v = std::sin(seed * 12.9898 + i * 78.233) * 43758.5453;
    return std::fmod(std::fmod(v, 1.0) + 1.0, 1.0);
}

QVariantMap point(double x, double y)
{
    return {{QStringLiteral("x"), x}, {QStringLiteral("y"), y}};
}

} // namespace

DataProcessingService::DataProcessingService(QObject *parent)
    : QObject(parent)
{
}

QVariantList DataProcessingService::projects() const
{
    return {
        project(QStringLiteral("proj-1"), QStringLiteral("电化学综合测试"), QStringLiteral("2026-06-15"),
                {file(QStringLiteral("f1"), 0, QStringLiteral("Ns0_开路电位_OCP"), QStringLiteral("lpns"), QStringLiteral("PRE-001"), QStringLiteral("开路电位测量 (OCP)")),
                 file(QStringLiteral("f2"), 1, QStringLiteral("Ns1_iR降补偿"), QStringLiteral("lpns"), QStringLiteral("PRE-002"), QStringLiteral("iR 降补偿")),
                 file(QStringLiteral("f3"), 2, QStringLiteral("Ns2_循环伏安_CV"), QStringLiteral("lpr"), QStringLiteral("SYS-001"), QStringLiteral("循环伏安法 (CV)")),
                 file(QStringLiteral("f4"), 4, QStringLiteral("Ns4_交流阻抗_IMP"), QStringLiteral("lpr"), QStringLiteral("SYS-027"), QStringLiteral("交流阻抗测量 (IMP)"))}),
        project(QStringLiteral("proj-2"), QStringLiteral("安培法检测（i-t）"), QStringLiteral("2026-06-16"),
                {file(QStringLiteral("g1"), 0, QStringLiteral("Ns0_开路电位_OCP"), QStringLiteral("csv"), QStringLiteral("PRE-001"), QStringLiteral("开路电位测量 (OCP)")),
                 file(QStringLiteral("g2"), 2, QStringLiteral("Ns2_电流时间曲线_i-t"), QStringLiteral("csv"), QStringLiteral("SYS-016"), QStringLiteral("电流 - 时间曲线 (i-t)"))}),
        project(QStringLiteral("proj-3"), QStringLiteral("CV-EIS 腐蚀评估组合"), QStringLiteral("2026-06-12"),
                {file(QStringLiteral("h1"), 0, QStringLiteral("Ns0_开路电位_OCP"), QStringLiteral("txt"), QStringLiteral("PRE-001"), QStringLiteral("开路电位测量 (OCP)")),
                 file(QStringLiteral("h2"), 1, QStringLiteral("Ns1_Tafel图_TAFEL"), QStringLiteral("lpr"), QStringLiteral("SYS-003"), QStringLiteral("Tafel 图 (TAFEL)")),
                 file(QStringLiteral("h3"), 2, QStringLiteral("Ns2_交流阻抗_IMP"), QStringLiteral("lpr"), QStringLiteral("SYS-027"), QStringLiteral("交流阻抗测量 (IMP)")),
                 file(QStringLiteral("h4"), 4, QStringLiteral("Ns4_线性扫描_LSV"), QStringLiteral("lpns"), QStringLiteral("SYS-002"), QStringLiteral("线性扫描伏安法 (LSV)"))})};
}

QVariantList DataProcessingService::allFiles() const
{
    QVariantList out;
    for (const QVariant &projectValue : projects()) {
        const QVariantList files = projectValue.toMap().value(QStringLiteral("files")).toList();
        for (const QVariant &fileValue : files)
            out.append(fileValue);
    }
    return out;
}

QVariant DataProcessingService::fileById(const QString &fileId) const
{
    for (const QVariant &fileValue : allFiles()) {
        const QVariantMap f = fileValue.toMap();
        if (f.value(QStringLiteral("id")).toString() == fileId)
            return f;
    }
    return {};
}

QString DataProcessingService::extensionColor(const QString &ext) const
{
    if (ext == QLatin1String("csv"))
        return QStringLiteral("#00B42A");
    if (ext == QLatin1String("txt"))
        return QStringLiteral("#86909C");
    if (ext == QLatin1String("lpns"))
        return QStringLiteral("#722ED1");
    return QStringLiteral("#165DFF");
}

QVariantMap DataProcessingService::plotMeta(const QString &methodId) const
{
    if (methodId == QLatin1String("SYS-001") || methodId == QLatin1String("SYS-002"))
        return {{QStringLiteral("type"), QStringLiteral("IE")}, {QStringLiteral("xLabel"), QStringLiteral("电位 E / V")}, {QStringLiteral("yLabel"), QStringLiteral("电流 I / μA")}};
    if (methodId == QLatin1String("SYS-003"))
        return {{QStringLiteral("type"), QStringLiteral("Tafel")}, {QStringLiteral("xLabel"), QStringLiteral("电位 E / V")}, {QStringLiteral("yLabel"), QStringLiteral("log |I / A|")}};
    if (methodId == QLatin1String("SYS-016"))
        return {{QStringLiteral("type"), QStringLiteral("It")}, {QStringLiteral("xLabel"), QStringLiteral("时间 t / s")}, {QStringLiteral("yLabel"), QStringLiteral("电流 I / μA")}};
    if (methodId == QLatin1String("SYS-027"))
        return {{QStringLiteral("type"), QStringLiteral("Nyquist")}, {QStringLiteral("xLabel"), QStringLiteral("Z' / Ω")}, {QStringLiteral("yLabel"), QStringLiteral("−Z'' / Ω")}};
    return {{QStringLiteral("type"), QStringLiteral("Et")}, {QStringLiteral("xLabel"), QStringLiteral("时间 t / s")}, {QStringLiteral("yLabel"), QStringLiteral("电位 E / V")}};
}

QVariantList DataProcessingService::rows(const QList<QPair<QString, QString>> &items) const
{
    QVariantList out;
    for (const auto &item : items)
        out.append(QVariantMap{{QStringLiteral("label"), item.first}, {QStringLiteral("value"), item.second}});
    return out;
}

QVariantMap DataProcessingService::buildDataset(const QVariantMap &fileMap) const
{
    const QVariantMap meta = plotMeta(fileMap.value(QStringLiteral("methodId")).toString());
    const QString type = meta.value(QStringLiteral("type")).toString();
    const QString fileId = fileMap.value(QStringLiteral("id")).toString();
    int seed = 0;
    for (const QChar ch : fileId)
        seed += ch.unicode();
    QVariantList points;
    QList<QPair<QString, QString>> params;
    QList<QPair<QString, QString>> results;

    if (type == QLatin1String("IE")) {
        const double ei = -0.2;
        const double ev1 = 0.6;
        for (int k = 0; k <= 80; ++k) {
            const double e = ei + (ev1 - ei) * (k / 80.0);
            points.append(point(e, 7 + 85 * gauss(e, 0.27, 0.07) + (rnd(seed, k) - 0.5) * 3));
        }
        for (int k = 1; k <= 80; ++k) {
            const double e = ev1 + (ei - ev1) * (k / 80.0);
            points.append(point(e, -7 - 78 * gauss(e, 0.12, 0.07) + (rnd(seed, k + 99) - 0.5) * 3));
        }
        params = {{QStringLiteral("扫描速率"), QStringLiteral("50 mV/s")}, {QStringLiteral("起始电位"), QStringLiteral("−0.20 V")}, {QStringLiteral("上限电位"), QStringLiteral("0.60 V")}, {QStringLiteral("段数"), QStringLiteral("2")}};
        results = {{QStringLiteral("氧化峰电位 Epa"), QStringLiteral("0.271 V")}, {QStringLiteral("氧化峰电流 Ipa"), QStringLiteral("91.4 μA")}, {QStringLiteral("还原峰电位 Epc"), QStringLiteral("0.121 V")}, {QStringLiteral("还原峰电流 Ipc"), QStringLiteral("−84.6 μA")}};
    } else if (type == QLatin1String("It")) {
        for (int k = 0; k <= 160; ++k) {
            const double t = k * 1.875;
            const double base = 8 * std::exp(-t / 60) + 2.5 + std::min(4.0, std::floor(t / 80)) * 3;
            points.append(point(t, base + (rnd(seed, k) - 0.5) * 0.5));
        }
        params = {{QStringLiteral("恒定电位"), QStringLiteral("0.40 V")}, {QStringLiteral("运行时长"), QStringLiteral("300 s")}, {QStringLiteral("采样间隔"), QStringLiteral("0.1 s")}};
        results = {{QStringLiteral("稳态电流"), QStringLiteral("14.42 μA")}, {QStringLiteral("基线电流"), QStringLiteral("2.51 μA")}, {QStringLiteral("总电荷量 Q"), QStringLiteral("3.21 mC")}};
    } else if (type == QLatin1String("Nyquist")) {
        const double rs = 12;
        const double rct = 180;
        for (int k = 0; k <= 60; ++k) {
            const double w = std::pow(10.0, -1 + 5 * (k / 60.0));
            const double zr = rs + rct / (1 + std::pow(w * rct * 1e-4, 2));
            const double zi = (rct * (w * rct * 1e-4)) / (1 + std::pow(w * rct * 1e-4, 2));
            points.append(point(zr, zi));
        }
        params = {{QStringLiteral("初始电位"), QStringLiteral("0.40 V")}, {QStringLiteral("频率高端"), QStringLiteral("100 kHz")}, {QStringLiteral("频率低端"), QStringLiteral("0.1 Hz")}};
        results = {{QStringLiteral("溶液电阻 Rs"), QStringLiteral("12.3 Ω")}, {QStringLiteral("电荷转移电阻 Rct"), QStringLiteral("178.5 Ω")}, {QStringLiteral("双电层电容 Cdl"), QStringLiteral("24.6 μF")}};
    } else {
        for (int k = 0; k <= 120; ++k) {
            const double t = k;
            const double y = type == QLatin1String("Tafel") ? std::abs((-0.3 + 0.6 * (k / 120.0)) + 0.05) * 8 - 7 : 0.41 - 0.08 * std::exp(-t / 25);
            points.append(point(type == QLatin1String("Tafel") ? -0.3 + 0.6 * (k / 120.0) : t, y + (rnd(seed, k) - 0.5) * 0.004));
        }
        params = {{QStringLiteral("运行时长"), QStringLiteral("120 s")}, {QStringLiteral("采样间隔"), QStringLiteral("1 s")}, {QStringLiteral("稳定判据"), QStringLiteral("1 mV/60s")}};
        results = {{QStringLiteral("稳态开路电位"), QStringLiteral("0.410 V")}, {QStringLiteral("初始电位"), QStringLiteral("0.331 V")}, {QStringLiteral("漂移速率"), QStringLiteral("0.6 mV/min")}};
    }

    return {{QStringLiteral("points"), points}, {QStringLiteral("type"), type},
            {QStringLiteral("xLabel"), meta.value(QStringLiteral("xLabel"))},
            {QStringLiteral("yLabel"), meta.value(QStringLiteral("yLabel"))},
            {QStringLiteral("params"), rows(params)}, {QStringLiteral("results"), rows(results)}};
}

} // namespace Ms
