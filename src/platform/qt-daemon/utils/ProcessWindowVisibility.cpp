#include "ProcessWindowVisibility.h"

#ifdef Q_OS_WIN
#include <windows.h>
#endif

namespace ProcessWindowVisibility {

#ifdef Q_OS_WIN

struct EnumData {
    DWORD pid = 0;
    HWND hwnd = nullptr;
};

static BOOL CALLBACK enumTopLevel(HWND hwnd, LPARAM lParam)
{
    auto* data = reinterpret_cast<EnumData*>(lParam);
    DWORD wpid = 0;
    GetWindowThreadProcessId(hwnd, &wpid);
    if (wpid != data->pid)
        return TRUE;
    if (GetParent(hwnd) != nullptr)
        return TRUE;
    LONG ex = GetWindowLong(hwnd, GWL_EXSTYLE);
    if (ex & WS_EX_TOOLWINDOW)
        return TRUE;
    if (!IsWindowVisible(hwnd))
        return TRUE;
    data->hwnd = hwnd;
    return FALSE;
}

void applyToProcess(qint64 pid, bool visible)
{
    if (pid <= 0)
        return;
    EnumData data;
    data.pid = static_cast<DWORD>(pid);
    EnumWindows(enumTopLevel, reinterpret_cast<LPARAM>(&data));
    if (!data.hwnd)
        return;
    if (visible) {
        ShowWindow(data.hwnd, SW_RESTORE);
        SetForegroundWindow(data.hwnd);
    } else {
        ShowWindow(data.hwnd, SW_MINIMIZE);
    }
}

#else

void applyToProcess(qint64 pid, bool visible)
{
    Q_UNUSED(pid);
    Q_UNUSED(visible);
}

#endif

} // namespace ProcessWindowVisibility
