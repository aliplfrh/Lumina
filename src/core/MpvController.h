#pragma once

#include <QObject>
#include <QStringList>
#include <QVariant>
#include <atomic>
#include <memory>
#include <mpv/client.h>

struct MpvHandleDeleter
{
    void operator()(mpv_handle *handle) const noexcept;
};

// Shared only to keep the core alive until Qt has destroyed the GL renderer.
using MpvHandle = std::shared_ptr<mpv_handle>;

class MpvController : public QObject
{
    Q_OBJECT
public:
    explicit MpvController(bool headless = false, QObject *parent = nullptr);
    ~MpvController() override;

    MpvHandle handle() const { return m_handle; }
    void command(const QStringList &arguments);
    void openFile(const QString &path);
    void requestAlbumArt();
    void setProperty(const QString &name, const QString &value);
    void setLogLevel(const QString &level);
    // Synchronous read of a property as a node; empty when unavailable.
    QVariant property(const QString &name) const;

signals:
    void propertyChanged(const QString &name, const QVariant &value);
    void fileStarted();
    void fileLoaded();
    void playbackRestarted();
    void albumArtReady(const QString &url);
    void eofReached();
    void errorOccurred(const QString &message);
    void shutdownRequested();

private:
    static void wakeup(void *context);
    void drainEvents();
    void observe(const char *name, mpv_format format);

    MpvHandle m_handle;
    std::atomic_bool m_wakeupPending{false};
    quint64 m_nextRequest = 1;
    quint64 m_artRequest = 0;
};
