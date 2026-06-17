#include "EisEngine.h"
#include "EisEngineInternal.h"

#include "EisCsvParser.h"
#include "EisDataSet.h"

#include <QFile>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>

using namespace Ms::EisEngineDetail;


namespace Ms {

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

} // namespace Ms
