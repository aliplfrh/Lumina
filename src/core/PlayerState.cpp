#include "PlayerState.h"
#include "MpvController.h"

PlayerState::PlayerState(MpvController &controller, QObject *parent)
    : QObject(parent), m_controller(controller)
{
    connect(&controller, &MpvController::propertyChanged, this,
        [this](const QString &name, const QVariant &value) {
            if (name == "pause" && m_paused != value.toBool()) {
                m_paused = value.toBool();
                emit pausedChanged();
            } else if (name == "time-pos" && m_position != value.toDouble()) {
                m_position = value.toDouble();
                emit positionChanged();
            } else if (name == "duration" && m_duration != value.toDouble()) {
                m_duration = value.toDouble();
                emit durationChanged();
            } else if (name == "media-title" && m_title != value.toString()) {
                m_title = value.toString();
                emit titleChanged();
            }
        });
    connect(&controller, &MpvController::errorOccurred, this, [this](const QString &message) {
        m_error = message;
        emit errorChanged();
    });
}

void PlayerState::togglePause()
{
    m_controller.command({"cycle", "pause"});
}

void PlayerState::openFile(const QString &path)
{
    m_error.clear();
    emit errorChanged();
    m_controller.openFile(path);
}
