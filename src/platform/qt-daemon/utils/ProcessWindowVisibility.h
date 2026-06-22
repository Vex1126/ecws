#ifndef PROCESS_WINDOW_VISIBILITY_H
#define PROCESS_WINDOW_VISIBILITY_H

#include <QtGlobal>

/**
 * @brief 通过 OS 主窗口句柄控制非 IPC 子进程（如 daemon-slave）的界面显隐。
 */
namespace ProcessWindowVisibility {

/// visible=true 时还原并置前；false 时最小化（若无主窗口则忽略）。
void applyToProcess(qint64 pid, bool visible);

} // namespace ProcessWindowVisibility

#endif
