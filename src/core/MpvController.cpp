#include "MpvController.h"

#include <QDebug>
#include <QBuffer>
#include <QImage>
#include <QThread>
#include <QUrl>
#include <stdexcept>
#include <vector>

namespace {
constexpr quint64 artFlag = quint64(1) << 63;

QVariant nodeValue(const mpv_node &node)
{
    switch (node.format) {
    case MPV_FORMAT_STRING: return QString::fromUtf8(node.u.string);
    case MPV_FORMAT_FLAG: return node.u.flag != 0;
    case MPV_FORMAT_DOUBLE: return node.u.double_;
    case MPV_FORMAT_INT64: return QVariant::fromValue(node.u.int64);
    case MPV_FORMAT_NODE_ARRAY: {
        QVariantList values;
        for (int i = 0; node.u.list && i < node.u.list->num; ++i)
            values.append(nodeValue(node.u.list->values[i]));
        return values;
    }
    case MPV_FORMAT_NODE_MAP: {
        QVariantMap values;
        for (int i = 0; node.u.list && i < node.u.list->num; ++i)
            values.insert(QString::fromUtf8(node.u.list->keys[i]), nodeValue(node.u.list->values[i]));
        return values;
    }
    default: return {};
    }
}

// Consume the borrowed pixel buffer before the next mpv_wait_event.
QString coverDataUrl(const mpv_node &result)
{
    const auto frame = nodeValue(result).toMap();
    const int w = frame.value("w").toInt(), h = frame.value("h").toInt();
    const int stride = frame.value("stride").toInt();
    const mpv_byte_array *data = nullptr;
    if (result.format == MPV_FORMAT_NODE_MAP && result.u.list) {
        for (int i = 0; i < result.u.list->num; ++i) {
            const auto &field = result.u.list->values[i];
            if (field.format == MPV_FORMAT_BYTE_ARRAY && qstrcmp(result.u.list->keys[i], "data") == 0)
                data = field.u.ba;
        }
    }
    if (frame.value("format") != "bgr0" || w <= 0 || h <= 0 ||
        !data || !data->data || stride < qint64(w) * 4 || quint64(stride) * h > data->size)
        return {};
    QImage image(static_cast<const uchar *>(data->data), w, h, stride, QImage::Format_RGB32);
    if (w > 768 || h > 768)
        image = image.scaled(768, 768, Qt::KeepAspectRatio, Qt::SmoothTransformation);
    QBuffer buffer;
    buffer.open(QIODevice::WriteOnly);
    if (!image.save(&buffer, "JPEG", 90))
        return {};
    return QStringLiteral("data:image/jpeg;base64,") + QString::fromLatin1(buffer.data().toBase64());
}

void check(int result, const char *operation)
{
    if (result < 0) {
        throw std::runtime_error(std::string(operation) + ": " + mpv_error_string(result));
    }
}
}

void MpvHandleDeleter::operator()(mpv_handle *handle) const noexcept
{
    if (handle)
        mpv_terminate_destroy(handle);
}

