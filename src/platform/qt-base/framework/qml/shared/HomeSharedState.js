.pragma library

var currentProjectId = ""
var currentProjectName = ""
var currentMethodId = ""
var currentMethodName = ""
var currentMethodSubType = ""

function setCurrentProject(projectId, projectName) {
    currentProjectId = projectId === undefined ? "" : String(projectId)
    currentProjectName = projectName === undefined ? "" : String(projectName)
}

function setCurrentMethod(methodId, methodName, methodSubType) {
    currentMethodId = methodId === undefined ? "" : String(methodId)
    currentMethodName = methodName === undefined ? "" : String(methodName)
    currentMethodSubType = methodSubType === undefined ? "" : String(methodSubType)
}

function _parseIsoMs(s) {
    if (!s)
        return 0
    var t = Date.parse(String(s))
    return isNaN(t) ? 0 : t
}

function _trySetFromRegistry(pm, projectId, preferredName) {
    for (var i = 0; i < pm.projectCount; ++i) {
        var row = pm.projectAt(i)
        if (!row || String(row.id) !== projectId)
            continue
        var nm = preferredName !== undefined && String(preferredName).length > 0
                ? String(preferredName)
                : (row.name !== undefined ? String(row.name) : "")
        setCurrentProject(projectId, nm)
        return true
    }
    return false
}

/// 在候选中选 modifiedAt 最新的一条；若无时间则按列表顺序靠后的优先。
function _bestRowByModified(rows) {
    if (!rows || rows.length === 0)
        return null
    var best = rows[0]
    var bestMs = _parseIsoMs(best.modifiedAt !== undefined ? best.modifiedAt : "")
    for (var k = 1; k < rows.length; ++k) {
        var r = rows[k]
        var ms = _parseIsoMs(r.modifiedAt !== undefined ? r.modifiedAt : "")
        if (ms > bestMs || (ms === bestMs && ms === 0)) {
            bestMs = ms
            best = r
        }
    }
    return best
}

function _collectCandidates(pm, uid, requireCreatorMatch, allowDefault) {
    var out = []
    for (var i = 0; i < pm.projectCount; ++i) {
        var r = pm.projectAt(i)
        if (!r || !r.id)
            continue
        var cr = r.creator !== undefined ? String(r.creator) : ""
        if (requireCreatorMatch && uid.length && cr !== uid)
            continue
        if (!allowDefault && r.isDefault === true)
            continue
        out.push(r)
    }
    return out
}

function _pickFallback(pm, uid) {
    var rows = _collectCandidates(pm, uid, true, false)
    var pick = _bestRowByModified(rows)
    if (pick) {
        setCurrentProject(String(pick.id), pick.name !== undefined ? String(pick.name) : "")
        return
    }
    rows = _collectCandidates(pm, uid, false, false)
    pick = _bestRowByModified(rows)
    if (pick) {
        setCurrentProject(String(pick.id), pick.name !== undefined ? String(pick.name) : "")
        return
    }
    rows = _collectCandidates(pm, uid, true, true)
    pick = _bestRowByModified(rows)
    if (pick) {
        setCurrentProject(String(pick.id), pick.name !== undefined ? String(pick.name) : "")
        return
    }
    rows = _collectCandidates(pm, uid, false, true)
    pick = _bestRowByModified(rows)
    if (pick)
        setCurrentProject(String(pick.id), pick.name !== undefined ? String(pick.name) : "")
}

/// 若尚未选中项目：优先恢复按用户保存的 lastActive；否则兼容旧字段；
/// 再按「同创建者、非默认、modifiedAt 最新」回退，避免每日 DefaultProject 抢占末尾注册表行。
function restoreCurrentProjectIfEmpty(pm) {
    if (!pm)
        return
    if (currentProjectId && String(currentProjectId).length > 0)
        return
    var d = pm.loadUiDefaults()
    if (!d)
        d = {}
    var uid = pm.currentUser !== undefined ? String(pm.currentUser) : ""

    var byUser = d.lastActiveByUser
    if (byUser && typeof byUser === "object") {
        var entry = byUser[uid]
        if (entry && entry.projectId !== undefined) {
            var sid = String(entry.projectId)
            var sname = entry.projectName !== undefined ? entry.projectName : ""
            if (sid.length > 0 && _trySetFromRegistry(pm, sid, sname))
                return
        }
    }

    var lastUid = d.lastActiveUserId !== undefined ? String(d.lastActiveUserId) : ""
    var savedId = d.lastActiveProjectId !== undefined ? String(d.lastActiveProjectId) : ""
    if (savedId.length > 0 && (!lastUid.length || lastUid === uid)) {
        var legacyName = d.lastActiveProjectName !== undefined ? d.lastActiveProjectName : ""
        if (_trySetFromRegistry(pm, savedId, legacyName))
            return
    }

    _pickFallback(pm, uid)
}
