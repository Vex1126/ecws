#ifndef INIT_STATE_H
#define INIT_STATE_H

#include <QState>
#include "supervisor/SupervisorContext.h"

class SupervisorContext;

/**
 * @brief 初始化状态
 * 负责加载配置、初始化组件
 */
class InitState : public QState
{
    Q_OBJECT

public:
    explicit InitState(SupervisorContext* context, QState* parent = nullptr);

signals:
    void initialized();

protected:
    void onEntry(QEvent* event) override;
    void onExit(QEvent* event) override;

private slots:
    void onConfigLoaded();
    void onComponentsInitialized();

private:
    SupervisorContext* m_context;
    bool m_configLoaded;
    bool m_componentsInitialized;
};

#endif // INIT_STATE_H
