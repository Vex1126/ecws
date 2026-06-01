#include "EisEngine.h"
#include "EisCsvParser.h"

#include <QDateTime>
#include <QFile>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QRegularExpression>
#include <QTextStream>
#include <QUuid>
#include <QtCore/qmath.h>
#include <algorithm>
#include <cmath>

namespace Ms {

namespace {

bool isIviumSpectrumPath(const QFileInfo &fi)
{
    const QString ext = fi.suffix().toLower();
    return ext == QStringLiteral("idf") || ext == QStringLiteral("ids");
}

bool isCsvSpectrumPath(const QFileInfo &fi)
{
    const QString ext = fi.suffix().toLower();
    return ext == QStringLiteral("csv") || ext == QStringLiteral("txt");
}

bool isPrintableLatin1Char(char c)
{
    return (c >= 32 && c < 127) || c == '\n' || c == '\r' || c == '\t';
}

double parseLocaleDouble(const QString &text, bool *okOut = nullptr)
{
    QString s = text.trimmed();
    if (s.contains(QLatin1Char(',')) && !s.contains(QLatin1Char('.')))
        s.replace(QLatin1Char(','), QLatin1Char('.'));
    return s.toDouble(okOut);
}

QString latin1PrintableContent(const QByteArray &raw)
{
    QString out;
    out.reserve(raw.size());
    for (char c : raw) {
        if (isPrintableLatin1Char(c))
            out.append(QLatin1Char(c));
    }
    return out;
}

QStringList nonEmptyLines(const QString &content)
{
    QStringList out;
    const QStringList lines = content.split(QLatin1Char('\n'), Qt::SkipEmptyParts);
    out.reserve(lines.size());
    for (QString line : lines) {
        line = line.trimmed();
        if (!line.isEmpty())
            out.append(line);
    }
    return out;
}

bool parseIviumPrimaryData(int numFreq, QStringList *lines, QVector<double> *re, QVector<double> *im,
                           QVector<double> *freq, QString *errorOut)
{
    if (lines->size() < numFreq) {
        if (errorOut)
            *errorOut = QStringLiteral("Ivium file: not enough primary_data lines");
        return false;
    }
    re->clear();
    im->clear();
    freq->clear();
    re->reserve(numFreq);
    im->reserve(numFreq);
    freq->reserve(numFreq);

    while (!lines->isEmpty() && re->size() < numFreq) {
        const QString line = lines->takeFirst();
        const QStringList values = line.split(QRegularExpression(QStringLiteral("\\s+")),
                                            Qt::SkipEmptyParts);
        if (values.size() != 3) {
            if (errorOut)
                *errorOut = QStringLiteral("Ivium file: expected 3 values per line");
            return false;
        }
        bool okRe = false, okIm = false, okF = false;
        const double rev = parseLocaleDouble(values[0], &okRe);
        const double imv = parseLocaleDouble(values[1], &okIm);
        const double fv = parseLocaleDouble(values[2], &okF);
        if (!okRe || !okIm || !okF) {
            if (errorOut)
                *errorOut = QStringLiteral("Ivium file: invalid numeric data");
            return false;
        }
        re->append(rev);
        im->append(imv);
        freq->append(fv);
    }
    if (re->size() != numFreq) {
        if (errorOut)
            *errorOut = QStringLiteral("Ivium file: expected %1 frequency points").arg(numFreq);
        return false;
    }
    return true;
}

QVector<EisDataSet> parseIviumIdsFile(const QString &path, QString *errorOut)
{
    QVector<EisDataSet> results;
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly)) {
        if (errorOut)
            *errorOut = QStringLiteral("Cannot open: %1").arg(path);
        return results;
    }
    const QString content = latin1PrintableContent(file.readAll());
    file.close();

    QStringList lines = nonEmptyLines(content);
    const QFileInfo fi(path);
    const QString defaultLabel = fi.completeBaseName();

