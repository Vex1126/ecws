#include "EisFitSimOutputExporter.h"

#include "EisCdcAst.h"
#include "EisCircuitGraphCore.h"
#include "EisServiceInternal.h"

#include <QDateTime>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QTextStream>

#include <cmath>

namespace Ms {
namespace {

QString basicCdcFromResult(const QVariantMap &fitOrSim)
{
    const QVariantMap settings = fitOrSim.value(QStringLiteral("settings")).toMap();
    QString cdc = settings.value(QStringLiteral("cdc")).toString().trimmed();
    if (cdc.isEmpty())
        cdc = settings.value(QStringLiteral("basic_cdc")).toString().trimmed();
    if (cdc.isEmpty())
        cdc = fitOrSim.value(QStringLiteral("cdc")).toString().trimmed();
    if (cdc.isEmpty())
        return {};
    if (!cdc.startsWith(QLatin1Char('[')))
        cdc = QLatin1Char('[') + cdc + QLatin1Char(']');
    return cdc;
}

QString extendedCdcFromResult(const QVariantMap &fitOrSim)
{
    QString ext = fitOrSim.value(QStringLiteral("extended_cdc")).toString().trimmed();
    if (!ext.isEmpty())
        return ext;
    return fitOrSim.value(QStringLiteral("cdc")).toString().trimmed();
}

QString formatTimestamp(qint64 epochSecs)
{
    if (epochSecs <= 0)
        return {};
    return QDateTime::fromSecsSinceEpoch(epochSecs).toString(QStringLiteral("yyyy-MM-dd hh:mm:ss"));
}

QString csvEscape(const QString &s)
{
    if (s.contains(QLatin1Char(',')) || s.contains(QLatin1Char('"')) || s.contains(QLatin1Char('\n')))
        return QLatin1Char('"') + QString(s).replace(QLatin1Char('"'), QStringLiteral("\"\"")) + QLatin1Char('"');
    return s;
}

QString rowImpedance(const QVariantMap &row)
{
    if (row.contains(QStringLiteral("im")))
        return QString::number(row.value(QStringLiteral("im")).toDouble(), 'g', 6);
    return QString::number(-row.value(QStringLiteral("negIm")).toDouble(), 'g', 6);
}

QString exportCsvDataTable(const QVariantMap &fitOrSim, const QVariantList &dataRows, bool isFit)
{
    QString out;
    QTextStream ts(&out);
    if (isFit) {
        ts << "f (Hz),Re(Z) (ohm) - Data,Im(Z) (ohm) - Data,Re(Z) (ohm) - Fit,Im(Z) (ohm) - Fit\n";
        const QVariantList fitRows = fitOrSim.value(QStringLiteral("marker_rows")).toList();
        const int n = qMin(dataRows.size(), fitRows.size());
        for (int i = 0; i < n; ++i) {
            const QVariantMap d = dataRows.at(i).toMap();
            const QVariantMap f = fitRows.at(i).toMap();
            ts << d.value(QStringLiteral("freq")).toDouble() << ','
               << d.value(QStringLiteral("re")).toDouble() << ','
               << rowImpedance(d) << ','
               << f.value(QStringLiteral("re")).toDouble() << ','
               << rowImpedance(f) << '\n';
        }
    } else {
        ts << "f (Hz),Re(Z) (ohm) - Sim.,Im(Z) (ohm) - Sim.\n";
        const QVariantList simRows = fitOrSim.value(QStringLiteral("marker_rows")).toList();
        for (const QVariant &v : simRows) {
            const QVariantMap row = v.toMap();
            ts << row.value(QStringLiteral("freq")).toDouble() << ','
               << row.value(QStringLiteral("re")).toDouble() << ','
               << rowImpedance(row) << '\n';
        }
    }
    return out;
}

QString exportParametersTable(FitSimOutputKind kind, const QVariantMap &fitOrSim)
{
    const QVariantList rows = EisServiceDetail::parameterRowsFromFitMap(fitOrSim);
    if (rows.isEmpty())
        return QStringLiteral("# No parameters\n");

    if (kind == FitSimOutputKind::CsvParametersTable) {
        QString out;
        QTextStream ts(&out);
        ts << "Element,Parameter,Value,Std. err. (%)\n";
        for (const QVariant &v : rows) {
            const QVariantMap r = v.toMap();
            ts << csvEscape(r.value(QStringLiteral("element")).toString()) << ','
               << csvEscape(r.value(QStringLiteral("parameter")).toString()) << ','
               << r.value(QStringLiteral("value")).toString() << ','
               << csvEscape(r.value(QStringLiteral("error")).toString()) << '\n';
        }
        return out;
    }

    if (kind == FitSimOutputKind::JsonParametersTable) {
        QJsonArray arr;
        for (const QVariant &v : rows) {
            const QVariantMap r = v.toMap();
            QJsonObject o;
            o.insert(QStringLiteral("Element"), r.value(QStringLiteral("element")).toString());
            o.insert(QStringLiteral("Parameter"), r.value(QStringLiteral("parameter")).toString());
            o.insert(QStringLiteral("Value"), r.value(QStringLiteral("value")).toString());
            o.insert(QStringLiteral("Std. err. (%)"), r.value(QStringLiteral("error")).toString());
            arr.append(o);
        }
        return QString::fromUtf8(QJsonDocument(arr).toJson(QJsonDocument::Indented));
    }

    if (kind == FitSimOutputKind::MarkdownParametersTable) {
        QString out = QStringLiteral("| Element | Parameter | Value | Std. err. (%) |\n");
        out += QStringLiteral("| --- | --- | --- | --- |\n");
        for (const QVariant &v : rows) {
            const QVariantMap r = v.toMap();
            out += QStringLiteral("| %1 | %2 | %3 | %4 |\n")
                       .arg(r.value(QStringLiteral("element")).toString(),
                            r.value(QStringLiteral("parameter")).toString(),
                            r.value(QStringLiteral("value")).toString(),
                            r.value(QStringLiteral("error")).toString());
        }
        return out;
    }

    if (kind == FitSimOutputKind::LatexParametersTable) {
        QString out = QStringLiteral("\\begin{tabular}{llll}\n\\hline\n");
        out += QStringLiteral("Element & Parameter & Value & Std. err. (\\%) \\\\\n\\hline\n");
        for (const QVariant &v : rows) {
            const QVariantMap r = v.toMap();
            out += r.value(QStringLiteral("element")).toString() + QStringLiteral(" & ")
                   + r.value(QStringLiteral("parameter")).toString() + QStringLiteral(" & ")
                   + r.value(QStringLiteral("value")).toString() + QStringLiteral(" & ")
                   + r.value(QStringLiteral("error")).toString() + QStringLiteral(" \\\\\n");
        }
        out += QStringLiteral("\\hline\n\\end{tabular}\n");
        return out;
    }
    return {};
}

QString exportStatisticsTable(FitSimOutputKind kind, const QVariantMap &fitOrSim)
{
    struct Row {
        QString label;
        QString value;
    };
    const QList<Row> stats = {
        {QStringLiteral("log chi^2 (pseudo)"),
         QString::number(std::log10(std::max(fitOrSim.value(QStringLiteral("pseudo_chisqr")).toDouble(), 1e-12)),
                         'g', 4)},
        {QStringLiteral("log chi^2"),
         QString::number(std::log10(std::max(fitOrSim.value(QStringLiteral("chisqr")).toDouble(), 1e-12)), 'g',
                         4)},
        {QStringLiteral("log chi^2 (reduced)"),
         QString::number(std::log10(std::max(fitOrSim.value(QStringLiteral("red_chisqr")).toDouble(), 1e-12)),
                         'g', 4)},
        {QStringLiteral("Akaike inf. crit."), fitOrSim.value(QStringLiteral("aic")).toString()},
        {QStringLiteral("Bayesian inf. crit."), fitOrSim.value(QStringLiteral("bic")).toString()},
        {QStringLiteral("Degrees of freedom"), fitOrSim.value(QStringLiteral("nfree")).toString()},
        {QStringLiteral("Number of data points"), fitOrSim.value(QStringLiteral("ndata")).toString()},
        {QStringLiteral("Function evaluations"), fitOrSim.value(QStringLiteral("nfev")).toString()},
        {QStringLiteral("Method"), fitOrSim.value(QStringLiteral("method")).toString()},
        {QStringLiteral("Weight"), fitOrSim.value(QStringLiteral("weight")).toString()},
    };

    if (kind == FitSimOutputKind::CsvStatisticsTable) {
        QString out;
        QTextStream ts(&out);
        ts << "Statistic,Value\n";
        for (const Row &r : stats)
            ts << csvEscape(r.label) << ',' << csvEscape(r.value) << '\n';
        return out;
    }
    if (kind == FitSimOutputKind::JsonStatisticsTable) {
        QJsonArray arr;
        for (const Row &r : stats) {
            QJsonObject o;
            o.insert(QStringLiteral("Statistic"), r.label);
            o.insert(QStringLiteral("Value"), r.value);
            arr.append(o);
        }
        return QString::fromUtf8(QJsonDocument(arr).toJson(QJsonDocument::Indented));
    }
    if (kind == FitSimOutputKind::MarkdownStatisticsTable) {
        QString out = QStringLiteral("| Statistic | Value |\n| --- | --- |\n");
        for (const Row &r : stats)
            out += QStringLiteral("| %1 | %2 |\n").arg(r.label, r.value);
        return out;
    }
    if (kind == FitSimOutputKind::LatexStatisticsTable) {
        QString out = QStringLiteral("\\begin{tabular}{ll}\n\\hline\nStatistic & Value \\\\\n\\hline\n");
        for (const Row &r : stats)
            out += r.label + QStringLiteral(" & ") + r.value + QStringLiteral(" \\\\\n");
        out += QStringLiteral("\\hline\n\\end{tabular}\n");
        return out;
    }
    return {};
}

QString astToSympyExpr(const EisCdcAst &node, int &counter)
{
    if (node.kind == EisCdcAstKind::Element) {
        const QString sym = node.element;
        const QString id = sym + QLatin1Char('_') + QString::number(++counter);
        if (sym == QLatin1String("R"))
            return id;
        if (sym == QLatin1String("C"))
            return QStringLiteral("1/(I*2*pi*f*%1)").arg(id);
        if (sym == QLatin1String("L"))
            return QStringLiteral("I*2*pi*f*%1").arg(id);
        if (sym == QLatin1String("Q"))
            return QStringLiteral("1/(%1*(I*2*pi*f)**%2)").arg(id + QStringLiteral("_Y0"), id + QStringLiteral("_n"));
        if (sym == QLatin1String("W"))
            return QStringLiteral("1/sqrt(I*2*pi*f*%1)").arg(id);
        return id;
    }
    if (node.kind == EisCdcAstKind::Series) {
        QStringList parts;
        for (const EisCdcAst &child : node.children)
            parts.append(astToSympyExpr(child, counter));
        return parts.join(QStringLiteral(" + "));
    }
    if (node.kind == EisCdcAstKind::Parallel) {
        QStringList parts;
        for (const EisCdcAst &child : node.children)
            parts.append(QStringLiteral("1/(%1)").arg(astToSympyExpr(child, counter)));
        return QStringLiteral("1/(%1)").arg(parts.join(QStringLiteral(" + ")));
    }
    return QStringLiteral("0");
}

QString exportSympyExpr(const QVariantMap &fitOrSim, bool withValues)
{
    const QString cdc = basicCdcFromResult(fitOrSim);
    QString err;
    const EisCdcAst ast = parseCdcAstTree(cdc, &err);
    if (!err.isEmpty() || (ast.children.isEmpty() && ast.element.isEmpty()))
        return QStringLiteral("# Unable to parse CDC: %1\n").arg(cdc);

    int counter = 0;
    const QString expr = astToSympyExpr(ast, counter);
    if (!withValues)
        return QStringLiteral("Z = %1").arg(expr);

    QStringList lines;
    lines.append(QStringLiteral("expr = sympify(\"%1\")").arg(expr));
    lines.append(QStringLiteral("# Parameter values from fit/simulation:"));
    const QVariantList paramRows = EisServiceDetail::parameterRowsFromFitMap(fitOrSim);
    for (const QVariant &v : paramRows) {
        const QVariantMap r = v.toMap();
        lines.append(QStringLiteral("%1_%2 = %3  # %4")
                         .arg(r.value(QStringLiteral("element")).toString(),
                              r.value(QStringLiteral("parameter")).toString(),
                              r.value(QStringLiteral("value")).toString(),
                              r.value(QStringLiteral("parameter")).toString()));
    }
    return lines.join(QLatin1Char('\n'));
}

QString exportLatexExpr(const QVariantMap &fitOrSim)
{
    const QString sympy = exportSympyExpr(fitOrSim, false);
    return QStringLiteral("$Z = %1$").arg(sympy.mid(sympy.indexOf('=') + 2).replace(QLatin1String("*"),
                                                                                    QStringLiteral(" \\cdot ")));
}

QString circuitLayoutToSvg(const QVariantMap &layout, bool hideLabels)
{
    const QVariantList nodes = layout.value(QStringLiteral("nodes")).toList();
    const QVariantList edges = layout.value(QStringLiteral("edges")).toList();
    if (nodes.isEmpty())
        return QStringLiteral("<!-- empty circuit -->\n");

    qreal maxX = 0;
    qreal maxY = 0;
    for (const QVariant &v : nodes) {
        const QVariantMap n = v.toMap();
        maxX = qMax(maxX, n.value(QStringLiteral("x")).toReal() + 80);
        maxY = qMax(maxY, n.value(QStringLiteral("y")).toReal() + 40);
    }

    QString out;
    QTextStream ts(&out);
    ts << QStringLiteral("<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"%1\" height=\"%2\">\n")
              .arg(int(maxX + 20))
              .arg(int(maxY + 20));
    ts << QStringLiteral("<rect width=\"100%\" height=\"100%\" fill=\"white\"/>\n");

    for (const QVariant &ev : edges) {
        const QVariantMap e = ev.toMap();
        const int fromId = e.value(QStringLiteral("from")).toInt();
        const int toId = e.value(QStringLiteral("to")).toInt();
        QVariantMap fromN, toN;
        for (const QVariant &nv : nodes) {
            const QVariantMap n = nv.toMap();
            if (n.value(QStringLiteral("id")).toInt() == fromId)
                fromN = n;
            if (n.value(QStringLiteral("id")).toInt() == toId)
                toN = n;
        }
        if (fromN.isEmpty() || toN.isEmpty())
            continue;
        const qreal x1 = fromN.value(QStringLiteral("x")).toReal() + 50;
        const qreal y1 = fromN.value(QStringLiteral("y")).toReal() + 22;
        const qreal x2 = toN.value(QStringLiteral("x")).toReal();
        const qreal y2 = toN.value(QStringLiteral("y")).toReal() + 22;
        ts << QStringLiteral("<line x1=\"%1\" y1=\"%2\" x2=\"%3\" y2=\"%4\" stroke=\"#64748B\" stroke-width=\"1.5\"/>\n")
                  .arg(x1)
                  .arg(y1)
                  .arg(x2)
                  .arg(y2);
    }

    for (const QVariant &nv : nodes) {
        const QVariantMap n = nv.toMap();
        const QString kind = n.value(QStringLiteral("kind")).toString();
        if (kind == QLatin1String("dummy"))
            continue;
        const qreal x = n.value(QStringLiteral("x")).toReal();
        const qreal y = n.value(QStringLiteral("y")).toReal();
        const QString label = n.value(QStringLiteral("label")).toString();
        ts << QStringLiteral(
                  "<rect x=\"%1\" y=\"%2\" width=\"50\" height=\"30\" rx=\"4\" fill=\"#F8FAFC\" stroke=\"#CBD5E1\"/>\n")
                  .arg(x)
                  .arg(y);
        if (!hideLabels && !label.isEmpty()) {
            ts << QStringLiteral(
                      "<text x=\"%1\" y=\"%2\" font-family=\"sans-serif\" font-size=\"10\" text-anchor=\"middle\" "
                      "fill=\"#1F2937\">%3</text>\n")
                      .arg(x + 25)
                      .arg(y + 18)
                      .arg(label.toHtmlEscaped());
        }
    }
    ts << QStringLiteral("</svg>\n");
    return out;
}

QString exportLatexDiagram(const QVariantMap &fitOrSim)
{
    const QString cdc = basicCdcFromResult(fitOrSim);
    return QStringLiteral("\\texttt{%1}").arg(cdc.toHtmlEscaped());
}

} // namespace

QString fitSimOutputLabel(FitSimOutputKind kind)
{
    switch (kind) {
    case FitSimOutputKind::CdcBasic:
        return QStringLiteral("CDC - basic");
    case FitSimOutputKind::CdcExtended:
        return QStringLiteral("CDC - extended");
    case FitSimOutputKind::CsvDataTable:
        return QStringLiteral("CSV - impedance table");
    case FitSimOutputKind::CsvParametersTable:
        return QStringLiteral("CSV - parameters table");
    case FitSimOutputKind::CsvStatisticsTable:
        return QStringLiteral("CSV - statistics table");
    case FitSimOutputKind::JsonParametersTable:
        return QStringLiteral("JSON - parameters table");
    case FitSimOutputKind::JsonStatisticsTable:
        return QStringLiteral("JSON - statistics table");
    case FitSimOutputKind::LatexDiagram:
        return QStringLiteral("LaTeX - circuit diagram");
    case FitSimOutputKind::LatexExpr:
        return QStringLiteral("LaTeX - expression");
    case FitSimOutputKind::LatexParametersTable:
        return QStringLiteral("LaTeX - parameters table");
    case FitSimOutputKind::LatexStatisticsTable:
        return QStringLiteral("LaTeX - statistics table");
    case FitSimOutputKind::MarkdownParametersTable:
        return QStringLiteral("Markdown - parameters table");
    case FitSimOutputKind::MarkdownStatisticsTable:
        return QStringLiteral("Markdown - statistics table");
    case FitSimOutputKind::SvgDiagram:
        return QStringLiteral("SVG - circuit diagram");
    case FitSimOutputKind::SvgDiagramNoLabels:
        return QStringLiteral("SVG - circuit diagram without any labels");
    case FitSimOutputKind::SympyExpr:
        return QStringLiteral("SymPy - expression");
    case FitSimOutputKind::SympyExprValues:
        return QStringLiteral("SymPy - expression and values");
    }
    return {};
}

QStringList fitSimOutputLabels(bool includeStatistics)
{
    QStringList out;
    const auto appendIf = [&](FitSimOutputKind kind) {
        if (!includeStatistics) {
            const QString label = fitSimOutputLabel(kind);
            if (label.contains(QStringLiteral("statistics"), Qt::CaseInsensitive))
                return;
        }
        out.append(fitSimOutputLabel(kind));
    };
    appendIf(FitSimOutputKind::CdcBasic);
    appendIf(FitSimOutputKind::CdcExtended);
    appendIf(FitSimOutputKind::CsvDataTable);
    appendIf(FitSimOutputKind::CsvParametersTable);
    appendIf(FitSimOutputKind::CsvStatisticsTable);
    appendIf(FitSimOutputKind::JsonParametersTable);
    appendIf(FitSimOutputKind::JsonStatisticsTable);
    appendIf(FitSimOutputKind::LatexDiagram);
    appendIf(FitSimOutputKind::LatexExpr);
    appendIf(FitSimOutputKind::LatexParametersTable);
    appendIf(FitSimOutputKind::LatexStatisticsTable);
    appendIf(FitSimOutputKind::MarkdownParametersTable);
    appendIf(FitSimOutputKind::MarkdownStatisticsTable);
    appendIf(FitSimOutputKind::SvgDiagram);
    appendIf(FitSimOutputKind::SvgDiagramNoLabels);
    appendIf(FitSimOutputKind::SympyExpr);
    appendIf(FitSimOutputKind::SympyExprValues);
    return out;
}

FitSimOutputKind fitSimOutputKindFromIndex(int index, bool includeStatistics)
{
    const QStringList labels = fitSimOutputLabels(includeStatistics);
    if (index < 0 || index >= labels.size())
        return FitSimOutputKind::CdcBasic;
    const QString want = labels.at(index);
    for (int k = 0; k <= static_cast<int>(FitSimOutputKind::SympyExprValues); ++k) {
        const auto kind = static_cast<FitSimOutputKind>(k);
        if (fitSimOutputLabel(kind) == want)
            return kind;
    }
    return FitSimOutputKind::CdcBasic;
}

QString exportFitSimOutput(FitSimOutputKind kind, const QVariantMap &fitOrSim,
                             const QVariantList &dataRows, bool isFitResult)
{
    if (fitOrSim.isEmpty())
        return QStringLiteral("# No active result\n");

    switch (kind) {
    case FitSimOutputKind::CdcBasic:
        return basicCdcFromResult(fitOrSim);
    case FitSimOutputKind::CdcExtended:
        return extendedCdcFromResult(fitOrSim);
    case FitSimOutputKind::CsvDataTable:
        return exportCsvDataTable(fitOrSim, dataRows, isFitResult);
    case FitSimOutputKind::CsvParametersTable:
        return exportParametersTable(kind, fitOrSim);
    case FitSimOutputKind::JsonParametersTable:
        return exportParametersTable(kind, fitOrSim);
    case FitSimOutputKind::LatexParametersTable:
        return exportParametersTable(kind, fitOrSim);
    case FitSimOutputKind::MarkdownParametersTable:
        return exportParametersTable(kind, fitOrSim);
    case FitSimOutputKind::CsvStatisticsTable:
        return isFitResult ? exportStatisticsTable(kind, fitOrSim) : QStringLiteral("# N/A for simulation\n");
    case FitSimOutputKind::JsonStatisticsTable:
        return isFitResult ? exportStatisticsTable(kind, fitOrSim) : QStringLiteral("# N/A for simulation\n");
    case FitSimOutputKind::LatexStatisticsTable:
        return isFitResult ? exportStatisticsTable(kind, fitOrSim) : QStringLiteral("# N/A for simulation\n");
    case FitSimOutputKind::MarkdownStatisticsTable:
        return isFitResult ? exportStatisticsTable(kind, fitOrSim) : QStringLiteral("# N/A for simulation\n");
    case FitSimOutputKind::LatexDiagram:
        return exportLatexDiagram(fitOrSim);
    case FitSimOutputKind::LatexExpr:
        return exportLatexExpr(fitOrSim);
    case FitSimOutputKind::SympyExpr:
        return exportSympyExpr(fitOrSim, false);
    case FitSimOutputKind::SympyExprValues:
        return exportSympyExpr(fitOrSim, true);
    case FitSimOutputKind::SvgDiagram:
    case FitSimOutputKind::SvgDiagramNoLabels: {
        const QString cdc = basicCdcFromResult(fitOrSim);
        QString err;
        const QVariantMap layout = EisCircuitGraphCore::previewLayoutFromCdc(cdc, &err);
        return circuitLayoutToSvg(layout, kind == FitSimOutputKind::SvgDiagramNoLabels);
    }
    }
    return {};
}

} // namespace Ms
