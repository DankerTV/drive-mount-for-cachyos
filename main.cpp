#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QProcess>
#include <QRegularExpression>
#include <QVariantList>
#include <QFileInfo>
#include <QTemporaryFile>
#include <algorithm>
#include <unistd.h>

class AutomountBackend : public QObject {
    Q_OBJECT
    Q_PROPERTY(QVariantList drives READ drives NOTIFY drivesChanged)
    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)
    Q_PROPERTY(QString status READ status NOTIFY statusChanged)
public:
    explicit AutomountBackend(QObject *parent = nullptr) : QObject(parent) { refresh(); }
    QVariantList drives() const { return m_drives; }
    bool busy() const { return m_busy; }
    QString status() const { return m_status; }

    Q_INVOKABLE void refresh() {
        QProcess p;
        p.start(QStringLiteral("lsblk"), {QStringLiteral("--json"), QStringLiteral("--paths"),
            QStringLiteral("--bytes"), QStringLiteral("--output"),
            QStringLiteral("NAME,TYPE,FSTYPE,LABEL,UUID,SIZE,MOUNTPOINTS")});
        if (!p.waitForFinished(5000) || p.exitCode() != 0) {
            setStatus(QStringLiteral("Could not read drive information."));
            return;
        }
        const auto doc = QJsonDocument::fromJson(p.readAllStandardOutput());
        m_drives.clear();
        const auto roots = doc.object().value(QStringLiteral("blockdevices")).toArray();
        for (const auto &value : roots) collect(value.toObject());
        emit drivesChanged();
        setStatus(m_drives.isEmpty()
            ? QStringLiteral("No unmounted formatted drives are available.")
            : QStringLiteral("Choose a drive to continue."));
    }

    Q_INVOKABLE QString suggestedPath(const QString &label) const {
        QString part = label.toLower().normalized(QString::NormalizationForm_KD);
        part.replace(QRegularExpression(QStringLiteral("[^a-z0-9]+")), QStringLiteral("-"));
        part.remove(QRegularExpression(QStringLiteral("^-|-$")));
        if (part.isEmpty()) part = QStringLiteral("storage");
        return QStringLiteral("/mnt/%1").arg(part.left(32));
    }

    Q_INVOKABLE void setup(const QString &uuid, const QString &mountpoint) {
        if (m_busy) return;
        const auto it = std::find_if(m_drives.cbegin(), m_drives.cend(), [&](const QVariant &v) {
            return v.toMap().value(QStringLiteral("uuid")).toString() == uuid;
        });
        if (it == m_drives.cend()) { emit setupFinished(false, QStringLiteral("Refresh the drive list and select the drive again.")); return; }
        const auto drive = it->toMap();
        const QString path = mountpoint.trimmed();
        static const QRegularExpression safePath(QStringLiteral("^/mnt/[A-Za-z0-9._/-]+$"));
        if (!safePath.match(path).hasMatch() || path.contains(QStringLiteral("..")) || path.endsWith('/')) {
            emit setupFinished(false, QStringLiteral("Choose a simple folder path under /mnt, such as /mnt/games."));
            return;
        }
        QFile embeddedHelper(QStringLiteral(":/cachyos-automount/apply-mount.sh"));
        if (!embeddedHelper.open(QIODevice::ReadOnly)) {
            emit setupFinished(false, QStringLiteral("The setup component is missing from this app build.")); return;
        }
        const QByteArray helperData = embeddedHelper.readAll();
        m_helperFile = new QTemporaryFile(this);
        m_helperFile->setAutoRemove(true);
        if (!m_helperFile->open() || m_helperFile->write(helperData) != helperData.size()
            || !m_helperFile->flush()
            || !m_helperFile->setPermissions(QFile::ReadOwner | QFile::WriteOwner
                                               | QFile::ReadUser | QFile::ReadGroup | QFile::ReadOther)) {
            m_helperFile->deleteLater(); m_helperFile = nullptr;
            emit setupFinished(false, QStringLiteral("Could not prepare the setup component.")); return;
        }
        QString fs = drive.value(QStringLiteral("fstype")).toString();
        if (fs == QStringLiteral("ntfs")) fs = QStringLiteral("ntfs3");
        QStringList args{QStringLiteral("/usr/bin/bash"), m_helperFile->fileName(), uuid, path, fs,
                         QString::number(::getuid()), QString::number(::getgid())};
        m_busy = true; emit busyChanged(); setStatus(QStringLiteral("Requesting approval and setting up the drive…"));
        m_process = new QProcess(this);
        connect(m_process, &QProcess::finished, this, [this](int code, QProcess::ExitStatus) {
            const QString detail = QString::fromLocal8Bit(m_process->readAllStandardError()).trimmed();
            m_process->deleteLater(); m_process = nullptr;
            if (m_helperFile) { m_helperFile->deleteLater(); m_helperFile = nullptr; }
            m_busy = false; emit busyChanged();
            if (code == 0) {
                setStatus(QStringLiteral("Drive set up successfully."));
                emit setupFinished(true, QStringLiteral("Your drive will be ready at startup."));
            } else {
                const QString message = detail.isEmpty()
                    ? QStringLiteral("Setup was cancelled or could not be completed. No mount was enabled.")
                    : detail;
                setStatus(message); emit setupFinished(false, message);
            }
        });
        connect(m_process, &QProcess::errorOccurred, this, [this](QProcess::ProcessError) {
            if (!m_process) return;
            const QString message = QStringLiteral("Could not open the administrator approval dialog.");
            m_process->deleteLater(); m_process = nullptr;
            if (m_helperFile) { m_helperFile->deleteLater(); m_helperFile = nullptr; }
            m_busy = false;
            emit busyChanged(); setStatus(message); emit setupFinished(false, message);
        });
        m_process->start(QStringLiteral("pkexec"), args);
    }

