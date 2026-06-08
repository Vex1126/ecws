#include "EisCircuitLayout.h"

#include <QVariantList>

namespace Ms {

namespace {

enum class AstKind { Element, Series, Parallel };

struct AstNode {
    AstKind kind = AstKind::Element;
    QString element;
    QVector<AstNode> children;
};

int layoutColumn = 0;
constexpr qreal kNodeWidth = 50.0;
constexpr qreal kNodeHeight = 45.0;
constexpr qreal kGapX = 48.0;
constexpr qreal kGapY = 52.0;
constexpr qreal kXOffset = 24.0;
constexpr qreal kYOffset = 24.0;
constexpr qreal kXStep = kNodeWidth + kGapX;
constexpr qreal kYStep = kNodeHeight + kGapY;

QString normalizeCdc(QString cdc)
{
    cdc = cdc.trimmed();
    cdc.remove(QLatin1Char(' '));
    if (cdc.isEmpty())
        return cdc;
    if (!cdc.startsWith(QLatin1Char('[')))
        cdc = QLatin1Char('[') + cdc + QLatin1Char(']');
    return cdc;
}

bool isElementChar(QChar c)
{
    return c.isLetter() || c.isDigit() || c == QLatin1Char('_');
}

QString readElementToken(const QString &s, int *index)
{
    int i = *index;
    if (i >= s.size() || !s.at(i).isLetter())
        return {};
    int start = i;
    ++i;
    while (i < s.size() && isElementChar(s.at(i)))
        ++i;
    *index = i;
    return s.mid(start, i - start);
}

AstNode parseParallel(const QString &s, int *index);
AstNode parseSeriesBody(const QString &s, int *index);

AstNode parseElementOrGroup(const QString &s, int *index)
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

    const QString token = readElementToken(s, index);
    if (token.isEmpty())
        return {};

    AstNode node;
    node.kind = AstKind::Element;
    node.element = token;
    return node;
}

AstNode parseParallel(const QString &s, int *index)
{
    AstNode parallel;
    parallel.kind = AstKind::Parallel;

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
        AstNode child = parseElementOrGroup(s, index);
        if (!child.element.isEmpty() || child.kind != AstKind::Element)
            parallel.children.append(child);
        else if (child.kind == AstKind::Parallel && !child.children.isEmpty())
            parallel.children.append(child);
        else if (*index == before)
            ++(*index);
    }
    return parallel;
}

AstNode parseSeriesBody(const QString &s, int *index)
{
    AstNode series;
    series.kind = AstKind::Series;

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
            series.children.append(parseParallel(s, index));
            if (*index == before)
                ++(*index);
            continue;
        }
        AstNode child = parseElementOrGroup(s, index);
        if (!child.element.isEmpty())
            series.children.append(child);
        else if (*index == before)
            ++(*index);
    }
    if (*index < s.size() && s.at(*index) == QLatin1Char(']'))
        ++(*index);

    return series;
}

AstNode parseCdcAst(const QString &cdc)
{
    QString s = normalizeCdc(cdc);
    int index = 0;
    if (s.startsWith(QLatin1Char('[')))
        ++index;
    return parseSeriesBody(s, &index);
}

struct LayoutContext {
    EisCircuitGraph *graph = nullptr;
    int nextId = 1;
    int endId = 0;

    int addNode(const QString &label, qreal x, qreal y)
    {
        EisCircuitNode node;
        node.id = nextId++;
        node.label = label;
        node.pos = QPointF(x, y);
        graph->nodes.append(node);
        return node.id;
    }

    void addEdge(int fromId, int toId)
    {
        if (fromId <= 0 || toId <= 0 || fromId == toId)
            return;
        EisCircuitEdge edge;
        edge.fromId = fromId;
        edge.toId = toId;
        graph->edges.append(edge);
    }

