#include "EisCdcAst.h"

#include "EisElementRegistry.h"

#include <algorithm>

namespace Ms {

namespace {

void skipExtendedParameterBlock(const QString &s, int *index)
{
    if (*index >= s.size() || s.at(*index) != QLatin1Char('{'))
        return;
    int depth = 0;
    while (*index < s.size()) {
        const QChar c = s.at(*index);
        if (c == QLatin1Char('{'))
            ++depth;
        else if (c == QLatin1Char('}')) {
            --depth;
            if (depth == 0) {
                ++(*index);
                break;
            }
        }
        ++(*index);
    }
}

QStringList knownElementSymbolsByLength()
{
    QStringList list = EisElementRegistry::instance().paletteSymbols();
    const auto ensure = [&](const char *sym) {
        const QString s = QString::fromLatin1(sym);
        if (!list.contains(s))
            list.append(s);
    };
    ensure("RQ");
    ensure("RL");
    std::sort(list.begin(), list.end(),
              [](const QString &a, const QString &b) { return a.size() > b.size(); });
    return list;
}

QString readElementToken(const QString &s, int *index, QString *extendedSuffixOut = nullptr)
{
    if (*index >= s.size() || !s.at(*index).isLetter())
        return {};

    for (const QString &sym : knownElementSymbolsByLength()) {
        if (s.mid(*index, sym.size()) == sym) {
            *index += sym.size();
            if (extendedSuffixOut)
                extendedSuffixOut->clear();
            if (extendedSuffixOut) {
                const int extStart = *index;
                while (*index < s.size() && s.at(*index) == QLatin1Char('{'))
                    skipExtendedParameterBlock(s, index);
                if (*index > extStart)
                    *extendedSuffixOut = s.mid(extStart, *index - extStart);
            } else {
                while (*index < s.size() && s.at(*index) == QLatin1Char('{'))
                    skipExtendedParameterBlock(s, index);
            }
            return sym;
        }
    }
    return {};
}

bool validateAstElements(const EisCdcAst &node, QString *errorOut)
{
    if (node.kind == EisCdcAstKind::Element) {
        if (!isBuiltinElementSymbol(node.element)) {
            if (errorOut)
                *errorOut = QStringLiteral("Unknown element: %1").arg(node.element);
            return false;
        }
        return true;
    }
    for (const EisCdcAst &child : node.children) {
        if (!validateAstElements(child, errorOut))
            return false;
    }
    return true;
}

bool bracketsBalanced(const QString &s)
{
    int square = 0;
    int round = 0;
    for (const QChar c : s) {
        if (c == QLatin1Char('['))
            ++square;
        else if (c == QLatin1Char(']'))
            --square;
        else if (c == QLatin1Char('('))
            ++round;
        else if (c == QLatin1Char(')'))
            --round;
        if (square < 0 || round < 0)
            return false;
    }
    return square == 0 && round == 0;
}

EisCdcAst parseParallel(const QString &s, int *index);
/** Single (…) group; stops at first ')' (no )( parallel continuation). */
EisCdcAst parseOneParallelGroup(const QString &s, int *index);
EisCdcAst parseSeriesBody(const QString &s, int *index);

EisCdcAst parseElementOrGroup(const QString &s, int *index)
{
    if (*index >= s.size())
        return {};

    const QChar c = s.at(*index);
    if (c == QLatin1Char('(')) {
        ++(*index);
        return parseParallel(s, index);
    }
    if (c == QLatin1Char(')'))
        return {};

    QString extendedSuffix;
    const QString token = readElementToken(s, index, &extendedSuffix);
    if (token.isEmpty())
        return {};

    EisCdcAst node;
    node.kind = EisCdcAstKind::Element;
    node.element = token;
    node.extendedSuffix = extendedSuffix;
    return node;
}

void wrapLastParallelChildAsGroup(EisCdcAst &parallel)
{
    if (parallel.children.isEmpty())
        return;
    EisCdcAst &last = parallel.children.last();
    if (last.kind == EisCdcAstKind::Element)
        last = EisCdcAst{EisCdcAstKind::Parallel, {}, {}, {last}};
}

EisCdcAst parseParallel(const QString &s, int *index)
{
    EisCdcAst parallel;
    parallel.kind = EisCdcAstKind::Parallel;

    int guard = 0;
    while (*index < s.size()) {
        if (++guard > 4096)
            break;
        if (s.at(*index) == QLatin1Char(')')) {
            const int next = *index + 1;
            if (next < s.size() && s.at(next) == QLatin1Char('(')) {
                wrapLastParallelChildAsGroup(parallel);
                ++(*index);
                ++(*index);
                continue;
            }
            ++(*index);
            break;
        }
        const int before = *index;
        if (s.at(*index) == QLatin1Char('(')) {
            ++(*index);
            parallel.children.append(parseParallel(s, index));
            if (*index == before)
                ++(*index);
            continue;
        }
        if (s.at(*index) == QLatin1Char('[')) {
            ++(*index);
            parallel.children.append(parseSeriesBody(s, index));
            continue;
        }
        const EisCdcAst child = parseElementOrGroup(s, index);
        if (!child.element.isEmpty())
            parallel.children.append(child);
        else if (child.kind == EisCdcAstKind::Parallel && !child.children.isEmpty())
            parallel.children.append(child);
        else if (child.kind == EisCdcAstKind::Series && !child.children.isEmpty())
            parallel.children.append(child);
        else if (*index == before)
            ++(*index);
    }
    return parallel;
}

EisCdcAst parseOneParallelGroup(const QString &s, int *index)
{
    EisCdcAst parallel;
    parallel.kind = EisCdcAstKind::Parallel;

    int guard = 0;
    while (*index < s.size()) {
        if (++guard > 4096)
            break;
        if (s.at(*index) == QLatin1Char(')')) {
            ++(*index);
            break;
        }
        const int before = *index;
        if (s.at(*index) == QLatin1Char('(')) {
            ++(*index);
            parallel.children.append(parseParallel(s, index));
            if (*index == before)
                ++(*index);
            continue;
        }
        if (s.at(*index) == QLatin1Char('[')) {
            ++(*index);
            parallel.children.append(parseSeriesBody(s, index));
            continue;
        }
        const EisCdcAst child = parseElementOrGroup(s, index);
        if (!child.element.isEmpty())
            parallel.children.append(child);
        else if (child.kind == EisCdcAstKind::Parallel && !child.children.isEmpty())
            parallel.children.append(child);
        else if (child.kind == EisCdcAstKind::Series && !child.children.isEmpty())
            parallel.children.append(child);
        else if (*index == before)
            ++(*index);
    }
    return parallel;
}

EisCdcAst parseSeriesBody(const QString &s, int *index)
{
    EisCdcAst series;
    series.kind = EisCdcAstKind::Series;

    int guard = 0;
    while (*index < s.size()) {
        if (++guard > 4096)
            break;
        const QChar c = s.at(*index);
        if (c == QLatin1Char(']'))
            break;
        const int before = *index;
        if (c == QLatin1Char('[')) {
            ++(*index);
            continue;
        }
        if (c == QLatin1Char('(')) {
            ++(*index);
            // R((RC)(RQ)): nested parallel. R(RQ)(RQ): )( continues series, not one parallel.
            if (*index < s.size() && s.at(*index) == QLatin1Char('(')) {
                series.children.append(parseParallel(s, index));
            } else {
                while (*index < s.size()) {
                    series.children.append(parseOneParallelGroup(s, index));
                    if (*index >= s.size() || s.at(*index) != QLatin1Char('('))
                        break;
                    ++(*index);
                }
            }
            if (*index == before)
                ++(*index);
            continue;
        }
        const EisCdcAst child = parseElementOrGroup(s, index);
        if (!child.element.isEmpty())
            series.children.append(child);
        else if (*index == before)
            ++(*index);
    }
    if (*index < s.size() && s.at(*index) == QLatin1Char(']'))
        ++(*index);

    return series;
}

} // namespace

bool isBuiltinElementSymbol(const QString &symbol)
{
    if (symbol == QLatin1String("RQ") || symbol == QLatin1String("RL"))
        return true;
    return EisElementRegistry::instance().isKnownSymbol(symbol);
}

QString astToBasicCdc(const EisCdcAst &ast)
{
    if (ast.children.isEmpty() && ast.element.isEmpty())
        return QStringLiteral("[]");

    if (ast.kind == EisCdcAstKind::Element)
        return ast.element;

    if (ast.kind == EisCdcAstKind::Series) {
        QString body;
        for (const EisCdcAst &child : ast.children)
            body += astToBasicCdc(child);
        return QLatin1Char('[') + body + QLatin1Char(']');
    }

    QString body;
    for (const EisCdcAst &child : ast.children)
        body += astToBasicCdc(child);
    return QLatin1Char('(') + body + QLatin1Char(')');
}

QString normalizeCdcString(QString cdc)
{
    cdc = cdc.trimmed();
    cdc.remove(QLatin1Char(' '));
    if (cdc.isEmpty())
        return cdc;
    if (!cdc.startsWith(QLatin1Char('[')))
        cdc = QLatin1Char('[') + cdc + QLatin1Char(']');
    return cdc;
}

EisCdcAst parseCdcAstTree(const QString &cdc, QString *errorOut)
{
    const QString trimmed = cdc.trimmed();
    if (trimmed.isEmpty()) {
        if (errorOut)
            *errorOut = QStringLiteral("CDC is empty");
        return {};
    }

    const QString normalized = normalizeCdcString(cdc);
    if (normalized == QLatin1String("[]") || normalized == QLatin1String("[()]")) {
        if (errorOut)
            errorOut->clear();
        return {};
    }

    if (!bracketsBalanced(normalized)) {
        if (errorOut)
            *errorOut = QStringLiteral("Unbalanced brackets in CDC");
        return {};
    }

    int index = 0;
    const QString &s = normalized;
    if (s.startsWith(QLatin1Char('[')))
        ++index;
    const EisCdcAst ast = parseSeriesBody(s, &index);
    if (ast.children.isEmpty() && ast.element.isEmpty()) {
        if (errorOut)
            *errorOut = QStringLiteral("Unable to parse circuit CDC");
        return {};
    }
    if (index < s.size()) {
        if (errorOut)
            *errorOut = QStringLiteral("Unexpected trailing characters in CDC");
        return {};
    }
    if (!validateAstElements(ast, errorOut))
        return {};
    if (errorOut)
        errorOut->clear();
    return ast;
}

} // namespace Ms
