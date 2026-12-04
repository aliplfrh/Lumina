#pragma once

#include <QObject>
#include <QString>

class MpvController;

class PlayerState : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool paused READ paused NOTIFY pausedChanged)
    Q_PROPERTY(double position READ position NOTIFY positionChanged)
    Q_PROPERTY(double duration READ duration NOTIFY durationChanged)
    Q_PROPERTY(QString title READ title NOTIFY titleChanged)
    Q_PROPERTY(QString error READ error NOTIFY errorChanged)
public:
    explicit PlayerState(MpvController &controller, QObject *parent = nullptr);
    bool paused() const { return m_paused; }
    double position() const { return m_position; }
    double duration() const { return m_duration; }
    QString title() const { return m_title; }
    QString error() const { return m_error; }
    Q_INVOKABLE void togglePause();
    Q_INVOKABLE void openFile(const QString &path);

signals:
    void pausedChanged();
    void positionChanged();
    void durationChanged();
    void titleChanged();
    void errorChanged();

private:
    MpvController &m_controller;
    bool m_paused = false;
    double m_position = 0.0;
    double m_duration = 0.0;
    QString m_title;
    QString m_error;
};
