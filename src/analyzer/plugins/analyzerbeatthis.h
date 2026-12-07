#pragma once

// [AI-generated, Claude (Anthropic)]
#include <QObject>
#include <QString>
#include <QVector>
#include <memory>
#include <vector>

#include "analyzer/plugins/analyzerplugin.h"
#include "track/beats.h"

namespace mixxx {

/// Beat tracking with "Beat This!" (ISMIR 2024, MIT), a small neural network
/// run by ONNX Runtime. Unlike the classic trackers it follows the tempo
/// changes of the track, so the beatgrid can be dynamic. Only available when
/// the models are installed (BeatThisModels).
class AnalyzerBeatThis : public AnalyzerBeatsPlugin {
  public:
    static constexpr const char* kPluginId = "beat-this-small";

    static AnalyzerPluginInfo pluginInfo() {
        return AnalyzerPluginInfo(
                QString::fromLatin1(kPluginId),
                QObject::tr("Johannes Kepler University Linz"),
                QObject::tr("Beat This! (AI, dynamic beatgrid)"),
                true);
    }

    /// The plugin can run: the models are installed
    static bool isAvailable();

    /// The phone is plugged in (the analysis with the AI can be limited to
    /// that, see Settings > Library)
    static bool isCharging();

    /// Builds the beatgrid from the detected beats: a constant grid when the
    /// tempo of the track is steady, a beat map when it drifts.
    /// isConstant tells which one it was.
    static BeatsPointer makeBeats(const QVector<audio::FramePos>& beats,
            audio::SampleRate sampleRate,
            const QString& subVersion,
            bool* pIsConstant);

    AnalyzerBeatThis();
    ~AnalyzerBeatThis() override;

    AnalyzerPluginInfo info() const override {
        return pluginInfo();
    }

    bool initialize(mixxx::audio::SampleRate sampleRate) override;
    bool processSamples(const CSAMPLE* pIn, SINT iLen) override;
    bool finalize() override;

    bool supportsBeatTracking() const override {
        return true;
    }

    QVector<audio::FramePos> getBeats() const override {
        return m_resultBeats;
    }

  private:
    class Resampler;

    bool runModels();

    std::unique_ptr<Resampler> m_pResampler;
    /// Mono audio at 22050 Hz
    std::vector<float> m_audio;
    audio::SampleRate m_sampleRate;
    QVector<audio::FramePos> m_resultBeats;
};

} // namespace mixxx
