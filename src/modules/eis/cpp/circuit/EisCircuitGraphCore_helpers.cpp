#include "EisCircuitGraphCoreInternal.h"

#include "EisElementRegistry.h"

#include <QRegularExpression>

#include <algorithm>

namespace Ms {

namespace EisGraphDetail {

QList<int> orderedOutputIds(const EisCircuitGraphCore::Node &node)
{
    if (!node.outputOrder.isEmpty())
        return node.outputOrder;
    QList<int> keys = node.outputs.keys();
    std::sort(keys.begin(), keys.end());
    return keys;
}

bool isPassthroughDummy(const EisCircuitGraphCore::Node *node)
{
    return node && node->kind == EisCircuitGraphCore::NodeKind::Dummy
           && node->inputs.size() == 1 && node->outputs.size() == 1;
}

void closeBracketedParallelBranch(QStringList &stack, int stackLen)
{
    if (stack.size() > stackLen + 1)
        stack.append(QStringLiteral("]"));
    else if (stack.size() >= 2)
        stack.removeAt(stack.size() - 2);
}

/** RQ/RL: parallel shorthand. RW: series R+W shorthand (DearEIS appendix B G12). */
EisCdcAst expandCompositeShorthand(const EisCdcAst &ast)
{
    if (ast.kind == EisCdcAstKind::Element) {
        if (ast.element == QLatin1String("RQ")) {
            EisCdcAst r;
            r.kind = EisCdcAstKind::Element;
            r.element = QStringLiteral("R");
            EisCdcAst q;
            q.kind = EisCdcAstKind::Element;
            q.element = QStringLiteral("Q");
            return EisCdcAst{EisCdcAstKind::Parallel, {}, {}, {r, q}};
        }
        if (ast.element == QLatin1String("RL")) {
            EisCdcAst r;
            r.kind = EisCdcAstKind::Element;
            r.element = QStringLiteral("R");
            EisCdcAst l;
            l.kind = EisCdcAstKind::Element;
            l.element = QStringLiteral("L");
            return EisCdcAst{EisCdcAstKind::Parallel, {}, {}, {r, l}};
        }
        if (ast.element == QLatin1String("RW")) {
            EisCdcAst r;
            r.kind = EisCdcAstKind::Element;
            r.element = QStringLiteral("R");
            r.extendedSuffix = ast.extendedSuffix;
            EisCdcAst w;
            w.kind = EisCdcAstKind::Element;
            w.element = QStringLiteral("W");
            return EisCdcAst{EisCdcAstKind::Series, {}, {}, {r, w}};
        }
        return ast;
    }

    EisCdcAst out = ast;
    out.children.clear();
    for (const EisCdcAst &child : ast.children) {
        const EisCdcAst expandedChild = expandCompositeShorthand(child);
        // RW expands to Series(R,W). Inside [RW] the parser already has a Series
        // parent, so flatten to avoid Series(Series(R,W)) breaking layout wiring.
        if (out.kind == EisCdcAstKind::Series && expandedChild.kind == EisCdcAstKind::Series) {
            for (const EisCdcAst &grand : expandedChild.children)
                out.children.append(grand);
        } else {
            out.children.append(expandedChild);
        }
    }
    return out;
}

EisCdcAst unwrapSingletonParallel(const EisCdcAst &ast)
{
    EisCdcAst node = ast;
    while (node.kind == EisCdcAstKind::Parallel && node.children.size() == 1)
        node = node.children.front();
    return node;
}

QString collapseParallelCompositeTokens(QString cdc)
{
    const struct {
        QLatin1String from;
        QLatin1String to;
    } pairs[] = {{QLatin1String("(R)(Q)"), QLatin1String("(RQ)")},
                 {QLatin1String("(R)(L)"), QLatin1String("(RL)")}};
    for (const auto &pair : pairs) {
        int pos = 0;
        while ((pos = cdc.indexOf(pair.from, pos)) >= 0) {
            cdc.replace(pos, pair.from.size(), pair.to);
            pos += pair.to.size();
        }
    }

    // Series shorthand: R{…}W → RW{…}, R{…}L → RL{…} (DearEIS basic CDC, appendix B G12).
    static const QRegularExpression kSeriesRw(
        QStringLiteral("R(\\{[^}]*\\})?W(?!o|s)"));
    static const QRegularExpression kSeriesRl(QStringLiteral("R(\\{[^}]*\\})?L(?!a|s)"));
    cdc.replace(kSeriesRw, QStringLiteral("RW\\1"));
    cdc.replace(kSeriesRl, QStringLiteral("RL\\1"));

    return cdc;
}

QString canonicalInnerCdc(QString inner)
{
    inner = inner.trimmed();
    if (inner.isEmpty())
        return QStringLiteral("[]");
    if (!inner.startsWith(QLatin1Char('[')))
        inner = QLatin1Char('[') + inner + QLatin1Char(']');
    return normalizeCdcString(inner);
}

bool userContainerToken(const EisCircuitGraphCore::Node *node, QString *tokenOut)
{
    if (!node || node->kind != EisCircuitGraphCore::NodeKind::Container)
        return false;
    QString candidate = node->symbol;
    if (candidate.isEmpty() || candidate == QLatin1String("Ctr"))
        candidate = node->label;
    if (candidate.isEmpty() || candidate == QLatin1String("Ctr"))
        return false;
    EisElementRegistry::ElementDef def;
    if (!EisElementRegistry::instance().lookup(candidate, &def)) {
        if (candidate == QLatin1String("MyRC")) {
            def.category = QStringLiteral("user");
            def.isContainer = true;
            def.innerCdc = QStringLiteral("[RC]");
        } else {
            return false;
        }
    }
    if (def.category != QLatin1String("user") || !def.isContainer)
        return false;
    if (canonicalInnerCdc(node->innerCdc) != canonicalInnerCdc(def.innerCdc))
        return false;
    if (tokenOut)
        *tokenOut = candidate + node->extendedSuffix;
    return true;
}

void appendAstToInputStack(const EisCdcAst &ast, QVector<CdcLayoutInput> &out, int &tokenSeq);

/** Emit parallel member AST nodes (flatten RQ/RL shorthand — matches pyimpspec circuit.to_stack). */
void appendParallelMemberStack(const EisCdcAst &ast, QVector<CdcLayoutInput> &out, int &tokenSeq,
                               bool singletonParenthesizedSubcircuit)
{
    const EisCdcAst node = expandCompositeShorthand(ast);
    if (node.kind == EisCdcAstKind::Parallel) {
        for (const EisCdcAst &child : node.children) {
            appendParallelMemberStack(child, out, tokenSeq,
                                    node.children.size() == 1
                                        && child.kind == EisCdcAstKind::Series);
        }
        return;
    }
    if (node.kind == EisCdcAstKind::Series) {
        if (singletonParenthesizedSubcircuit) {
            QString inner = astToBasicCdc(node);
            if (!inner.startsWith(QLatin1Char('[')))
                inner = QLatin1Char('[') + inner + QLatin1Char(']');
            CdcLayoutInput item;
            item.symbol = QStringLiteral("Ctr");
            item.element.kind = EisCdcAstKind::Element;
            item.element.element = QStringLiteral("Ctr");
            item.containerInnerCdc = inner;
            out.append(item);
            return;
        }
        appendAstToInputStack(node, out, tokenSeq);
        return;
    }
    out.append({node.element, false, EisCdcAstKind::Element, 0, node, {}});
}

void appendAstToInputStack(const EisCdcAst &ast, QVector<CdcLayoutInput> &out, int &tokenSeq)
{
    const EisCdcAst node = expandCompositeShorthand(ast);
    if (node.kind == EisCdcAstKind::Series) {
        const int tid = ++tokenSeq;
        out.append({QStringLiteral("["), true, EisCdcAstKind::Series, tid, {}});
        for (const EisCdcAst &child : node.children)
            appendAstToInputStack(child, out, tokenSeq);
        out.append({QStringLiteral("]"), true, EisCdcAstKind::Series, tid, {}});
        return;
    }
    if (node.kind == EisCdcAstKind::Parallel) {
        const int tid = ++tokenSeq;
        out.append({QStringLiteral("("), true, EisCdcAstKind::Parallel, tid, {}});
        for (const EisCdcAst &child : node.children) {
            appendParallelMemberStack(child, out, tokenSeq,
                                    node.children.size() == 1
                                        && child.kind == EisCdcAstKind::Series);
        }
        out.append({QStringLiteral(")"), true, EisCdcAstKind::Parallel, tid, {}});
        return;
    }
    out.append({node.element, false, EisCdcAstKind::Element, 0, node, {}});
}

QVector<CdcLayoutInput> buildCdcInputStack(const EisCdcAst &root)
{
    QVector<CdcLayoutInput> out;
    int tokenSeq = 0;
    appendAstToInputStack(root, out, tokenSeq);
    return out;
}


} // namespace EisGraphDetail

} // namespace Ms