    int layoutAst(const AstNode &node, int startId, int depth)
    {
        if (depth > 64)
            return startId;
        if (node.kind == AstKind::Element) {
            const int id = addNode(node.element, kXOffset + layoutColumn * kXStep,
                                   kYOffset + depth * kYStep);
            ++layoutColumn;
            addEdge(startId, id);
            return id;
        }

        if (node.kind == AstKind::Series) {
            int prev = startId;
            for (const AstNode &child : node.children) {
                prev = layoutAst(child, prev, depth);
            }
            return prev;
        }

        if (node.kind == AstKind::Parallel) {
            const int col = layoutColumn;
            int lastEnd = startId;
            int branchDepth = 0;
            for (const AstNode &child : node.children) {
                layoutColumn = col;
                lastEnd = layoutAst(child, startId, depth + branchDepth);
                ++branchDepth;
            }
            layoutColumn = col + 1;
            return lastEnd;
        }

        return startId;
    }
};

} // namespace

EisCircuitGraph EisCircuitGraph::fromCdc(const QString &cdc, QString *errorOut)
{
    EisCircuitGraph graph;
    const QString normalized = normalizeCdc(cdc);
    if (normalized.isEmpty() || normalized == QLatin1String("[]")
        || normalized == QLatin1String("[()]")) {
        EisCircuitNode we;
        we.id = 1;
        we.label = QStringLiteral("WE");
        we.pos = QPointF(kXOffset, kYOffset);
        EisCircuitNode ce;
        ce.id = 2;
        ce.label = QStringLiteral("CE+RE");
        ce.pos = QPointF(kXOffset + kXStep * 2, kYOffset);
        graph.nodes = {we, ce};
        graph.edges.append({1, 2});
        return graph;
    }

    const AstNode ast = parseCdcAst(normalized);
    if (ast.children.isEmpty() && ast.element.isEmpty()) {
        if (errorOut)
            *errorOut = QStringLiteral("Unable to parse circuit CDC");
        return graph;
    }

    layoutColumn = 0;
    LayoutContext ctx;
    ctx.graph = &graph;

    const int weId = ctx.addNode(QStringLiteral("WE"), kXOffset, kYOffset);
    const int ceId = ctx.addNode(QStringLiteral("CE+RE"), kXOffset + kXStep * 4, kYOffset);

    AstNode root = ast;
    if (root.kind == AstKind::Element)
        root = AstNode{AstKind::Series, {}, {root}};

    const int last = ctx.layoutAst(root, weId, 0);
    ctx.addEdge(last, ceId);

    // Reposition CE+RE after last element column
    if (!graph.nodes.isEmpty()) {
        qreal maxX = kXOffset;
        for (const EisCircuitNode &n : graph.nodes) {
            if (n.label != QLatin1String("CE+RE"))
                maxX = qMax(maxX, n.pos.x());
        }
        for (EisCircuitNode &n : graph.nodes) {
            if (n.label == QLatin1String("CE+RE"))
                n.pos.setX(maxX + kXStep);
        }
    }

    return graph;
}

QVariantMap EisCircuitGraph::toVariantMap() const
{
    QVariantList nodeList;
    for (const EisCircuitNode &n : nodes) {
        QVariantMap m;
        m.insert(QStringLiteral("id"), n.id);
        m.insert(QStringLiteral("label"), n.label);
        m.insert(QStringLiteral("x"), n.pos.x());
        m.insert(QStringLiteral("y"), n.pos.y());
        nodeList.append(m);
    }

    QVariantList edgeList;
    for (const EisCircuitEdge &e : edges) {
        QVariantMap m;
        m.insert(QStringLiteral("from"), e.fromId);
        m.insert(QStringLiteral("to"), e.toId);
        edgeList.append(m);
    }

    QVariantMap out;
    out.insert(QStringLiteral("nodes"), nodeList);
    out.insert(QStringLiteral("edges"), edgeList);
    return out;
}

} // namespace Ms