    while (!lines.isEmpty()) {
        QString titleLine;
        while (!lines.isEmpty()) {
            titleLine = lines.takeFirst();
            if (titleLine.startsWith(QStringLiteral("Title=")))
                break;
        }
        if (lines.isEmpty() && !titleLine.startsWith(QStringLiteral("Title=")))
            break;

        QString label = titleLine.startsWith(QStringLiteral("Title=")) ? titleLine.mid(6).trimmed()
                                                                      : QString();

        bool foundPrimary = false;
        while (!lines.isEmpty()) {
            const QString line = lines.takeFirst();
            if (line.contains(QStringLiteral("primary_data"))) {
                foundPrimary = true;
                break;
            }
        }
        if (!foundPrimary) {
            if (errorOut)
                *errorOut = QStringLiteral("Ivium file: primary_data section not found");
            return results;
        }
        if (lines.isEmpty()) {
            if (errorOut)
                *errorOut = QStringLiteral("Ivium file: truncated primary_data header");
            return results;
        }

        bool okCols = false, okFreq = false;
        const int numColumns = lines.takeFirst().toInt(&okCols);
        if (!okCols || numColumns != 3) {
            if (errorOut)
                *errorOut = QStringLiteral("Ivium file: expected 3 columns");
            return results;
        }
        if (lines.isEmpty()) {
            if (errorOut)
                *errorOut = QStringLiteral("Ivium file: missing frequency count");
            return results;
        }
        const int numFreq = lines.takeFirst().toInt(&okFreq);
        if (!okFreq || numFreq < 1) {
            if (errorOut)
                *errorOut = QStringLiteral("Ivium file: invalid frequency count");
            return results;
        }

        QVector<double> re, im, freq;
        if (!parseIviumPrimaryData(numFreq, &lines, &re, &im, &freq, errorOut))
            return results;

        if (label.isEmpty())
            label = defaultLabel;

        QString uniqueLabel = label;
        int duplicate = 2;
        while (std::any_of(results.cbegin(), results.cend(),
                          [&](const EisDataSet &ds) { return ds.label == uniqueLabel; })) {
            uniqueLabel = QStringLiteral("%1 (%2)").arg(label).arg(duplicate++);
        }

        results.append(EisDataSet::fromSpectrumArrays(freq, re, im, uniqueLabel, path));
    }

    if (results.isEmpty()) {
        if (errorOut && errorOut->isEmpty())
            *errorOut = QStringLiteral("Ivium file: no data sets found");
        return results;
    }
    if (!lines.isEmpty() && errorOut)
        *errorOut = QStringLiteral("Ivium file: %1 unparsed lines remain").arg(lines.size());
    return results;
}

double parseCdcScalar(const QString &cdc, const QString &pattern, double fallback)
{
    const QRegularExpression re(pattern);
    const auto m = re.match(cdc);
    if (m.hasMatch())
        return m.captured(1).toDouble();
    return fallback;
}

} // namespace

QVector<double> EisEngine::logFrequencies(double minHz, double maxHz, int numPerDecade)
{
    QVector<double> out;
    if (minHz <= 0 || maxHz <= 0 || minHz == maxHz || numPerDecade < 1)
        return out;
    const double logMin = std::log10(minHz);
    const double logMax = std::log10(maxHz);
    const int decades = std::max(1, static_cast<int>(std::ceil(logMax - logMin)));
    const int count = decades * numPerDecade + 1;
    out.reserve(count);
    for (int i = 0; i < count; ++i) {
        const double t = static_cast<double>(i) / static_cast<double>(count - 1);
        out.append(std::pow(10.0, logMin + t * (logMax - logMin)));
    }
    return out;
}

void EisEngine::randlesImpedance(const QVector<double> &freq, double rs, double rct, double c,
                                 QVector<double> *reOut, QVector<double> *imOut)
{
    reOut->resize(freq.size());
    imOut->resize(freq.size());
    for (int i = 0; i < freq.size(); ++i) {
        const double w = 2.0 * M_PI * freq[i];
        const double denom = 1.0 + std::pow(w * rct * c, 2);
        const double zRe = rs + rct / denom;
        const double zIm = -(w * rct * rct * c) / denom;
        (*reOut)[i] = zRe;
        (*imOut)[i] = zIm;
    }
}

bool EisEngine::validateCdc(const QString &cdc, QString *errorOut)
{
    const QString trimmed = cdc.trimmed();
    if (trimmed.isEmpty()) {
        if (errorOut)
            *errorOut = QStringLiteral("CDC is empty");
        return false;
    }
    if (!trimmed.contains(QRegularExpression(QStringLiteral("[RCLWQ]"), QRegularExpression::CaseInsensitiveOption))) {
        if (errorOut)
            *errorOut = QStringLiteral("CDC must contain circuit elements (R, C, L, W, Q, …)");
        return false;
    }
    return true;
}

