#include "MpvRenderItem.h"

#include <QCoreApplication>
#include <QOpenGLContext>
#include <QOpenGLFramebufferObject>
#include <QOpenGLFunctions>
#include <QQuickOpenGLUtils>
#include <QQuickWindow>
#include <QThread>
#include <mpv/render_gl.h>

namespace {
class MpvRenderer final : public QQuickFramebufferObject::Renderer
{
public:
    MpvRenderer(MpvRenderItem *item, MpvHandle handle, std::shared_ptr<RenderMetrics> metrics)
        : m_handle(std::move(handle)), m_metrics(std::move(metrics)),
          m_window(item->window())
    {
        // Renderer-owned notifier outlives all registered callbacks. The queued
        // connection is removed automatically if the QML item is destroyed.
        m_requestFrame = QObject::connect(&m_notifier, &RenderNotifier::updateRequested,
            item, [item] { item->update(); if (item->window()) item->window()->update(); },
            Qt::QueuedConnection);

        mpv_opengl_init_params gl{getProcAddress, QOpenGLContext::currentContext()};
        mpv_render_param parameters[] = {
            {MPV_RENDER_PARAM_API_TYPE, const_cast<char *>(MPV_RENDER_API_TYPE_OPENGL)},
            {MPV_RENDER_PARAM_OPENGL_INIT_PARAMS, &gl},
            {MPV_RENDER_PARAM_INVALID, nullptr}
        };
        const int result = mpv_render_context_create(&m_context, m_handle.get(), parameters);
        m_metrics->renderThreadIsSeparate.store(QThread::currentThread() != item->thread());
        if (result < 0) {
            const auto message = QString::fromUtf8(mpv_error_string(result));
            QMetaObject::invokeMethod(item, [item, message] { emit item->rendererFailed(message); },
                                      Qt::QueuedConnection);
            return;
        }
        mpv_render_context_set_update_callback(m_context, requestUpdate, this);
        m_swapConnection = QObject::connect(m_window, &QQuickWindow::frameSwapped,
            m_window, [this] { mpv_render_context_report_swap(m_context); }, Qt::DirectConnection);
        QMetaObject::invokeMethod(item, [item] { emit item->rendererReady(); }, Qt::QueuedConnection);
        QQuickOpenGLUtils::resetOpenGLState();
    }

    ~MpvRenderer() override
    {
        QObject::disconnect(m_swapConnection);
        if (m_context) {
            mpv_render_context_set_update_callback(m_context, nullptr, nullptr);
            mpv_render_context_free(m_context);
        }
        QObject::disconnect(m_requestFrame);
    }

    QOpenGLFramebufferObject *createFramebufferObject(const QSize &size) override
    {
        QOpenGLFramebufferObjectFormat format;
        format.setAttachment(QOpenGLFramebufferObject::CombinedDepthStencil);
        format.setInternalTextureFormat(GL_RGBA8);
        return new QOpenGLFramebufferObject(size, format);
    }

    void render() override
    {
        QQuickOpenGLUtils::resetOpenGLState();
        if (!m_context) {
            auto *gl = QOpenGLContext::currentContext()->functions();
            gl->glClearColor(0, 0, 0, 1);
            gl->glClear(GL_COLOR_BUFFER_BIT);
            return;
        }
        const auto flags = mpv_render_context_update(m_context);
        const auto *fbo = framebufferObject();
        mpv_opengl_fbo target{static_cast<int>(fbo->handle()), fbo->width(), fbo->height(), GL_RGBA8};
        int flip = 1;
        int block = 0;
        mpv_render_param parameters[] = {
            {MPV_RENDER_PARAM_OPENGL_FBO, &target},
            {MPV_RENDER_PARAM_FLIP_Y, &flip},
            {MPV_RENDER_PARAM_BLOCK_FOR_TARGET_TIME, &block},
            {MPV_RENDER_PARAM_INVALID, nullptr}
        };
        const int result = mpv_render_context_render(m_context, parameters);
        if (result < 0)
            ++m_metrics->renderErrors;
        else if ((flags & MPV_RENDER_UPDATE_FRAME) != 0)
            ++m_metrics->newFrames;
        ++m_metrics->renderCalls;
        QQuickOpenGLUtils::resetOpenGLState();
    }

private:
    static void *getProcAddress(void *context, const char *name)
    {
        return reinterpret_cast<void *>(static_cast<QOpenGLContext *>(context)->getProcAddress(name));
    }

    static void requestUpdate(void *context)
    {
        auto *self = static_cast<MpvRenderer *>(context);
        // Signal emission is thread safe; the item receives it on the GUI thread.
        emit self->m_notifier.updateRequested();
    }

    MpvHandle m_handle;
    std::shared_ptr<RenderMetrics> m_metrics;
    RenderNotifier m_notifier;
    QQuickWindow *m_window;
    mpv_render_context *m_context = nullptr;
    QMetaObject::Connection m_requestFrame;
    QMetaObject::Connection m_swapConnection;
};
}

MpvRenderItem::MpvRenderItem(QQuickItem *parent) : QQuickFramebufferObject(parent)
{
    setMirrorVertically(true);
}

void MpvRenderItem::attach(MpvHandle handle)
{
    m_handle = std::move(handle);
    update();
}

QQuickFramebufferObject::Renderer *MpvRenderItem::createRenderer() const
{
    if (!m_handle)
        return nullptr;
    return new MpvRenderer(const_cast<MpvRenderItem *>(this), m_handle, m_metrics);
}
