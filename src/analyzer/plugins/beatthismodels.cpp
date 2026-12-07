#include "analyzer/plugins/beatthismodels.h"

// [AI-generated, Claude (Anthropic)]
#include <QDir>
#include <QFileInfo>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QStandardPaths>

#include "moc_beatthismodels.cpp"

namespace mixxx {

namespace {

// Models of github.com/danigb/beat-this-rs (MIT), the weights of
// github.com/CPJKU/beat_this (MIT). The sha256 makes the source safe to
// change: the app only accepts exactly these files.
const QString kBaseUrl = QStringLiteral(
        "https://raw.githubusercontent.com/danigb/beat-this-rs/main/models/");

struct ModelFile {
    const char* remoteName;
    const char* localName;
    qint64 size;
    const char* sha256;
};

const ModelFile kFiles[] = {
        {"mel_spectrogram.onnx",
                "mel_spectrogram.onnx",
                270742,
                "fdd59e65c515331308e4c8841edf99972deca646bdf6197744c2a5b7755e3de9"},
        {"beat_this_small.onnx",
                "beat_this_small.onnx",
                10555592,
                "a5f8d39d989f31859454ba27afe61c5317ca95e4d9373e6853e5361b8937172f"},
};
constexpr int kFileCount = 2;

} // namespace

BeatThisModels::BeatThisModels(QObject* pParent)
        : QObject(pParent),
          m_pNetwork(new QNetworkAccessManager(this)),
          m_fileIndex(0),
          m_receivedBefore(0),
          m_hash(QCryptographicHash::Sha256) {
}

BeatThisModels::~BeatThisModels() {
    cancelDownload();
}

// static
QString BeatThisModels::modelDir() {
    return QDir(QStandardPaths::writableLocation(QStandardPaths::AppLocalDataLocation))
            .filePath(QStringLiteral("beat-models/beat-this-small"));
}

// static
QString BeatThisModels::melModelPath() {
    return QDir(modelDir()).filePath(QString::fromLatin1(kFiles[0].localName));
}

// static
QString BeatThisModels::beatModelPath() {
    return QDir(modelDir()).filePath(QString::fromLatin1(kFiles[1].localName));
}

// static
bool BeatThisModels::isInstalled() {
    const QDir dir(modelDir());
    for (const auto& file : kFiles) {
        if (QFileInfo(dir.filePath(QString::fromLatin1(file.localName))).size() != file.size) {
            return false;
        }
    }
    return true;
}

// static
qint64 BeatThisModels::downloadSize() {
    qint64 size = 0;
    for (const auto& file : kFiles) {
        size += file.size;
    }
    return size;
}

// static
void BeatThisModels::remove() {
    QDir(modelDir()).removeRecursively();
}

void BeatThisModels::download() {
    if (m_pReply) {
        return;
    }
    m_fileIndex = 0;
    m_receivedBefore = 0;
    QDir().mkpath(modelDir());
    downloadNextFile();
}

void BeatThisModels::cancelDownload() {
    if (!m_pReply) {
        return;
    }
    QNetworkReply* pReply = m_pReply;
    m_pReply = nullptr;
    pReply->abort();
    pReply->deleteLater();
    m_file.close();
    m_file.remove();
    emit downloadFinished(QStringLiteral("canceled"));
}

void BeatThisModels::downloadNextFile() {
    const QDir dir(modelDir());
    while (m_fileIndex < kFileCount &&
            QFileInfo(dir.filePath(QString::fromLatin1(kFiles[m_fileIndex].localName))).size() ==
                    kFiles[m_fileIndex].size) {
        m_receivedBefore += kFiles[m_fileIndex].size;
        ++m_fileIndex;
    }
    if (m_fileIndex >= kFileCount) {
        finishDownload(QString());
        return;
    }
    const ModelFile& modelFile = kFiles[m_fileIndex];
    m_file.setFileName(dir.filePath(QString::fromLatin1(modelFile.localName) +
            QStringLiteral(".part")));
    if (!m_file.open(QIODevice::WriteOnly | QIODevice::Truncate)) {
        finishDownload(QStringLiteral("Unable to write %1").arg(m_file.fileName()));
        return;
    }
    m_hash.reset();
    QNetworkRequest request(QUrl(kBaseUrl + QString::fromLatin1(modelFile.remoteName)));
    request.setAttribute(QNetworkRequest::RedirectPolicyAttribute,
            QNetworkRequest::NoLessSafeRedirectPolicy);
    m_pReply = m_pNetwork->get(request);
    connect(m_pReply, &QNetworkReply::readyRead, this, [this]() {
        if (!m_pReply) {
            return;
        }
        const QByteArray data = m_pReply->readAll();
        m_file.write(data);
        m_hash.addData(data);
    });
    connect(m_pReply, &QNetworkReply::downloadProgress, this, [this](qint64 received, qint64) {
        emit downloadProgress(m_receivedBefore + received, downloadSize());
    });
    connect(m_pReply, &QNetworkReply::finished, this, [this]() {
        QNetworkReply* pReply = m_pReply;
        if (!pReply) {
            return; // canceled
        }
        m_pReply = nullptr;
        pReply->deleteLater();
        const QByteArray rest = pReply->readAll();
        m_file.write(rest);
        m_hash.addData(rest);
        m_file.close();
        const ModelFile& modelFile = kFiles[m_fileIndex];
        if (pReply->error() != QNetworkReply::NoError) {
            m_file.remove();
            finishDownload(pReply->errorString());
            return;
        }
        if (m_file.size() != modelFile.size ||
                m_hash.result().toHex() != QByteArray(modelFile.sha256)) {
            m_file.remove();
            finishDownload(QStringLiteral("The downloaded file is damaged"));
            return;
        }
        const QString path = QDir(modelDir()).filePath(QString::fromLatin1(modelFile.localName));
        QFile::remove(path);
        if (!m_file.rename(path)) {
            finishDownload(QStringLiteral("Unable to write %1").arg(path));
            return;
        }
        m_receivedBefore += modelFile.size;
        ++m_fileIndex;
        downloadNextFile();
    });
}

void BeatThisModels::finishDownload(const QString& error) {
    emit downloadFinished(error);
}

} // namespace mixxx