MpvController::MpvController(bool headless, QObject *parent)
    : QObject(parent), m_handle(mpv_create(), MpvHandleDeleter{})
{
    if (!m_handle)
        throw std::runtime_error("mpv_create failed");
    auto option = [this](const char *key, const char *value) {
        check(mpv_set_option_string(m_handle.get(), key, value), key);
    };
    // M0 is isolated from user configuration so the spike is reproducible.
    option("config", "no");
    option("vo", headless ? "null" : "libmpv");
    option("hwdec", "auto-safe");
    option("idle", "yes");
    option("keep-open", "yes");
    option("force-window", "no");
    option("osc", "no");
    option("osd-bar", "no");
    option("input-default-bindings", "no");
    option("input-vo-keyboard", "no");
    option("cursor-autohide", "no");
    option("save-position-on-quit", "no");
    // No blocking wait for the video clock on Qt's rendering thread (render.h).
    option("video-timing-offset", "0");
    if (headless)
        option("ao", "null");
    check(mpv_initialize(m_handle.get()), "mpv_initialize");
    check(mpv_request_log_messages(m_handle.get(), "warn"), "mpv_request_log_messages");
    observe("pause", MPV_FORMAT_FLAG);
    observe("eof-reached", MPV_FORMAT_FLAG);
    observe("time-pos", MPV_FORMAT_DOUBLE);
    observe("duration", MPV_FORMAT_DOUBLE);
    observe("media-title", MPV_FORMAT_STRING);
    observe("metadata", MPV_FORMAT_NODE);
    observe("hwdec-current", MPV_FORMAT_STRING);
    observe("mpv-version", MPV_FORMAT_STRING);
    observe("frame-drop-count", MPV_FORMAT_INT64);
    observe("idle-active", MPV_FORMAT_FLAG);
    observe("volume", MPV_FORMAT_DOUBLE);
    observe("mute", MPV_FORMAT_FLAG);
    observe("speed", MPV_FORMAT_DOUBLE);
    observe("paused-for-cache", MPV_FORMAT_FLAG);
    observe("playlist", MPV_FORMAT_NODE);
    observe("track-list", MPV_FORMAT_NODE);
    // Display size drives the player window aspect (S1 window sizing).
    // dwidth/dheight are aliases for video-out-params/dw|dh; observing the node
    // is reliable where sub-property observation is not.
    observe("video-out-params", MPV_FORMAT_NODE);
    mpv_set_wakeup_callback(m_handle.get(), wakeup, this);
}

MpvController::~MpvController()
{
    mpv_set_wakeup_callback(m_handle.get(), nullptr, nullptr);
}

void MpvController::observe(const char *name, mpv_format format)
{
    check(mpv_observe_property(m_handle.get(), 0, name, format), name);
}

void MpvController::wakeup(void *context)
{
    auto *self = static_cast<MpvController *>(context);
    if (!self->m_wakeupPending.exchange(true))
        QMetaObject::invokeMethod(self, &MpvController::drainEvents, Qt::QueuedConnection);
}

void MpvController::command(const QStringList &arguments)
{
    Q_ASSERT(QThread::currentThread() == thread());
    if (arguments.isEmpty()) {
        emit errorOccurred(tr("The playback command is empty."));
        return;
    }
    std::vector<QByteArray> storage;
    storage.reserve(static_cast<size_t>(arguments.size()));
    for (const auto &argument : arguments)
        storage.push_back(argument.toUtf8());
    std::vector<const char *> pointers;
    pointers.reserve(storage.size() + 1);
    for (const auto &argument : storage)
        pointers.push_back(argument.constData());
    pointers.push_back(nullptr);
    const int result = mpv_command_async(m_handle.get(), m_nextRequest++, pointers.data());
    if (result < 0)
        emit errorOccurred(tr("Playback command failed: %1").arg(QString::fromUtf8(mpv_error_string(result))));
}

void MpvController::requestAlbumArt()
{
    const char *args[] = {"screenshot-raw", "video", nullptr};
    m_artRequest = artFlag | m_nextRequest++;
    mpv_command_async(m_handle.get(), m_artRequest, args);
}

void MpvController::openFile(const QString &path)
{
    const QUrl url(path);
    command({"loadfile", url.isLocalFile() ? url.toLocalFile() : path, "replace"});
}

void MpvController::setProperty(const QString &name, const QString &value)
{
    Q_ASSERT(QThread::currentThread() == thread());
    if (!m_handle || name.isEmpty())
        return;
    const QByteArray key = name.toUtf8();
    const QByteArray val = value.toUtf8();
    const int rc = mpv_set_property_string(m_handle.get(), key.constData(), val.constData());
    if (rc < 0)
        qWarning().noquote() << QStringLiteral("mpv set %1=%2: %3")
            .arg(name, value, QString::fromUtf8(mpv_error_string(rc)));
}

