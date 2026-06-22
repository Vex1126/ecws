#ifndef SINGLETON_H
#define SINGLETON_H

#include <QMutex>
#include <QScopedPointer>

/**
 * @brief 线程安全的单例模板
 */
template<typename T>
class Singleton
{
public:
    static T& instance()
    {
        static QMutex mutex;
        QMutexLocker locker(&mutex);
        
        static QScopedPointer<T> instance;
        if (instance.isNull()) {
            instance.reset(new T());
        }
        
        return *instance;
    }

private:
    Singleton() = delete;
    ~Singleton() = delete;
    Singleton(const Singleton&) = delete;
    Singleton& operator=(const Singleton&) = delete;
};

#endif // SINGLETON_H
