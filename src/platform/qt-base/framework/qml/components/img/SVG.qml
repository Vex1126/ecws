import QtQuick
import qtbase
import QmlBenchtop 1.0

Item {
    id: root
    width: 24
    height: 24

    property string iconName: "save"
    property color iconColor: Theme.textPrimary
    property real strokeWidth: 1.75

    Image {
        anchors.centerIn: parent
        width: Math.min(parent.width, parent.height) * 0.85
        height: width
        source: "data:image/svg+xml;charset=utf-8," + encodeURIComponent(getSvgContent())
        fillMode: Image.PreserveAspectFit
        sourceSize: Qt.size(48, 48)
    }

    function getSvgContent() {
        if (iconName === "upload") {
            var fill = colorToRgb(iconColor)
            return '<?xml version="1.0"?><svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1030 1024" fill="' + fill + '">'
                + '<path d="M140.8 1017.6c-38.4 0-70.4-12.8-96-38.4-25.6-25.6-38.4-57.6-38.4-96v-185.6c0-12.8 6.4-25.6 12.8-32s19.2-12.8 32-12.8 25.6 6.4 32 12.8 12.8 19.2 12.8 32v185.6c0 12.8 6.4 32 12.8 38.4s19.2 12.8 38.4 12.8h742.4c12.8 0 32-6.4 38.4-12.8 6.4-6.4 12.8-19.2 12.8-38.4v-185.6c0-12.8 6.4-25.6 12.8-32 6.4-6.4 19.2-12.8 32-12.8s25.6 6.4 32 12.8c6.4 6.4 12.8 19.2 12.8 32v185.6c0 38.4-12.8 70.4-38.4 96-25.6 25.6-57.6 38.4-96 38.4H140.8z"/>'
                + '<path d="M537.6 12.8c6.4 6.4 12.8 19.2 12.8 32v544c0 6.4 6.4 6.4 6.4 6.4h6.4l153.6-160c6.4-6.4 12.8-19.2 25.6-19.2s25.6 6.4 32 12.8 12.8 19.2 12.8 32-6.4 25.6-12.8 32l-224 236.8c-6.4 6.4-19.2 12.8-32 12.8s-25.6-6.4-38.4-19.2L249.6 492.8c-6.4-6.4-12.8-19.2-12.8-32 0-6.4 6.4-12.8 19.2-25.6 6.4-6.4 19.2-12.8 32-12.8 0 0 19.2 6.4 25.6 12.8l147.2 160h6.4c6.4 0 6.4-6.4 6.4-6.4V51.2c0-12.8 6.4-25.6 12.8-32s19.2-12.8 32-12.8c6.4 0 12.8 0 19.2 6.4z"/>'
                + '</svg>'
        }

        var stroke = colorToRgb(iconColor)
        var svg = '<?xml version="1.0"?><svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + stroke + '" stroke-width="' + String(strokeWidth) + '" stroke-linecap="round" stroke-linejoin="round">'
        switch (iconName) {
            case "zap": svg += '<path d="M13 2L4 14h7l-1 8 10-13h-7z"/>'; break
            case "sparkles": svg += '<path d="M9.937 15.5A2 2 0 0 0 8.5 14.063l-6.135-1.582a.5.5 0 0 1 0-.962L8.5 9.936A2 2 0 0 0 9.937 8.5l1.582-6.135a.5.5 0 0 1 .963 0L14.063 8.5A2 2 0 0 0 15.5 9.937l6.135 1.581a.5.5 0 0 1 0 .964L15.5 14.063a2 2 0 0 0-1.437 1.437l-1.582 6.135a.5.5 0 0 1-.963 0z"/><path d="M20 3v4"/><path d="M22 5h-4"/><path d="M4 17v2"/><path d="M5 18H3"/>'; break
            case "activity": svg += '<polyline points="22 12 18 12 15 20 9 4 6 12 2 12"/>'; break
            case "home": svg += '<path d="M3 9l9-7 9 7v11a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/><polyline points="9 22 9 12 15 12 15 22"/>'; break
            case "user": svg += '<path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/>'; break
            case "users": svg += '<path d="M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M23 21v-2a4 4 0 0 0-3-3.87"/><path d="M16 3.13a4 4 0 0 1 0 7.75"/>'; break
            case "lock": svg += '<rect x="5" y="11" width="14" height="10" rx="1"/><path d="M7 11V8a5 5 0 0 1 10 0v3"/>'; break
            case "logIn": svg += '<path d="M15 3h4a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2h-4"/><polyline points="10 17 15 12 10 7"/><line x1="15" y1="12" x2="3" y2="12"/>'; break
            case "userCircle": svg += '<circle cx="12" cy="12" r="10"/><path d="M12 16v-4"/><path d="M12 8h.01"/>'; break
            case "info": svg += '<circle cx="12" cy="12" r="10"/><line x1="12" y1="16" x2="12" y2="12"/><line x1="12" y1="8" x2="12.01" y2="8"/>'; break
            case "shield": svg += '<path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z"/>'; break
            case "gear": svg += '<circle cx="12" cy="12" r="3"/><line x1="12" y1="2" x2="12" y2="5"/><line x1="12" y1="19" x2="12" y2="22"/><line x1="4.93" y1="4.93" x2="6.34" y2="6.34"/><line x1="17.66" y1="17.66" x2="19.07" y2="19.07"/><line x1="2" y1="12" x2="5" y2="12"/><line x1="19" y1="12" x2="22" y2="12"/><line x1="4.93" y1="19.07" x2="6.34" y2="17.66"/><line x1="17.66" y1="6.34" x2="19.07" y2="4.93"/>'; break
            case "pencil": svg += '<path d="M11 4H4a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2v-7"/><path d="M18.5 2.5a2.121 2.121 0 0 1 3 3L12 15l-4 1 1-4 9.5-9.5z"/>'; break
            case "trash": svg += '<polyline points="3 6 5 6 21 6"/><path d="M19 6v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6m3 0V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2"/><line x1="10" y1="11" x2="10" y2="17"/><line x1="14" y1="11" x2="14" y2="17"/>'; break
            case "search": svg += '<circle cx="11" cy="11" r="8"/><line x1="21" y1="21" x2="16.65" y2="16.65"/>'; break
            case "plus": svg += '<line x1="12" y1="5" x2="12" y2="19"/><line x1="5" y1="12" x2="19" y2="12"/>'; break
            case "close": svg += '<line x1="18" y1="6" x2="6" y2="18"/><line x1="6" y1="6" x2="18" y2="18"/>'; break
            /// 无边框窗体标题栏窗控（Fluent / Figma 系细线图标）
            case "windowMinimize": svg += '<line x1="5" y1="12" x2="19" y2="12"/>'; break
            case "windowMaximize": svg += '<rect x="5" y="5" width="14" height="14" rx="2"/>'; break
            case "windowRestore": svg += '<rect x="9" y="5" width="10" height="10" rx="1"/><rect x="5" y="9" width="10" height="10" rx="1"/>'; break
            case "eye": svg += '<path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z"/><circle cx="12" cy="12" r="3"/>'; break
            case "chevronLeft": svg += '<polyline points="15 18 9 12 15 6"/>'; break
            case "chevronRight": svg += '<polyline points="9 18 15 12 9 6"/>'; break
            case "chevronUp": svg += '<polyline points="18 15 12 9 6 15"/>'; break
            case "chevronDown": svg += '<polyline points="6 9 12 15 18 9"/>'; break
            case "menu": svg += '<line x1="3" y1="6" x2="21" y2="6"/><line x1="3" y1="12" x2="21" y2="12"/><line x1="3" y1="18" x2="21" y2="18"/>'; break
            case "methodEdit": svg += '<path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><path d="M16 13H8"/><path d="M16 17H8"/><path d="M10 9H8"/>'; break
            case "wifi": svg += '<path d="M5 12.55a11 11 0 0 1 14.08 0"/><path d="M1.42 9a16 16 0 0 1 21.16 0"/><path d="M8.53 16.11a6 6 0 0 1 6.95 0"/><line x1="12" y1="20" x2="12.01" y2="20"/>'; break
            case "wifiOff": svg += '<path d="M1 1l22 22"/><path d="M16.72 11.06A10.94 10.94 0 0 1 22 12.55"/><path d="M5 12.55a11 11 0 0 1 5.17-2.39"/><path d="M10.71 5.05A16 16 0 0 1 22.58 9"/><path d="M1.42 9a16 16 0 0 1 4.79-2.88"/><path d="M8.53 16.11a6 6 0 0 1 6.95 0"/><line x1="12" y1="20" x2="12.01" y2="20"/>'; break
            case "clock": svg += '<circle cx="12" cy="12" r="10"/><polyline points="12 6 12 12 16 14"/>'; break
            case "sun": svg += '<circle cx="12" cy="12" r="4"/><path d="M12 2v2"/><path d="M12 20v2"/><path d="m4.93 4.93 1.41 1.41"/><path d="m17.66 17.66 1.41 1.41"/><path d="M2 12h2"/><path d="M20 12h2"/><path d="m6.34 17.66-1.41 1.41"/><path d="m19.07 4.93-1.41 1.41"/>'; break
            case "moon": svg += '<path d="M12 3a8.5 8.5 0 1 0 9 9 7 7 0 0 1-9-9z"/>'; break
            case "database": svg += '<ellipse cx="12" cy="5" rx="9" ry="3"/><path d="M3 5v14c0 1.66 4.03 3 9 3s9-1.34 9-3V5"/><path d="M3 12c0 1.66 4.03 3 9 3s9-1.34 9-3"/>'; break
            case "file": svg += '<path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><line x1="16" y1="13" x2="8" y2="13"/><line x1="16" y1="17" x2="8" y2="17"/><line x1="10" y1="9" x2="8" y2="9"/>'; break
            case "monitor": svg += '<rect x="2" y="3" width="20" height="14" rx="2"/><line x1="8" y1="21" x2="16" y2="21"/><line x1="12" y1="17" x2="12" y2="21"/>'; break
            case "ruler": svg += '<path d="M21 3H3v18h18V3z"/><path d="M7 7h2"/><path d="M7 11h2"/><path d="M7 15h2"/><path d="M11 7h2"/><path d="M11 11h2"/><path d="M11 15h2"/><path d="M15 7h2"/><path d="M15 11h2"/><path d="M15 15h2"/>'; break
            case "cloud": svg += '<path d="M18 10h-1.26A8 8 0 1 0 9 20h9a5 5 0 0 0 0-10z"/>'; break
            case "save": svg += '<path d="M19 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11l5 5v11a2 2 0 0 1-2 2z"/><polyline points="17 21 17 13 7 13 7 21"/><polyline points="7 3 7 8 15 8"/>'; break
            case "export": svg += '<path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/><polyline points="17 8 12 3 7 8"/><line x1="12" x2="12" y1="3" y2="15"/>'; break
            case "openFolder": svg += '<path d="M3 6a2 2 0 0 1 2-2h4l2 2h8a2 2 0 0 1 2 2v1H3z"/><path d="M3 9h18l-2 10a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/>'; break
            case "print": svg += '<path d="M6 9V3h12v6"/><rect x="6" y="14" width="12" height="7"/><rect x="3" y="9" width="18" height="7" rx="2"/>'; break
            case "copy": svg += '<rect x="9" y="9" width="10" height="12" rx="2"/><rect x="5" y="3" width="10" height="12" rx="2"/>'; break
            case "undo": svg += '<polyline points="9 14 4 9 9 4"/><path d="M20 20a8 8 0 0 0-8-8H4"/>'; break
            case "redo": svg += '<polyline points="15 14 20 9 15 4"/><path d="M4 20a8 8 0 0 1 8-8h8"/>'; break
            case "download": svg += '<path d="M12 4v12"/><polyline points="7 11 12 16 17 11"/><rect x="4" y="16" width="16" height="4" rx="1"/>'; break
            case "moreVertical": svg += '<circle cx="12" cy="5" r="1.5"/><circle cx="12" cy="12" r="1.5"/><circle cx="12" cy="19" r="1.5"/>'; break
            case "play": svg += '<polygon points="8 5 19 12 8 19 8 5"/>'; break
            case "list": svg += '<line x1="8" y1="6" x2="21" y2="6"/><line x1="8" y1="12" x2="21" y2="12"/><line x1="8" y1="18" x2="21" y2="18"/><line x1="3" y1="6" x2="3.01" y2="6"/><line x1="3" y1="12" x2="3.01" y2="12"/><line x1="3" y1="18" x2="3.01" y2="18"/>'; break
            case "code": svg += '<polyline points="16 18 22 12 16 6"/><polyline points="8 6 2 12 8 18"/>'; break
            case "gitBranch": svg += '<line x1="6" y1="3" x2="6" y2="15"/><circle cx="18" cy="6" r="3"/><circle cx="6" cy="18" r="3"/><path d="M18 9a9 9 0 0 1-9 9"/>'; break
            case "barChart3":
            case "chartColumn": svg += '<path d="M3 3v16a2 2 0 0 0 2 2h16"/><path d="M18 17V9"/><path d="M13 17V5"/><path d="M8 17v-3"/>'; break
            case "lineChart": svg += '<path d="M4 4v16h16"/><path d="m8 14 3-3 3 2 4-5"/>'; break
            case "trendingUp": svg += '<polyline points="22 7 13.5 15.5 8.5 10.5 2 17"/><polyline points="16 7 22 7 22 13"/>'; break
            case "fileText": svg += '<path d="M15 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V7Z"/><path d="M14 2v4a2 2 0 0 0 2 2h4"/><path d="M10 9H8"/><path d="M16 13H8"/><path d="M16 17H8"/>'; break
            case "folderOpen": svg += '<path d="m6 14 1.5-2.9A2 2 0 0 1 9.24 10H20a2 2 0 0 1 1.94 2.5l-1.54 6a2 2 0 0 1-1.95 1.5H4a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h3.9a2 2 0 0 1 1.69.9l.81 1.2a2 2 0 0 0 1.67.9H18a2 2 0 0 1 2 2v2"/>'; break
            case "helpCircle": svg += '<circle cx="12" cy="12" r="10"/><path d="M9.09 9a3 3 0 0 1 5.83 1c0 2-3 3-3 3"/><line x1="12" y1="17" x2="12.01" y2="17"/>'; break
            case "hardDrive": svg += '<line x1="22" y1="12" x2="2" y2="12"/><path d="M5.45 5h13.1a2 2 0 0 1 1.93 1.48l1.43 5.02a2 2 0 0 1 0 1.1l-1.43 5.02A2 2 0 0 1 18.55 19H5.45a2 2 0 0 1-1.93-1.48L2.09 12.5a2 2 0 0 1 0-1.1l1.43-5.02A2 2 0 0 1 5.45 5z"/><line x1="6" y1="16" x2="6.01" y2="16"/><line x1="10" y1="16" x2="10.01" y2="16"/>'; break
            case "gauge": svg += '<path d="M12 14l4-4"/><path d="M3.34 19a10 10 0 1 1 17.32 0"/>'; break
            case "flaskConical": svg += '<path d="M10 2v7.527a2 2 0 0 1-.211.896L4.72 20.55a1 1 0 0 0 .9 1.45h12.76a1 1 0 0 0 .9-1.45l-5.069-10.127A2 2 0 0 1 14 9.527V2"/><path d="M8.5 2h7"/><path d="M7 16.5h10"/>'; break
            case "gear": // fallthrough
            case "settings": svg += '<path d="M12.22 2h-.44a2 2 0 0 0-2 2v.18a2 2 0 0 1-1 1.73l-.43.25a2 2 0 0 1-2 0l-.15-.08a2 2 0 0 0-2.73.73l-.22.38a2 2 0 0 0 .73 2.73l.15.1a2 2 0 0 1 1 1.72v.51a2 2 0 0 1-1 1.74l-.15.09a2 2 0 0 0-.73 2.73l.22.38a2 2 0 0 0 2.73.73l.15-.08a2 2 0 0 1 2 0l.43.25a2 2 0 0 1 1 1.73V20a2 2 0 0 0 2 2h.44a2 2 0 0 0 2-2v-.18a2 2 0 0 1 1-1.73l.43-.25a2 2 0 0 1 2 0l.15.08a2 2 0 0 0 2.73-.73l.22-.39a2 2 0 0 0-.73-2.73l-.15-.08a2 2 0 0 1-1-1.74v-.5a2 2 0 0 1 1-1.74l.15-.09a2 2 0 0 0 .73-2.73l-.22-.38a2 2 0 0 0-2.73-.73l-.15.08a2 2 0 0 1-2 0l-.43-.25a2 2 0 0 1-1-1.73V4a2 2 0 0 0-2-2z"/><circle cx="12" cy="12" r="3"/>'; break
            case "logout": svg += '<path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/><polyline points="16 17 21 12 16 7"/><line x1="21" y1="12" x2="9" y2="12"/>'; break
            case "refresh": svg += '<polyline points="23 4 23 10 17 10"/><polyline points="1 20 1 14 7 14"/><path d="M3.51 9a9 9 0 0 1 14.85-3.36L23 10M1 14l4.64 4.36A9 9 0 0 0 20.49 15"/>'; break
            case "rotateCw": svg += '<path d="M21 12a9 9 0 1 1-9-9c2.52 0 4.93 1 6.74 2.74L21 8"/><path d="M21 3v5h-5"/>'; break
            case "repeat": svg += '<polyline points="17 1 21 5 17 9"/><path d="M3 11V9a4 4 0 0 1 4-4h14"/><polyline points="7 23 3 19 7 15"/><path d="M21 13v2a4 4 0 0 1-4 4H3"/>'; break
            case "pause": svg += '<rect x="6" y="4" width="4" height="16"/><rect x="14" y="4" width="4" height="16"/>'; break
            case "square": svg += '<rect x="5" y="5" width="14" height="14" rx="1"/>'; break
            case "check": svg += '<polyline points="20 6 9 17 4 12"/>'; break
            case "circle": svg += '<circle cx="12" cy="12" r="9"/>'; break
            case "checkCircle": svg += '<circle cx="12" cy="12" r="10"/><polyline points="16 10 11 15 8 12"/>'; break
            case "power": svg += '<path d="M18.36 6.64a9 9 0 1 1-12.72 0"/><line x1="12" y1="2" x2="12" y2="12"/>'; break
            case "link": svg += '<path d="M10 13a5 5 0 0 0 7.54.54l3-3a5 5 0 0 0-7.07-7.07l-1.72 1.71"/><path d="M14 11a5 5 0 0 0-7.54-.54l-3 3a5 5 0 0 0 7.07 7.07l1.71-1.71"/>'; break
            case "help": svg += '<circle cx="12" cy="12" r="10"/><path d="M9.09 9a3 3 0 0 1 5.83 1c0 2-3 3-3 3"/><line x1="12" y1="17" x2="12.01" y2="17"/>'; break
            case "alert": svg += '<path d="M10.29 3.86L1.82 18a2 2 0 0 0 1.71 3h16.94a2 2 0 0 0 1.71-3L13.71 3.86a2 2 0 0 0-3.42 0z"/><line x1="12" y1="9" x2="12" y2="13"/><line x1="12" y1="17" x2="12.01" y2="17"/>'; break
            case "audit": svg += '<path d="M9 5H7a2 2 0 0 1-2-2V2a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v1a2 2 0 0 1-2 2h-2"/><path d="M7 11h10a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-8a2 2 0 0 1 2-2h2z"/><path d="M9 5v6"/><path d="M15 5v6"/>'; break
            // INESA 首页功能卡图标（24×24 视口，可任意缩放）
            case "batch": svg += '<rect x="4" y="4" width="6" height="6" rx="1"/><rect x="14" y="4" width="6" height="6" rx="1"/><rect x="4" y="14" width="6" height="6" rx="1"/><rect x="14" y="14" width="6" height="6" rx="1"/>'; break
            case "queue": svg += '<line x1="6" y1="7" x2="18" y2="7"/><line x1="6" y1="12" x2="18" y2="12"/><line x1="6" y1="17" x2="14" y2="17"/><rect x="2" y="4" width="2" height="2"/><rect x="2" y="9" width="2" height="2"/><rect x="2" y="14" width="2" height="2"/>'; break
            case "msTune": svg += '<line x1="3" y1="15" x2="15" y2="9"/><line x1="3" y1="9" x2="15" y2="15"/><circle cx="4" cy="15" r="2" fill="none"/>'; break
            case "lcMethod": svg += '<path d="M7 2v6l-2 8h14l-2-8V2" fill="none"/><line x1="7" y1="2" x2="17" y2="2"/><path d="M5 9h14" fill="none"/>'; break
            case "msMethod": svg += '<line x1="3" y1="20" x2="3" y2="8"/><line x1="7" y1="20" x2="7" y2="4"/><line x1="11" y1="20" x2="11" y2="10"/><line x1="15" y1="20" x2="15" y2="5"/><line x1="3" y1="20" x2="19" y2="20"/>'; break
            case "dataExplorer": svg += '<path d="M3 4h5l1 1h7v3H3z"/><rect x="3" y="8" width="18" height="13" rx="0.5"/>'; break
            case "qualPeak": svg += '<path d="M3 18V6l4-2 3 4 3-1 2 2 4-1v9H3"/>'; break
            case "barChart": svg += '<line x1="3" y1="18" x2="21" y2="18"/><rect x="5" y="12" width="3" height="6"/><rect x="10" y="8" width="3" height="10"/><rect x="16" y="4" width="3" height="14"/>'; break
            case "books": svg += '<rect x="4" y="4" width="5" height="16" rx="0.5"/><rect x="9.5" y="2" width="5" height="20" rx="0.5"/><rect x="15" y="5" width="5" height="16" rx="0.5"/>'; break
            case "slidersH": svg += '<line x1="4" y1="5" x2="20" y2="5"/><line x1="4" y1="12" x2="20" y2="12"/><line x1="4" y1="19" x2="20" y2="19"/><line x1="7" y1="4" x2="7" y2="6"/><line x1="12" y1="11" x2="12" y2="13"/><line x1="15" y1="18" x2="15" y2="20"/>'; break
            case "filter": svg += '<path d="M10 20a1 1 0 0 0 .553.895l2 1A1 1 0 0 0 14 21v-7a2 2 0 0 1 .517-1.341L21.74 4.67A1 1 0 0 0 21 3H3a1 1 0 0 0-.742 1.67l7.225 7.989A2 2 0 0 1 10 14z"/>'; break
            case "backupCard": svg += '<path d="M5 3h2v-1a2 2 0 0 1 2-2h6a2 2 0 0 1 2 2v1h1a1 1 0 0 1 1 1v1"/><rect x="4" y="6" width="16" height="14" rx="1" fill="none"/>'; break
            /// 警铃：拱形铃身 + 底边 + 摆锤小弧（Feather 系，小尺寸下比单 path 更易辨识）
            case "bell": svg += '<path d="M18 8A6 6 0 0 0 6 8c0 7-3 9-3 9h18s-3-2-3-9"/><path d="M13.73 21a2 2 0 0 1-3.46 0"/>'; break
            case "powerBtn": svg += '<line x1="12" y1="2" x2="12" y2="9"/><path d="M4.2 4.1a7 7 0 0 0 10.1 0"/>'; break
            case "eStop": svg += '<rect x="4" y="6" width="16" height="10" rx="1"/>'; break
            case "readyDot": svg += '<circle cx="12" cy="12" r="4"/>'; break
            default: svg += '<rect x="3" y="3" width="18" height="18"/>'; break
        }
        svg += '</svg>'
        return svg
    }

    function colorToRgb(c) {
        return "rgb(" + Math.round(c.r * 255) + "," + Math.round(c.g * 255) + "," + Math.round(c.b * 255) + ")"
    }
}