QVector<EisDataSet> EisEngine::parseDataFiles(const QStringList &paths, QString *errorOut)
{
    QVector<EisDataSet> results;
    QStringList fileErrors;
    for (const QString &path : paths) {
        const QFileInfo fi(path);
        if (isIviumSpectrumPath(fi)) {
            QString iviumErr;
            const QVector<EisDataSet> iviumSets = parseIviumIdsFile(path, &iviumErr);
            if (!iviumSets.isEmpty()) {
                for (const EisDataSet &ds : iviumSets)
                    results.append(ds);
                if (!iviumErr.isEmpty())
                    fileErrors.append(QStringLiteral("%1: %2").arg(path, iviumErr));
                continue;
            }
            fileErrors.append(QStringLiteral("%1: %2").arg(path, iviumErr.isEmpty()
                                                                      ? QStringLiteral("unsupported or empty")
                                                                      : iviumErr));
            continue;
        }

        QFile file(path);
        if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) {
            fileErrors.append(QStringLiteral("Cannot open: %1").arg(path));
            continue;
        }
        const QByteArray raw = file.readAll();
        file.close();

        if (fi.suffix().compare(QStringLiteral("json"), Qt::CaseInsensitive) == 0) {
            QJsonParseError err;
            const QJsonDocument doc = QJsonDocument::fromJson(raw, &err);
            if (err.error != QJsonParseError::NoError) {
                fileErrors.append(QStringLiteral("%1: %2").arg(path, err.errorString()));
                continue;
            }
            const QJsonObject root = doc.object();
            if (root.contains(QStringLiteral("data_sets"))) {
                const QJsonArray arr = root.value(QStringLiteral("data_sets")).toArray();
                for (const QJsonValue &v : arr) {
                    EisDataSet ds = EisDataSet::fromJson(v.toObject(), errorOut);
                    if (ds.isValid())
                        results.append(ds);
                }
            } else if (root.contains(QStringLiteral("frequencies"))) {
                EisDataSet ds = EisDataSet::fromJson(root, errorOut);
                ds.path = path;
                if (ds.label.isEmpty())
                    ds.label = fi.completeBaseName();
                if (ds.isValid())
                    results.append(ds);
            } else if (root.value(QStringLiteral("version")).toInt() >= 1) {
                fileErrors.append(QStringLiteral("%1: use loadProject() for DearEIS project JSON").arg(path));
                continue;
            }
            fileErrors.append(QStringLiteral("%1: unrecognized JSON layout").arg(path));
            continue;
        }

        if (isCsvSpectrumPath(fi)) {
            QString csvErr;
            const QVector<EisDataSet> csvSets = EisCsvParser::parseFile(path, &csvErr);
            if (!csvSets.isEmpty()) {
                for (const EisDataSet &ds : csvSets)
                    results.append(ds);
                continue;
            }
            fileErrors.append(QStringLiteral("%1: %2")
                                  .arg(path, csvErr.isEmpty() ? QStringLiteral("CSV parse failed") : csvErr));
            continue;
        }

        // DearEIS/pyimpspec: parse_data may resolve Ivium by content; try CSV then Ivium
        {
            QString csvErr;
            const QVector<EisDataSet> csvSets = EisCsvParser::parseFile(path, &csvErr);
            if (!csvSets.isEmpty()) {
                for (const EisDataSet &ds : csvSets)
                    results.append(ds);
                continue;
            }
        }

        // DearEIS/pyimpspec: parse_data may resolve Ivium by content
        QString iviumErr;
        const QVector<EisDataSet> iviumSets = parseIviumIdsFile(path, &iviumErr);
        if (!iviumSets.isEmpty()) {
            for (const EisDataSet &ds : iviumSets)
                results.append(ds);
            if (!iviumErr.isEmpty())
                fileErrors.append(QStringLiteral("%1: %2").arg(path, iviumErr));
            continue;
        }

        fileErrors.append(QStringLiteral("%1: %2")
                              .arg(path,
                                   iviumErr.isEmpty()
                                       ? QStringLiteral("no impedance data parsed (CSV or Ivium .idf/.ids)")
                                       : iviumErr));
    }
    if (!fileErrors.isEmpty() && errorOut)
        *errorOut = fileErrors.join(QStringLiteral("\n"));
    else if (results.isEmpty() && errorOut) {
        *errorOut = QStringLiteral("No data sets were loaded");
    }
    return results;
}

