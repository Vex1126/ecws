#include "EisImpedanceCoreInternal.h"

namespace Ms {

namespace EisImpDetail {

void applyDefaultsForSymbol(const QString &symbol, QHash<QString, double> *values)
{
    if (symbol == QLatin1String("RQ")) {
        if (!values->contains(QStringLiteral("R")))
            values->insert(QStringLiteral("R"), 1000.0);
        if (!values->contains(QStringLiteral("T")))
            values->insert(QStringLiteral("T"), 1e-3);
        if (!values->contains(QStringLiteral("n")))
            values->insert(QStringLiteral("n"), 0.8);
    } else if (symbol == QLatin1String("RL")) {
        if (!values->contains(QStringLiteral("R")))
            values->insert(QStringLiteral("R"), 1000.0);
        if (!values->contains(QStringLiteral("L")))
            values->insert(QStringLiteral("L"), 1.0);
    } else if (symbol == QLatin1String("RW")) {
        if (!values->contains(QStringLiteral("R")))
            values->insert(QStringLiteral("R"), 1000.0);
        if (!values->contains(QStringLiteral("Y")))
            values->insert(QStringLiteral("Y"), 1e-3);
        if (!values->contains(QStringLiteral("n")))
            values->insert(QStringLiteral("n"), 0.5);
    } else if (symbol == QLatin1String("RC")) {
        if (!values->contains(QStringLiteral("R")))
            values->insert(QStringLiteral("R"), 1000.0);
        if (!values->contains(QStringLiteral("C")))
            values->insert(QStringLiteral("C"), 1e-6);
    } else if (symbol == QLatin1String("R")) {
        if (!values->contains(QStringLiteral("R")))
            values->insert(QStringLiteral("R"), 1000.0);
    } else if (symbol == QLatin1String("C")) {
        if (!values->contains(QStringLiteral("C")))
            values->insert(QStringLiteral("C"), 1e-6);
    } else if (symbol == QLatin1String("L")) {
        if (!values->contains(QStringLiteral("L")))
            values->insert(QStringLiteral("L"), 1e-6);
    } else if (symbol == QLatin1String("G")) {
        if (!values->contains(QStringLiteral("Y")))
            values->insert(QStringLiteral("Y"), 1.0);
        if (!values->contains(QStringLiteral("k")))
            values->insert(QStringLiteral("k"), 1.0);
        if (!values->contains(QStringLiteral("n")))
            values->insert(QStringLiteral("n"), 0.5);
    } else if (symbol == QLatin1String("Ga")) {
        if (!values->contains(QStringLiteral("R")))
            values->insert(QStringLiteral("R"), 1.0);
        if (!values->contains(QStringLiteral("tau")))
            values->insert(QStringLiteral("tau"), 1.0);
        if (!values->contains(QStringLiteral("n")))
            values->insert(QStringLiteral("n"), 0.5);
    } else if (symbol == QLatin1String("H")) {
        if (!values->contains(QStringLiteral("dC")))
            values->insert(QStringLiteral("dC"), 1e-6);
        if (!values->contains(QStringLiteral("tau")))
            values->insert(QStringLiteral("tau"), 1.0);
        if (!values->contains(QStringLiteral("a")))
            values->insert(QStringLiteral("a"), 0.9);
        if (!values->contains(QStringLiteral("b")))
            values->insert(QStringLiteral("b"), 0.9);
    } else if (symbol == QLatin1String("Ha")) {
        if (!values->contains(QStringLiteral("R")))
            values->insert(QStringLiteral("R"), 1.0);
        if (!values->contains(QStringLiteral("tau")))
            values->insert(QStringLiteral("tau"), 1.0);
        if (!values->contains(QStringLiteral("a")))
            values->insert(QStringLiteral("a"), 0.7);
        if (!values->contains(QStringLiteral("b")))
            values->insert(QStringLiteral("b"), 0.8);
    } else if (symbol == QLatin1String("La")) {
        if (!values->contains(QStringLiteral("L")))
            values->insert(QStringLiteral("L"), 1e-6);
        if (!values->contains(QStringLiteral("n")))
            values->insert(QStringLiteral("n"), 0.95);
    } else if (symbol == QLatin1String("Ls")) {
        if (!values->contains(QStringLiteral("R_i")))
            values->insert(QStringLiteral("R_i"), 10.0);
        if (!values->contains(QStringLiteral("R_r")))
            values->insert(QStringLiteral("R_r"), 1.0);
        if (!values->contains(QStringLiteral("Y")))
            values->insert(QStringLiteral("Y"), 0.01);
        if (!values->contains(QStringLiteral("n")))
            values->insert(QStringLiteral("n"), 0.8);
        if (!values->contains(QStringLiteral("d")))
            values->insert(QStringLiteral("d"), 0.2);
    } else if (symbol == QLatin1String("Q")) {
        if (!values->contains(QStringLiteral("Y")))
            values->insert(QStringLiteral("Y"), 1e-6);
        if (!values->contains(QStringLiteral("n")))
            values->insert(QStringLiteral("n"), 0.95);
    } else if (symbol == QLatin1String("Zarc")) {
        if (!values->contains(QStringLiteral("R")))
            values->insert(QStringLiteral("R"), 1000.0);
        if (!values->contains(QStringLiteral("tau")))
            values->insert(QStringLiteral("tau"), 1.0);
        if (!values->contains(QStringLiteral("n")))
            values->insert(QStringLiteral("n"), 0.95);
    } else if (symbol == QLatin1String("W") || symbol == QLatin1String("Wo")
               || symbol == QLatin1String("Ws")) {
        if (!values->contains(QStringLiteral("Y")))
            values->insert(QStringLiteral("Y"), symbol == QLatin1String("W") ? 1e-3 : 1.0);
        if (symbol != QLatin1String("W") && !values->contains(QStringLiteral("B")))
            values->insert(QStringLiteral("B"), 1.0);
        if (!values->contains(QStringLiteral("n")))
            values->insert(QStringLiteral("n"), 0.5);
    } else if (EisElementRegistry::instance().isTlmFamily(symbol)) {
        applyTlmDefaults(symbol, values);
    }
}

QString nextElementName(const QString &symbol, QHash<QString, int> *counters)
{
    const int n = ++(*counters)[symbol];
    return symbol + QLatin1Char('_') + QString::number(n);
}

void collectElements(const EisCdcAst &node, QHash<QString, int> *counters,
                     QVector<ElementInstance> *out, bool expandUserElements)
{
    if (node.kind == EisCdcAstKind::Element) {
        EisElementRegistry::ElementDef def;
        const bool known = EisElementRegistry::instance().lookup(node.element, &def);
        if (expandUserElements && known && def.category == QLatin1String("user")
            && !def.innerCdc.isEmpty()) {
            QString subErr;
            const EisCdcAst subRoot = normalizedCircuitAst(def.innerCdc, &subErr);
            if (subErr.isEmpty()
                && (!subRoot.children.isEmpty() || !subRoot.element.isEmpty())) {
                collectElements(subRoot, counters, out, expandUserElements);
                return;
            }
        }

        ElementInstance inst;
        inst.symbol = node.element;
        inst.name = nextElementName(node.element, counters);
        inst.rawExtendedSuffix = node.extendedSuffix;
        if (node.element == QLatin1String("Tlm")) {
            parseTlmExtendedBlock(node.extendedSuffix, &inst.values, &inst.tlmSubCircuits);
            applyDefaultTlmSubCircuits(&inst.tlmSubCircuits);
            applyTlmDefaults(node.element, &inst.values);
        } else {
            parseExtendedSuffixIntoInstance(node.extendedSuffix, &inst);
            applyDefaultsForSymbol(inst.symbol, &inst.values);
            if (known && !def.innerCdc.isEmpty()) {
                if (def.category == QLatin1String("user"))
                    inst.subCdc = def.innerCdc;
                else if (!def.isContainer)
                    inst.subCdc = def.innerCdc;
            }
        }
        out->append(inst);
        return;
    }
    for (const EisCdcAst &child : node.children)
        collectElements(child, counters, out, expandUserElements);
}


} // namespace EisImpDetail

} // namespace Ms
