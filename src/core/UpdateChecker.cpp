#include "UpdateChecker.h"

#include <QCoreApplication>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QUrl>

namespace {

constexpr const char *kReleasesApi = "https://api.github.com/repos/aliplfrh/Lumina/releases?per_page=10";
constexpr const char *kReleasesPage = "https://github.com/aliplfrh/Lumina/releases";

struct ParsedVersion {
    int major = 0;
    int minor = 0;
    int patch = 0;
    QString prerelease;
    bool valid = false;
};

ParsedVersion parseVersion(QString raw)
{
    ParsedVersion out;
    raw = raw.trimmed();
    if (raw.startsWith(QLatin1Char('v'), Qt::CaseInsensitive))
        raw.remove(0, 1);

    const int plusIdx = raw.indexOf(QLatin1Char('+'));
    if (plusIdx >= 0)
        raw = raw.left(plusIdx);

    const int dashIdx = raw.indexOf(QLatin1Char('-'));
    if (dashIdx >= 0) {
        out.prerelease = raw.mid(dashIdx + 1).trimmed();
        raw = raw.left(dashIdx);
    }

    const QStringList parts = raw.split(QLatin1Char('.'));
    if (parts.isEmpty() || parts.size() > 3)
        return out;

    bool ok0 = false, ok1 = true, ok2 = true;
    out.major = parts[0].toInt(&ok0);
    if (parts.size() >= 2)
        out.minor = parts[1].toInt(&ok1);
    if (parts.size() >= 3)
        out.patch = parts[2].toInt(&ok2);

    out.valid = ok0 && ok1 && ok2 && out.major >= 0 && out.minor >= 0 && out.patch >= 0;
    return out;
}

} // namespace

UpdateChecker::UpdateChecker(const QString &currentVersion, QObject *parent)
    : QObject(parent)
    , m_currentVersion(currentVersion.isEmpty() ? QCoreApplication::applicationVersion() : currentVersion)
{
    if (m_currentVersion.isEmpty())
        m_currentVersion = QStringLiteral("0.1.3");
}

QString UpdateChecker::latestUrl() const
{
    return m_latestUrl.isEmpty() ? QString::fromLatin1(kReleasesPage) : m_latestUrl;
}

int UpdateChecker::compareVersions(const QString &a, const QString &b)
{
    const ParsedVersion va = parseVersion(a);
    const ParsedVersion vb = parseVersion(b);
    if (!va.valid && !vb.valid)
        return 0;
    if (!va.valid)
        return -1;
    if (!vb.valid)
        return 1;

    if (va.major != vb.major) return va.major < vb.major ? -1 : 1;
    if (va.minor != vb.minor) return va.minor < vb.minor ? -1 : 1;
    if (va.patch != vb.patch) return va.patch < vb.patch ? -1 : 1;

    const bool aPre = !va.prerelease.isEmpty();
    const bool bPre = !vb.prerelease.isEmpty();
    if (aPre != bPre)
        return aPre ? -1 : 1;
    if (aPre && bPre) {
        const int cmp = QString::compare(va.prerelease, vb.prerelease, Qt::CaseInsensitive);
        return cmp < 0 ? -1 : (cmp > 0 ? 1 : 0);
    }
    return 0;
}

UpdateChecker::ReleaseInfo UpdateChecker::parseLatestRelease(const QByteArray &jsonPayload)
{
    const QJsonDocument doc = QJsonDocument::fromJson(jsonPayload);
    QJsonArray releases;
    if (doc.isArray()) {
        releases = doc.array();
    } else if (doc.isObject()) {
        releases.append(doc.object());
    } else {
        return {};
    }

    ReleaseInfo best;
    for (const QJsonValue &entry : releases) {
        if (!entry.isObject())
            continue;
        const QJsonObject obj = entry.toObject();
        if (obj.value(QStringLiteral("draft")).toBool(false))
            continue;
        QString tag = obj.value(QStringLiteral("tag_name")).toString().trimmed();
        if (tag.isEmpty())
            continue;
        if (!parseVersion(tag).valid)
            continue;
        if (tag.startsWith(QLatin1Char('v'), Qt::CaseInsensitive))
            tag.remove(0, 1);

        if (!best.valid || compareVersions(tag, best.version) > 0) {
            best.version = tag;
            best.htmlUrl = obj.value(QStringLiteral("html_url")).toString().trimmed();
            best.notes = obj.value(QStringLiteral("body")).toString().trimmed();
            best.prerelease = obj.value(QStringLiteral("prerelease")).toBool(false);
            best.valid = true;
        }
    }
    return best;
}

void UpdateChecker::checkForUpdates()
{
    if (m_status == QStringLiteral("checking"))
        return;

    if (!m_network)
        m_network = new QNetworkAccessManager(this);

    setState(QStringLiteral("checking"));

    QNetworkRequest req{QUrl(QString::fromLatin1(kReleasesApi))};
    req.setRawHeader("Accept", "application/vnd.github+json");
    req.setRawHeader("User-Agent", ("Lumina/" + m_currentVersion).toUtf8());
    req.setTransferTimeout(15000);

    QNetworkReply *reply = m_network->get(req);
    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        const auto error = reply->error();
        const int httpStatus = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        const QByteArray payload = reply->readAll();
        const QString errorText = reply->errorString();
        reply->deleteLater();

        if (error != QNetworkReply::NoError) {
            if (httpStatus == 403) {
                setState(QStringLiteral("error"), {}, {}, {}, false,
                         tr("GitHub API rate limit reached. Try again later."));
            } else {
                setState(QStringLiteral("error"), {}, {}, {}, false,
                         tr("Could not reach GitHub: %1").arg(errorText));
            }
            return;
        }

        const ReleaseInfo latest = parseLatestRelease(payload);
        if (!latest.valid) {
            setState(QStringLiteral("error"), {}, {}, {}, false,
                     tr("No published releases were found."));
            return;
        }

        if (compareVersions(latest.version, m_currentVersion) > 0) {
            setState(QStringLiteral("updateAvailable"),
                     latest.version, latest.htmlUrl, latest.notes, latest.prerelease);
        } else {
            setState(QStringLiteral("upToDate"),
                     latest.version, latest.htmlUrl, latest.notes, latest.prerelease);
        }
    });
}

void UpdateChecker::setState(const QString &status,
                             const QString &latestVersion,
                             const QString &latestUrl,
                             const QString &notes,
                             bool prerelease,
                             const QString &error)
{
    m_status = status;
    m_latestVersion = latestVersion;
    m_latestUrl = latestUrl;
    m_releaseNotes = notes;
    m_isPrerelease = prerelease;
    m_errorMessage = error;
    emit stateChanged();
}
