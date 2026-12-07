#pragma once

// [AI-generated, Claude (Anthropic)]
#include <QCryptographicHash>
#include <QFile>
#include <QObject>
#include <QPointer>
#include <QString>

class QNetworkAccessManager;
class QNetworkReply;

namespace mixxx {

/// The two small ONNX models of "Beat This!" (Foscarin, Schlüter, Widmer,
/// ISMIR 2024, MIT): the log-mel front end and the beat model. About 10 MB,
/// downloaded once into the app's storage, checked with a sha256.
class BeatThisModels : public QObject {
    Q_OBJECT
  public:
    explicit BeatThisModels(QObject* pParent = nullptr);
    ~BeatThisModels() override;

    static QString modelDir();
    static QString melModelPath();
    static QString beatModelPath();
    static bool isInstalled();
    static qint64 downloadSize();
    static void remove();

    void download();
    void cancelDownload();
    bool isDownloading() const {
        return m_pReply != nullptr;
    }

  signals:
    void downloadProgress(qint64 received, qint64 total);
    /// Emitted with an empty error on success
    void downloadFinished(const QString& error);

  private:
    void downloadNextFile();
    void finishDownload(const QString& error);

    QNetworkAccessManager* m_pNetwork;
    QPointer<QNetworkReply> m_pReply;
    int m_fileIndex;
    qint64 m_receivedBefore;
    QFile m_file;
    QCryptographicHash m_hash;
};

} // namespace mixxx
