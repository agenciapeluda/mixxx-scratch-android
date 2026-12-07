#pragma once

// [AI-generated, Claude (Anthropic)]
#include <QObject>
#include <QQmlEngine>
#include <QString>

namespace mixxx {
class BeatThisModels;

namespace qml {

/// The beat tracker with AI (Beat This!, dynamic beatgrid) for the settings
/// page of the library, exposed as the `Mixxx.BeatAI` singleton: download or
/// remove its models and choose whether the analysis uses it.
class QmlBeatAiProxy : public QObject {
    Q_OBJECT
    /// The models are on the phone
    Q_PROPERTY(bool installed READ installed NOTIFY installedChanged)
    Q_PROPERTY(bool downloading READ downloading NOTIFY downloadChanged)
    /// 0..1
    Q_PROPERTY(double downloadProgress READ downloadProgress NOTIFY downloadChanged)
    /// The analysis uses it (it is the chosen beat plugin and the models are
    /// installed)
    Q_PROPERTY(bool enabled READ enabled WRITE setEnabled NOTIFY settingsChanged)
    /// Only analyze with it while plugged in
    Q_PROPERTY(bool chargingOnly READ chargingOnly WRITE setChargingOnly NOTIFY settingsChanged)
    Q_PROPERTY(int modelSizeMb READ modelSizeMb CONSTANT)
    QML_NAMED_ELEMENT(BeatAI)
    QML_SINGLETON

  public:
    explicit QmlBeatAiProxy(QObject* pParent = nullptr);

    static QmlBeatAiProxy* create(QQmlEngine* pQmlEngine, QJSEngine* pJsEngine);

    bool installed() const;
    bool downloading() const;
    double downloadProgress() const {
        return m_downloadProgress;
    }
    bool enabled() const;
    void setEnabled(bool enabled);
    bool chargingOnly() const;
    void setChargingOnly(bool chargingOnly);
    int modelSizeMb() const;

    Q_INVOKABLE void download();
    Q_INVOKABLE void cancelDownload();
    /// Deletes the models; the analysis goes back to the classic tracker
    Q_INVOKABLE void remove();

  signals:
    void installedChanged();
    void downloadChanged();
    void settingsChanged();
    void downloadFailed(const QString& error);

  private:
    BeatThisModels* m_pModels;
    double m_downloadProgress;
};

} // namespace qml
} // namespace mixxx
