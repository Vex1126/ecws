import QtQuick

QtObject {
    id: tableLogic

    required property var host

    function formatNum(n, digits) {
        if (n === undefined || n === null || isNaN(Number(n)))
            return "-"
        var x = Number(n)
        if (Math.abs(x) >= 1000 || (Math.abs(x) > 0 && Math.abs(x) < 0.01))
            return x.toExponential(2)
        return x.toFixed(digits !== undefined ? digits : 4)
    }

    function parameterTableRows() {
        var rows = []
        var params = host.activeFitResult.parameters
        if (!params || typeof params !== "object")
            return rows
        var elemKeys = Object.keys(params)
        for (var e = 0; e < elemKeys.length; ++e) {
            var elem = elemKeys[e]
            var elemMap = params[elem]
            if (!elemMap)
                continue
            var symKeys = Object.keys(elemMap)
            for (var s = 0; s < symKeys.length; ++s) {
                var sym = symKeys[s]
                var p = elemMap[sym]
                if (!p)
                    continue
                var err = "-"
                if (p.stderr !== undefined && !isNaN(Number(p.stderr)) && Number(p.value) !== 0)
                    err = formatNum(Math.abs(Number(p.stderr) / Number(p.value)) * 100, 2)
                rows.push({
                    element: elem,
                    parameter: sym,
                    value: formatNum(p.value, 4),
                    error: err,
                    stderr: p.stderr !== undefined && !isNaN(Number(p.stderr)) && Number(p.stderr) !== 0
                        ? formatNum(p.stderr, 4) : "-",
                    fixed: p.fixed === true,
                    limited: p.limited === true
                })
            }
        }
        return rows
    }

    function statisticsTableRows() {
        if (host.activeFitUuid.length === 0)
            return []
        var fit = host.activeFitResult
        if (!fit)
            return []
        return [
            { label: qsTr("log χ² (pseudo)"), value: formatNum(Math.log10(Math.max(fit.pseudo_chisqr || 1e-12, 1e-12)), 3) },
            { label: qsTr("log χ²"), value: formatNum(Math.log10(Math.max(fit.chisqr || 1e-12, 1e-12)), 3) },
            { label: qsTr("log χ² (reduced)"), value: formatNum(Math.log10(Math.max(fit.red_chisqr || 1e-12, 1e-12)), 3) },
            { label: qsTr("Akaike inf. crit."), value: formatNum(fit.aic, 3) },
            { label: qsTr("Bayesian inf. crit."), value: formatNum(fit.bic, 3) },
            { label: qsTr("自由度"), value: fit.nfree !== undefined ? String(fit.nfree) : "-" },
            { label: qsTr("数据点数"), value: fit.ndata !== undefined ? String(fit.ndata) : "-" },
            { label: qsTr("函数评估次数"), value: fit.nfev !== undefined ? String(fit.nfev) : "-" },
            { label: qsTr("方法"), value: methodLabelFor(fit.method || host.fitSettings.method) },
            { label: qsTr("权重"), value: weightLabelFor(fit.weight || host.fitSettings.weight) }
        ]
    }

    function methodLabelFor(value) {
        var i = host.methodValues.indexOf(String(value || "auto"))
        return i >= 0 ? host.methodLabels[i] : String(value || "-")
    }

    function weightLabelFor(value) {
        var i = host.weightValues.indexOf(String(value || "auto"))
        return i >= 0 ? host.weightLabels[i] : String(value || "-")
    }

    function settingsTableRows() {
        var fit = host.activeFitResult
        var s = fit && fit.settings && Object.keys(fit.settings).length > 0 ? fit.settings : host.fitSettings
        return [
            { label: qsTr("电路"), value: s.cdc || host.fitSettings.cdc || "-" },
            { label: qsTr("方法"), value: s.method ? methodLabelFor(s.method) : methodLabelFor(host.fitSettings.method) },
            { label: qsTr("权重"), value: s.weight ? weightLabelFor(s.weight) : weightLabelFor(host.fitSettings.weight) },
            { label: qsTr("最大函数求值次数"), value: s.max_nfev !== undefined ? String(s.max_nfev) : String(host.fitSettings.max_nfev || 0) },
            { label: qsTr("超时"), value: s.timeout !== undefined ? String(s.timeout) : String(host.fitSettings.timeout || 0) }
        ]
    }

    function refreshResultTables() {
        host.parameterRows = host.parameterRowsCache.length > 0 ? host.parameterRowsCache : parameterTableRows()
        host.statisticsRows = statisticsTableRows()
        host.settingsRows = settingsTableRows()
    }

    function syncFitComboIndexOnly() {
        host._refreshingCombos = true
        var summaries = host.dataSetSummaries || []
        var fits = host.fitSummaries || []
        for (var di = 0; di < summaries.length; ++di) {
            if (summaries[di].uuid === host.activeDataSetUuid) {
                host.dataSetComboIndex = di
                break
            }
        }
        for (var fi = 0; fi < fits.length; ++fi) {
            if (fits[fi].uuid === host.activeFitUuid) {
                host.fitComboIndex = fi
                break
            }
        }
        host._refreshingCombos = false
    }

    function rebuildFitComboLabelsOnly() {
        var summaries = host.dataSetSummaries || []
        var fits = host.fitSummaries || []
        var dsLabels = []
        for (var i = 0; i < summaries.length; ++i) {
            var d = summaries[i]
            dsLabels.push((d && (d.label || d.name)) ? (d.label || d.name) : "")
        }
        var fitLabels = []
        for (var j = 0; j < fits.length; ++j) {
            var f = fits[j]
            var cdc = f && f.cdc ? String(f.cdc) : ""
            var ts = f && f.timestamp ? String(f.timestamp) : ""
            if (cdc.length > 0)
                fitLabels.push(ts.length > 0 ? cdc + " (" + ts + ")" : cdc)
            else
                fitLabels.push(qsTr("拟合结果"))
        }
        host.dataSetComboModel = dsLabels
        host.fitComboModel = fitLabels
        syncFitComboIndexOnly()
    }

    function refreshComboModels() {
        host._refreshingCombos = true
        var summaries = host.dataSetSummaries || []
        var fits = host.fitSummaries || []
        var dsLabels = []
        for (var i = 0; i < summaries.length; ++i) {
            var d = summaries[i]
            dsLabels.push((d && (d.label || d.name)) ? (d.label || d.name) : "")
        }
        host.dataSetComboModel = dsLabels

        var fitLabels = []
        for (var j = 0; j < fits.length; ++j) {
            var f = fits[j]
            var cdc = f && f.cdc ? String(f.cdc) : ""
            var ts = f && f.timestamp ? String(f.timestamp) : ""
            if (cdc.length > 0)
                fitLabels.push(ts.length > 0 ? cdc + " (" + ts + ")" : cdc)
            else
                fitLabels.push(qsTr("拟合结果"))
        }
        host.fitComboModel = fitLabels

        for (var di = 0; di < summaries.length; ++di) {
            if (summaries[di].uuid === host.activeDataSetUuid) {
                host.dataSetComboIndex = di
                break
            }
        }
        for (var fi = 0; fi < fits.length; ++fi) {
            if (fits[fi].uuid === host.activeFitUuid) {
                host.fitComboIndex = fi
                break
            }
        }
        host._refreshingCombos = false
    }

    function syncMethodWeightIndices() {
        var mi = host.methodValues.indexOf(String(host.fitSettings.method || "auto"))
        var wi = host.weightValues.indexOf(String(host.fitSettings.weight || "auto"))
        host.methodComboIndexCached = mi >= 0 ? mi : 0
        host.weightComboIndexCached = wi >= 0 ? wi : 0
    }
}