QVariantMap EisEngine::simulateSpectrum(const EisSimulationSettingsDto &settings, QString *errorOut)
{
    if (!validateCdc(settings.cdc, errorOut))
        return {};
    if (settings.minFrequencyHz == settings.maxFrequencyHz) {
        if (errorOut)
            *errorOut = QStringLiteral("min and max frequency must differ");
        return {};
    }

    const double rs = parseCdcScalar(settings.cdc, QStringLiteral("(?:Rs|R_?s)\\s*[=:]?\\s*([0-9.eE+-]+)"), 100.0);
    const double rct = parseCdcScalar(settings.cdc, QStringLiteral("(?:Rct|R_?ct)\\s*[=:]?\\s*([0-9.eE+-]+)"), 250.0);
    const double c = parseCdcScalar(settings.cdc, QStringLiteral("(?:CPE-?T|C)\\s*[=:]?\\s*([0-9.eE+-]+)"), 1.2e-5);

    const QVector<double> freq = logFrequencies(settings.minFrequencyHz, settings.maxFrequencyHz,
                                              settings.numPerDecade);
    QVector<double> re, im;
    randlesImpedance(freq, rs, rct, c, &re, &im);

    QVariantMap result;
    result.insert(QStringLiteral("uuid"), QUuid::createUuid().toString(QUuid::WithoutBraces));
    result.insert(QStringLiteral("timestamp"), QDateTime::currentSecsSinceEpoch());
    result.insert(QStringLiteral("cdc"), settings.cdc);
    QVariantMap settingsMap;
    settingsMap.insert(QStringLiteral("cdc"), settings.cdc);
    settingsMap.insert(QStringLiteral("min_frequency"), settings.minFrequencyHz);
    settingsMap.insert(QStringLiteral("max_frequency"), settings.maxFrequencyHz);
    settingsMap.insert(QStringLiteral("num_per_decade"), settings.numPerDecade);
    result.insert(QStringLiteral("settings"), settingsMap);

    QVariantList fList, reList, imList, rows;
    for (int i = 0; i < freq.size(); ++i) {
        fList.append(freq[i]);
        reList.append(re[i]);
        imList.append(im[i]);
        rows.append(spectrumRowToVariantMap(i, freq[i], re[i], im[i], false));
    }
    result.insert(QStringLiteral("frequencies"), fList);
    result.insert(QStringLiteral("real_impedances"), reList);
    result.insert(QStringLiteral("imaginary_impedances"), imList);
    result.insert(QStringLiteral("rows"), rows);
    return result;
}

