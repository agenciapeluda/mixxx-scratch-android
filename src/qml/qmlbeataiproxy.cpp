#include "qml/qmlbeataiproxy.h"

// [AI-generated, Claude (Anthropic)]
#include "analyzer/analyzerbeats.h"
#include "analyzer/plugins/analyzerbeatthis.h"
#include "analyzer/plugins/beatthismodels.h"
#include "moc_qmlbeataiproxy.cpp"
#include "preferences/beatdetectionsettings.h"
#include "qml/qmlconfigproxy.h"

namespace mixxx {
namespace qml {

namespace {

const ConfigKey kChargingOnlyKey(QStringLiteral("[BeatAI]"), QStringLiteral("ChargingOnly"));

} // namespace

QmlBeatAiProxy::QmlBeatAiProxy(QObject* pParent)
        : QObject(pParent),
          m_pModels(new BeatThisModels(this)),
          m_downloadProgress(0.0) {
    connect(m_pModels,
            &BeatThisModels::downloadProgress,
            this,
            [this](qint64 received, qint64 total) {
                m_downloadProgress = total > 0
                        ? static_cast<double>(received) / static_cast<double>(total)
                        : 0.0;
                emit downloadChanged();
            });
    connect(m_pModels,
            &BeatThisModels::downloadFinished,
            this,
            [this](const QString& error) {
                m_downloadProgress = 0.0;
                emit downloadChanged();
                emit installedChanged();
                if (!error.isEmpty() && error != QStringLiteral("canceled")) {
                    emit downloadFailed(error);
                }
                emit settingsChanged();
            });
}

// static
QmlBeatAiProxy* QmlBeatAiProxy::create(QQmlEngine* pQmlEngine, QJSEngine*) {
    return new QmlBeatAiProxy(pQmlEngine);
}

bool QmlBeatAiProxy::installed() const {
    return BeatThisModels::isInstalled();
}

bool QmlBeatAiProxy::downloading() const {
    return m_pModels->isDownloading();
}

bool QmlBeatAiProxy::enabled() const {
    BeatDetectionSettings settings(QmlConfigProxy::get());
    return BeatThisModels::isInstalled() &&
            settings.getBeatPluginId() == AnalyzerBeatThis::pluginInfo().id();
}

void QmlBeatAiProxy::setEnabled(bool enabled) {
    BeatDetectionSettings settings(QmlConfigProxy::get());
    if (enabled) {
        if (!BeatThisModels::isInstalled()) {
            return;
        }
        settings.setBeatPluginId(AnalyzerBeatThis::pluginInfo().id());
    } else if (settings.getBeatPluginId() == AnalyzerBeatThis::pluginInfo().id()) {
        settings.setBeatPluginId(AnalyzerBeats::defaultPlugin().id());
    }
    QmlConfigProxy::get()->save();
    emit settingsChanged();
}

bool QmlBeatAiProxy::chargingOnly() const {
    return QmlConfigProxy::get()->getValue(kChargingOnlyKey, true);
}

void QmlBeatAiProxy::setChargingOnly(bool chargingOnly) {
    QmlConfigProxy::get()->setValue(kChargingOnlyKey, chargingOnly);
    QmlConfigProxy::get()->save();
    emit settingsChanged();
}

int QmlBeatAiProxy::modelSizeMb() const {
    // Rounded up: 10.8 MB
    return static_cast<int>((BeatThisModels::downloadSize() + 1024 * 1024 - 1) / (1024 * 1024));
}

void QmlBeatAiProxy::download() {
    if (m_pModels->isDownloading() || BeatThisModels::isInstalled()) {
        return;
    }
    m_downloadProgress = 0.0;
    m_pModels->download();
    emit downloadChanged();
}

void QmlBeatAiProxy::cancelDownload() {
    m_pModels->cancelDownload();
    m_downloadProgress = 0.0;
    emit downloadChanged();
}

void QmlBeatAiProxy::remove() {
    m_pModels->cancelDownload();
    setEnabled(false);
    BeatThisModels::remove();
    m_downloadProgress = 0.0;
    emit downloadChanged();
    emit installedChanged();
    emit settingsChanged();
}

} // namespace qml
} // namespace mixxx