signals:
    void drivesChanged();
    void busyChanged();
    void statusChanged();
    void setupFinished(bool success, const QString &message);

private:
    void collect(const QJsonObject &node) {
        const QString type = node.value(QStringLiteral("type")).toString();
        const QString uuid = node.value(QStringLiteral("uuid")).toString();
        const QString fs = node.value(QStringLiteral("fstype")).toString();
        const QString lowerFs = fs.toLower();
        bool mounted = false;
        const auto mounts = node.value(QStringLiteral("mountpoints")).toArray();
        for (const auto &m : mounts) if (!m.toString().isEmpty()) mounted = true;
        if ((type == QStringLiteral("part") || type == QStringLiteral("lvm") || type == QStringLiteral("crypt"))
            && !uuid.isEmpty() && !fs.isEmpty() && !mounted) {
            if (lowerFs == QStringLiteral("swap") || lowerFs == QStringLiteral("crypto_luks")
                || lowerFs == QStringLiteral("lvm2_member") || lowerFs == QStringLiteral("linux_raid_member")) {
                for (const auto &child : node.value(QStringLiteral("children")).toArray()) collect(child.toObject());
                return;
            }
            QVariantMap d;
            d.insert(QStringLiteral("name"), node.value(QStringLiteral("label")).toString().isEmpty()
                ? QStringLiteral("Storage drive") : node.value(QStringLiteral("label")).toString());
            d.insert(QStringLiteral("device"), node.value(QStringLiteral("name")).toString());
            d.insert(QStringLiteral("uuid"), uuid);
            d.insert(QStringLiteral("fstype"), fs);
            const double bytes = node.value(QStringLiteral("size")).toDouble();
            d.insert(QStringLiteral("size"), bytes >= 1e12 ? QString::number(bytes / 1e12, 'f', 1) + QStringLiteral(" TB")
                : QString::number(bytes / 1e9, 'f', 0) + QStringLiteral(" GB"));
            d.insert(QStringLiteral("kind"), fs == QStringLiteral("ntfs") || fs == QStringLiteral("ntfs3")
                ? QStringLiteral("Windows drive") : QStringLiteral("Data drive"));
            m_drives.append(d);
        }
        for (const auto &child : node.value(QStringLiteral("children")).toArray()) collect(child.toObject());
    }
    void setStatus(const QString &s) { if (m_status == s) return; m_status = s; emit statusChanged(); }
    QVariantList m_drives;
    QString m_status;
    bool m_busy = false;
    QProcess *m_process = nullptr;
    QTemporaryFile *m_helperFile = nullptr;
};

int main(int argc, char *argv[]) {
    QGuiApplication app(argc, argv);
    QQuickStyle::setStyle(QStringLiteral("Basic"));
    app.setApplicationName(QStringLiteral("CachyOS Drive Mount"));
    AutomountBackend backend;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("backend"), &backend);
    engine.loadFromModule(QStringLiteral("CachyAutomount"), QStringLiteral("Main"));
    if (engine.rootObjects().isEmpty()) return 1;
    return app.exec();
}

#include "main.moc"