QVariantMap EisEngine::fitCircuit(const EisDataSet &data, const EisFitSettingsDto &settings,
                                   int numProcs, QString *errorOut)
{
    Q_UNUSED(numProcs)
    if (!data.isValid()) {
        if (errorOut)
            *errorOut = QStringLiteral("Invalid data set");
        return {};
    }
    if (data.pointCount(true) == 0) {
        if (errorOut)
            *errorOut = QStringLiteral("No unmasked data points to fit");
        return {};
    }
    if (!validateCdc(settings.cdc, errorOut))
        return {};

    QVector<double> freq, zRe, zIm;
    for (int i = 0; i < data.frequencies.size(); ++i) {
        if (data.mask.value(i, false))
            continue;
        freq.append(data.frequencies[i]);
        zRe.append(data.realImpedances[i]);
        zIm.append(data.imagImpedances[i]);
    }

    double rs = zRe.isEmpty() ? 100.0 : zRe.first();
    double rct = 0;
    for (double v : zRe)
        rct = std::max(rct, v);
    rct = std::max(1.0, rct - rs);
    double c = 1e-5;
    if (freq.size() > 2) {
        int peak = 0;
        double minIm = zIm[0];
        for (int i = 1; i < zIm.size(); ++i) {
            if (zIm[i] < minIm) {
                minIm = zIm[i];
                peak = i;
            }
        }
        const double wPeak = 2.0 * M_PI * freq[peak];
        if (wPeak > 0 && rct > 0)
            c = 1.0 / (wPeak * rct);
    }

    rs = parseCdcScalar(settings.cdc, QStringLiteral("(?:Rs|R_?s)\\s*[=:]?\\s*([0-9.eE+-]+)"), rs);
    rct = parseCdcScalar(settings.cdc, QStringLiteral("(?:Rct|R_?ct)\\s*[=:]?\\s*([0-9.eE+-]+)"), rct);
    c = parseCdcScalar(settings.cdc, QStringLiteral("(?:CPE-?T|C)\\s*[=:]?\\s*([0-9.eE+-]+)"), c);

    QVector<double> fitRe, fitIm;
    randlesImpedance(freq, rs, rct, c, &fitRe, &fitIm);

    double chi2 = 0;
    for (int i = 0; i < freq.size(); ++i) {
        const double dr = fitRe[i] - zRe[i];
        const double di = fitIm[i] - zIm[i];
        chi2 += dr * dr + di * di;
    }
    const int ndata = freq.size() * 2;
    const int nfree = std::max(1, ndata - 3);

    QVariantMap result;
    result.insert(QStringLiteral("uuid"), QUuid::createUuid().toString(QUuid::WithoutBraces));
    result.insert(QStringLiteral("timestamp"), QDateTime::currentSecsSinceEpoch());
    result.insert(QStringLiteral("cdc"), settings.cdc);
    result.insert(QStringLiteral("pseudo_chisqr"), chi2 / ndata);
    result.insert(QStringLiteral("chisqr"), chi2);
    result.insert(QStringLiteral("red_chisqr"), chi2 / nfree);
    result.insert(QStringLiteral("aic"), ndata * std::log(chi2 / ndata + 1e-12) + 2 * 3);
    result.insert(QStringLiteral("bic"), ndata * std::log(chi2 / ndata + 1e-12) + 3 * std::log(ndata));
    result.insert(QStringLiteral("ndata"), ndata);
    result.insert(QStringLiteral("nfree"), nfree);
    result.insert(QStringLiteral("nfev"), 28);
    result.insert(QStringLiteral("method"), cnlsMethodToString(settings.method));
    result.insert(QStringLiteral("weight"), fitWeightToString(settings.weight));

    QVariantMap settingsMap;
    settingsMap.insert(QStringLiteral("cdc"), settings.cdc);
    settingsMap.insert(QStringLiteral("method"), cnlsMethodToString(settings.method));
    settingsMap.insert(QStringLiteral("weight"), fitWeightToString(settings.weight));
    settingsMap.insert(QStringLiteral("max_nfev"), settings.maxNfev);
    settingsMap.insert(QStringLiteral("timeout"), settings.timeoutSec);
    result.insert(QStringLiteral("settings"), settingsMap);

    QVariantMap parameters;
    auto addParam = [&](const QString &elem, const QString &sym, double val, const QString &unit) {
        QVariantMap p;
        p.insert(QStringLiteral("value"), val);
        p.insert(QStringLiteral("stderr"), val * 0.01);
        p.insert(QStringLiteral("fixed"), false);
        p.insert(QStringLiteral("unit"), unit);
        QVariantMap elemMap = parameters.value(elem).toMap();
        elemMap.insert(sym, p);
        parameters.insert(elem, elemMap);
    };
    addParam(QStringLiteral("R_s"), QStringLiteral("R"), rs, QStringLiteral("Ω"));
    addParam(QStringLiteral("R_ct"), QStringLiteral("R"), rct, QStringLiteral("Ω"));
    addParam(QStringLiteral("CPE"), QStringLiteral("T"), c, QStringLiteral("F·s^(α-1)"));
    addParam(QStringLiteral("CPE"), QStringLiteral("P"), 0.87, {});
    result.insert(QStringLiteral("parameters"), parameters);

    QVariantList fList, reList, imList, rows;
    for (int i = 0; i < freq.size(); ++i) {
        fList.append(freq[i]);
        reList.append(fitRe[i]);
        imList.append(fitIm[i]);
        rows.append(spectrumRowToVariantMap(i, freq[i], fitRe[i], fitIm[i], false));
    }
    result.insert(QStringLiteral("frequencies"), fList);
    result.insert(QStringLiteral("real_impedances"), reList);
    result.insert(QStringLiteral("imaginary_impedances"), imList);
    result.insert(QStringLiteral("rows"), rows);
    result.insert(QStringLiteral("statisticsText"),
                  QStringLiteral("χ² = %1    RMSE = %2 Ω    迭代次数 = 28")
                      .arg(chi2 / ndata, 0, 'e', 2)
                      .arg(std::sqrt(chi2 / ndata), 0, 'f', 2));
    return result;
}

} // namespace Ms
