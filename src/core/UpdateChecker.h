#pragma once

#include <QByteArray>
#include <QObject>
#include <QString>

class QNetworkAccessManager;

/* Checks GitHub Releases for newer Lumina builds on user request.
   Never phones home automatically unless the user clicks "Check for updates". */
class UpdateChecker : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString status READ status NOTIFY stateChanged)
    Q_PROPERTY(bool checking READ checking NOTIFY stateChanged)
    Q_PROPERTY(QString currentVersion READ currentVersion CONSTANT)
    Q_PROPERTY(QString latestVersion READ latestVersion NOTIFY stateChanged)
    Q_PROPERTY(QString latestUrl READ latestUrl NOTIFY stateChanged)
    Q_PROPERTY(QString releaseNotes READ releaseNotes NOTIFY stateChanged)
    Q_PROPERTY(bool isPrerelease READ isPrerelease NOTIFY stateChanged)
    Q_PROPERTY(QString errorMessage READ errorMessage NOTIFY stateChanged)
public:
    struct ReleaseInfo {
        QString version;
        QString htmlUrl;
        QString notes;
        bool prerelease = false;
        bool valid = false;
    };

    explicit UpdateChecker(const QString &currentVersion = QString(), QObject *parent = nullptr);

    QString status() const { return m_status; }
    bool checking() const { return m_status == QStringLiteral("checking"); }
    QString currentVersion() const { return m_currentVersion; }
    QString latestVersion() const { return m_latestVersion; }
    QString latestUrl() const;
    QString releaseNotes() const { return m_releaseNotes; }
    bool isPrerelease() const { return m_isPrerelease; }
    QString errorMessage() const { return m_errorMessage; }

    Q_INVOKABLE void checkForUpdates();

    /* Pure helpers exposed for unit testing.
       compareVersions returns -1 if a < b, 0 if a == b, +1 if a > b. */
    static int compareVersions(const QString &a, const QString &b);
    static ReleaseInfo parseLatestRelease(const QByteArray &jsonPayload);

signals:
    void stateChanged();

private:
    void setState(const QString &status,
                  const QString &latestVersion = QString(),
                  const QString &latestUrl = QString(),
                  const QString &notes = QString(),
                  bool prerelease = false,
                  const QString &error = QString());

    QNetworkAccessManager *m_network = nullptr;
    QString m_currentVersion;
    QString m_status = QStringLiteral("idle");
    QString m_latestVersion;
    QString m_latestUrl;
    QString m_releaseNotes;
    bool m_isPrerelease = false;
    QString m_errorMessage;
};
