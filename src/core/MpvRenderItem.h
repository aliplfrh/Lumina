#pragma once

#include "MpvController.h"

#include <QQuickFramebufferObject>
#include <atomic>
#include <memory>

struct RenderMetrics
{
    std::atomic_int newFrames{0};
    std::atomic_int renderCalls{0};
    std::atomic_int renderErrors{0};
    std::atomic_bool renderThreadIsSeparate{false};
};

class RenderNotifier : public QObject
{
    Q_OBJECT
signals:
    void updateRequested();
};

class MpvRenderItem : public QQuickFramebufferObject
{
    Q_OBJECT
public:
    explicit MpvRenderItem(QQuickItem *parent = nullptr);
    void attach(MpvHandle handle);
    Renderer *createRenderer() const override;
    std::shared_ptr<RenderMetrics> metrics() const { return m_metrics; }

signals:
    void rendererReady();
    void rendererFailed(const QString &message);

private:
    MpvHandle m_handle;
    std::shared_ptr<RenderMetrics> m_metrics = std::make_shared<RenderMetrics>();
};