void MpvController::setLogLevel(const QString &level)
{
    Q_ASSERT(QThread::currentThread() == thread());
    if (!m_handle)
        return;
    const QByteArray encoded = (level.isEmpty() ? QStringLiteral("no") : level).toUtf8();
    mpv_request_log_messages(m_handle.get(), encoded.constData());
}

QVariant MpvController::property(const QString &name) const
{
    if (!m_handle)
        return {};
    mpv_node node{};
    const auto encoded = name.toUtf8();
    if (mpv_get_property(m_handle.get(), encoded.constData(), MPV_FORMAT_NODE, &node) < 0)
        return {};
    const QVariant value = nodeValue(node);
    mpv_free_node_contents(&node);
    return value;
}

void MpvController::drainEvents()
{
    Q_ASSERT(QThread::currentThread() == thread());
    m_wakeupPending.store(false);
    while (true) {
        const auto *event = mpv_wait_event(m_handle.get(), 0);
        if (event->event_id == MPV_EVENT_NONE)
            break;
        switch (event->event_id) {
        case MPV_EVENT_START_FILE:
            m_artRequest = 0;
            emit fileStarted();
            break;
        case MPV_EVENT_PLAYBACK_RESTART:
            emit playbackRestarted();
            break;
        case MPV_EVENT_PROPERTY_CHANGE: {
            const auto *property = static_cast<mpv_event_property *>(event->data);
            if (!property->data) {
                emit propertyChanged(QString::fromUtf8(property->name), QVariant{});
                break;
            }
            QVariant value;
            switch (property->format) {
            case MPV_FORMAT_FLAG: value = *static_cast<int *>(property->data) != 0; break;
            case MPV_FORMAT_DOUBLE: value = *static_cast<double *>(property->data); break;
            case MPV_FORMAT_INT64: value = QVariant::fromValue(*static_cast<int64_t *>(property->data)); break;
            case MPV_FORMAT_STRING: value = QString::fromUtf8(*static_cast<char **>(property->data)); break;
            case MPV_FORMAT_NODE: value = nodeValue(*static_cast<mpv_node *>(property->data)); break;
            default: break;
            }
            if (value.isValid())
                emit propertyChanged(QString::fromUtf8(property->name), value);
            break;
        }
        case MPV_EVENT_FILE_LOADED:
            emit fileLoaded();
            break;
        case MPV_EVENT_VIDEO_RECONFIG:
            // The VO reconfigured: first frame, new file, crop or aspect
            // override. Re-read the display size so the window can follow it.
            if (const auto params = property(QStringLiteral("video-out-params"));
                params.isValid()) {
                emit propertyChanged(QStringLiteral("video-out-params"), params);
            }
            break;
        case MPV_EVENT_COMMAND_REPLY:
            if (event->reply_userdata & artFlag) {
                if (event->reply_userdata == m_artRequest && event->error >= 0 && event->data) {
                    const auto url = coverDataUrl(static_cast<mpv_event_command *>(event->data)->result);
                    if (!url.isEmpty())
                        emit albumArtReady(url);
                }
                break;
            }
            if (event->error < 0)
                emit errorOccurred(tr("Playback command failed: %1").arg(QString::fromUtf8(mpv_error_string(event->error))));
            break;
        case MPV_EVENT_END_FILE: {
            const auto *end = static_cast<mpv_event_end_file *>(event->data);
            if (end->reason == MPV_END_FILE_REASON_ERROR)
                emit errorOccurred(tr("Could not play this file: %1").arg(QString::fromUtf8(mpv_error_string(end->error))));
            else if (end->reason == MPV_END_FILE_REASON_EOF)
                emit eofReached();
            break;
        }
        case MPV_EVENT_LOG_MESSAGE: {
            const auto *log = static_cast<mpv_event_log_message *>(event->data);
            qWarning().noquote() << QStringLiteral("mpv/%1: %2")
                .arg(QString::fromUtf8(log->prefix), QString::fromUtf8(log->text).trimmed());
            break;
        }
        case MPV_EVENT_SHUTDOWN:
            emit shutdownRequested();
            break;
        default:
            break;
        }
    }
}
