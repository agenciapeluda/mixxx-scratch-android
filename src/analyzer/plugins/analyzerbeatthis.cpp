#include "analyzer/plugins/analyzerbeatthis.h"

// [AI-generated, Claude (Anthropic)]
#include <QCoreApplication>
#include <QElapsedTimer>
#include <QFile>
#include <QJniObject>
#include <algorithm>
#include <cmath>

#include "analyzer/plugins/beatthismodels.h"
#include "stems/onnxruntimeloader.h"
#include "util/logger.h"

namespace mixxx {

namespace {

const Logger kLogger("AnalyzerBeatThis");

constexpr int kModelSampleRate = 22050;
/// The mel front end takes one frame per hop: 50 frames per second
constexpr int kHop = 441;
constexpr int kMelBins = 128;
constexpr double kFps = 50.0;
/// The beat model was trained with 30 s segments, 6 frames of border
constexpr int kChunkFrames = 1500;
constexpr int kBorderFrames = 6;
constexpr int kStrideFrames = kChunkFrames - 2 * kBorderFrames;
/// The mel graph runs in windows of this many owned frames, with halo
/// frames of context on each side, so its memory does not grow with the track
constexpr int kMelWindowFrames = 1536;
constexpr int kMelHaloFrames = 64;
/// Longer audio is ignored (20 minutes): the analysis keeps the whole
/// track in memory
constexpr SINT kMaxSamples = static_cast<SINT>(kModelSampleRate) * 60 * 20;

// Resampler
constexpr int kZeroCrossings = 12;
constexpr int kTablePhases = 256;

Ort::SessionOptions makeSessionOptions() {
    Ort::SessionOptions options;
    options.SetIntraOpNumThreads(2);
    options.SetInterOpNumThreads(1);
    options.SetExecutionMode(ExecutionMode::ORT_SEQUENTIAL);
    options.DisableCpuMemArena();
    options.DisableMemPattern();
    options.AddConfigEntry("session.intra_op.allow_spinning", "0");
    return options;
}

double median(std::vector<double> values) {
    if (values.empty()) {
        return 0.0;
    }
    const size_t mid = values.size() / 2;
    std::nth_element(values.begin(), values.begin() + mid, values.end());
    return values[mid];
}

/// Logits to beat positions in frames (fractional): local maxima of a 7
/// frame window above 0, neighbors merged with a running mean
std::vector<double> pickPeaks(const std::vector<float>& logits) {
    const int len = static_cast<int>(logits.size());
    std::vector<int> peaks;
    for (int i = 0; i < len; ++i) {
        if (logits[i] <= 0.0f) {
            continue;
        }
        const int start = std::max(0, i - 3);
        const int end = std::min(len, i + 4);
        bool isMax = true;
        for (int j = start; j < end; ++j) {
            if (logits[j] > logits[i]) {
                isMax = false;
                break;
            }
        }
        if (isMax) {
            peaks.push_back(i);
        }
    }
    std::vector<double> merged;
    if (peaks.empty()) {
        return merged;
    }
    double p = peaks[0];
    double c = 1.0;
    for (size_t k = 1; k < peaks.size(); ++k) {
        const double p2 = peaks[k];
        if (p2 - p <= 1.0) {
            c += 1.0;
            p += (p2 - p) / c;
        } else {
            merged.push_back(p);
            p = p2;
            c = 1.0;
        }
    }
    merged.push_back(p);
    return merged;
}

} // namespace

/// Streaming windowed-sinc resampler to 22050 Hz, mono. The low pass keeps
/// what is above the new Nyquist frequency out of the mel bands.
class AnalyzerBeatThis::Resampler {
  public:
    explicit Resampler(double inRate)
            : m_ratio(inRate / kModelSampleRate),
              m_cut(std::min(1.0, 1.0 / m_ratio) * 0.95),
              m_halfWidth(kZeroCrossings * std::max(1.0, m_ratio)) {
        const int size = static_cast<int>(std::ceil(m_halfWidth)) * kTablePhases + 2;
        m_table.resize(size, 0.0f);
        for (int i = 0; i < size; ++i) {
            const double x = static_cast<double>(i) / kTablePhases;
            if (x >= m_halfWidth) {
                break;
            }
            const double y = m_cut * x;
            const double sinc = y < 1e-9 ? 1.0 : std::sin(M_PI * y) / (M_PI * y);
            const double window = 0.5 * (1.0 + std::cos(M_PI * x / m_halfWidth));
            m_table[i] = static_cast<float>(m_cut * sinc * window);
        }
    }

    /// Adds mono input samples, appends the new output samples
    void push(const float* pMono, SINT count, std::vector<float>* pOut) {
        m_buf.insert(m_buf.end(), pMono, pMono + count);
        m_totalIn += count;
        produce(pOut, false);
    }

    void flush(std::vector<float>* pOut) {
        const SINT pad = static_cast<SINT>(std::ceil(m_halfWidth)) + 2;
        m_buf.insert(m_buf.end(), static_cast<size_t>(pad), 0.0f);
        produce(pOut, true);
    }

  private:
    void produce(std::vector<float>* pOut, bool flushing) {
        const double available = static_cast<double>(m_offset + m_buf.size());
        for (;;) {
            const double pos = static_cast<double>(m_nextOut) * m_ratio;
            if (flushing && pos >= static_cast<double>(m_totalIn)) {
                break;
            }
            if (pos + m_halfWidth >= available) {
                break;
            }
            const SINT first = static_cast<SINT>(std::ceil(pos - m_halfWidth));
            const SINT last = static_cast<SINT>(std::floor(pos + m_halfWidth));
            double acc = 0.0;
            for (SINT i = first; i <= last; ++i) {
                if (i < 0) {
                    continue;
                }
                const double x = std::abs(static_cast<double>(i) - pos) * kTablePhases;
                const int idx = static_cast<int>(x);
                const float frac = static_cast<float>(x - idx);
                const float w = m_table[idx] + (m_table[idx + 1] - m_table[idx]) * frac;
                acc += static_cast<double>(w) * m_buf[static_cast<size_t>(i - m_offset)];
            }
            pOut->push_back(static_cast<float>(acc));
            ++m_nextOut;
        }
        // Forget the input that no output will use again
        const double nextPos = static_cast<double>(m_nextOut) * m_ratio;
        const SINT keepFrom = static_cast<SINT>(std::floor(nextPos - m_halfWidth)) - 1;
        if (keepFrom > m_offset) {
            const SINT drop = std::min<SINT>(keepFrom - m_offset, static_cast<SINT>(m_buf.size()));
            m_buf.erase(m_buf.begin(), m_buf.begin() + drop);
            m_offset += drop;
        }
    }

    const double m_ratio;
    const double m_cut;
    const double m_halfWidth;
    std::vector<float> m_table;
    std::vector<float> m_buf;
    SINT m_offset = 0;
    SINT m_totalIn = 0;
    SINT m_nextOut = 0;
};

// static
bool AnalyzerBeatThis::isAvailable() {
    return BeatThisModels::isInstalled();
}

// static
bool AnalyzerBeatThis::isCharging() {
    return QJniObject::callStaticMethod<jboolean>("org/mixxx/StemsService",
            "isCharging",
            "(Landroid/content/Context;)Z",
            QNativeInterface::QAndroidApplication::context().object<jobject>());
}

AnalyzerBeatThis::AnalyzerBeatThis() = default;
AnalyzerBeatThis::~AnalyzerBeatThis() = default;

bool AnalyzerBeatThis::initialize(mixxx::audio::SampleRate sampleRate) {
    if (!sampleRate.isValid() || !BeatThisModels::isInstalled()) {
        return false;
    }
    m_sampleRate = sampleRate;
    m_pResampler = std::make_unique<Resampler>(sampleRate.value());
    m_audio.clear();
    m_audio.reserve(static_cast<size_t>(kModelSampleRate) * 60 * 6);
    m_resultBeats.clear();
    return true;
}

bool AnalyzerBeatThis::processSamples(const CSAMPLE* pIn, SINT iLen) {
    if (!m_pResampler) {
        return false;
    }
    if (static_cast<SINT>(m_audio.size()) >= kMaxSamples) {
        return true; // the rest of a very long track is ignored
    }
    // Interleaved stereo to mono
    const SINT frames = iLen / 2;
    std::vector<float> mono(static_cast<size_t>(frames));
    for (SINT i = 0; i < frames; ++i) {
        mono[static_cast<size_t>(i)] = 0.5f * (pIn[2 * i] + pIn[2 * i + 1]);
    }
    m_pResampler->push(mono.data(), frames, &m_audio);
    return true;
}

bool AnalyzerBeatThis::finalize() {
    if (!m_pResampler) {
        return false;
    }
    m_pResampler->flush(&m_audio);
    m_pResampler.reset();
    if (static_cast<SINT>(m_audio.size()) > kMaxSamples) {
        m_audio.resize(static_cast<size_t>(kMaxSamples));
    }
    const bool ok = runModels();
    std::vector<float>().swap(m_audio);
    return ok;
}

bool AnalyzerBeatThis::runModels() {
    const size_t samples = m_audio.size();
    if (samples < static_cast<size_t>(kModelSampleRate) * 5) {
        kLogger.warning() << "Track too short for Beat This";
        return false;
    }
    const QString error = stems::initOnnxRuntime();
    if (!error.isEmpty()) {
        kLogger.warning() << "ONNX Runtime not available:" << error;
        return false;
    }
    try {
        QElapsedTimer timer;
        timer.start();
        Ort::SessionOptions melOptions = makeSessionOptions();
        Ort::Session melSession(stems::onnxRuntimeEnv(),
                BeatThisModels::melModelPath().toUtf8().constData(),
                melOptions);
        Ort::SessionOptions beatOptions = makeSessionOptions();
        Ort::Session beatSession(stems::onnxRuntimeEnv(),
                BeatThisModels::beatModelPath().toUtf8().constData(),
                beatOptions);
        const qint64 loadMs = timer.restart();

        const Ort::MemoryInfo memoryInfo =
                Ort::MemoryInfo::CreateCpu(OrtArenaAllocator, OrtMemTypeDefault);

        // --- Log-mel spectrogram, in windows ---
        const int totalFrames = 1 + static_cast<int>(samples / kHop);
        std::vector<float> mel(static_cast<size_t>(totalFrames) * kMelBins, 0.0f);
        const char* melIn[] = {"audio_pcm"};
        const char* melOut[] = {"mel_spectrogram"};
        for (int ownFirst = 0; ownFirst < totalFrames; ownFirst += kMelWindowFrames) {
            const int ownLast = std::min(totalFrames, ownFirst + kMelWindowFrames);
            const int startFrame = std::max(0, ownFirst - kMelHaloFrames);
            const int endFrame = std::min(totalFrames, ownLast + kMelHaloFrames);
            const size_t sampleStart = static_cast<size_t>(startFrame) * kHop;
            const size_t sampleEnd = std::min(samples, static_cast<size_t>(endFrame) * kHop);
            const int64_t shape[] = {1, static_cast<int64_t>(sampleEnd - sampleStart)};
            Ort::Value input = Ort::Value::CreateTensor<float>(memoryInfo,
                    m_audio.data() + sampleStart,
                    sampleEnd - sampleStart,
                    shape,
                    2);
            auto outputs = melSession.Run(Ort::RunOptions{nullptr}, melIn, &input, 1, melOut, 1);
            const auto info = outputs[0].GetTensorTypeAndShapeInfo();
            const auto outShape = info.GetShape();
            if (outShape.size() != 3 || outShape[2] != kMelBins) {
                kLogger.warning() << "Unexpected mel shape";
                return false;
            }
            const int outFrames = static_cast<int>(outShape[1]);
            const float* pOut = outputs[0].GetTensorData<float>();
            for (int frame = ownFirst; frame < ownLast; ++frame) {
                const int local = frame - startFrame;
                if (local < 0 || local >= outFrames) {
                    continue;
                }
                std::copy(pOut + static_cast<size_t>(local) * kMelBins,
                        pOut + static_cast<size_t>(local + 1) * kMelBins,
                        mel.begin() + static_cast<size_t>(frame) * kMelBins);
            }
        }
        const qint64 melMs = timer.restart();

        // --- Beat model on overlapping 30 s chunks ("keep first") ---
        std::vector<int> starts;
        for (int pos = -kBorderFrames; pos < totalFrames - kBorderFrames; pos += kStrideFrames) {
            starts.push_back(pos);
        }
        if (totalFrames > kStrideFrames && !starts.empty()) {
            starts.back() = totalFrames - (kChunkFrames - kBorderFrames);
        }
        std::vector<float> beatLogits(static_cast<size_t>(totalFrames), -1000.0f);
        const char* beatIn[] = {"spectrogram"};
        const char* beatOut[] = {"beat"};
        std::vector<float> chunk;
        for (auto it = starts.rbegin(); it != starts.rend(); ++it) {
            const int start = *it;
            const int actualStart = std::max(0, start);
            const int actualEnd = std::min(totalFrames, start + kChunkFrames);
            const int padLeft = std::max(0, -start);
            const int padRight = std::max(0,
                    std::min(kBorderFrames, start + kChunkFrames - totalFrames));
            const int frames = padLeft + (actualEnd - actualStart) + padRight;
            chunk.assign(static_cast<size_t>(frames) * kMelBins, 0.0f);
            std::copy(mel.begin() + static_cast<size_t>(actualStart) * kMelBins,
                    mel.begin() + static_cast<size_t>(actualEnd) * kMelBins,
                    chunk.begin() + static_cast<size_t>(padLeft) * kMelBins);
            const int64_t shape[] = {1, frames, kMelBins};
            Ort::Value input = Ort::Value::CreateTensor<float>(
                    memoryInfo, chunk.data(), chunk.size(), shape, 3);
            auto outputs =
                    beatSession.Run(Ort::RunOptions{nullptr}, beatIn, &input, 1, beatOut, 1);
            const float* pBeat = outputs[0].GetTensorData<float>();
            const int writeStart = start + kBorderFrames;
            for (int i = kBorderFrames; i < frames - kBorderFrames; ++i) {
                const int dest = writeStart + (i - kBorderFrames);
                if (dest >= 0 && dest < totalFrames) {
                    beatLogits[static_cast<size_t>(dest)] = pBeat[i];
                }
            }
        }
        const qint64 beatMs = timer.elapsed();

        const std::vector<double> peaks = pickPeaks(beatLogits);
        m_resultBeats.clear();
        m_resultBeats.reserve(static_cast<int>(peaks.size()));
        const double rate = m_sampleRate.value();
        for (const double frame : peaks) {
            m_resultBeats.append(audio::FramePos(frame / kFps * rate));
        }
        kLogger.info() << "Beat This:" << m_resultBeats.size() << "beats in"
                       << static_cast<double>(samples) / kModelSampleRate << "s of audio;"
                       << "models loaded in" << loadMs << "ms, mel" << melMs << "ms, beats"
                       << beatMs << "ms";
        return !m_resultBeats.isEmpty();
    } catch (const Ort::Exception& e) {
        kLogger.warning() << "Beat This failed:" << e.what();
        return false;
    } catch (const std::exception& e) {
        kLogger.warning() << "Beat This failed:" << e.what();
        return false;
    }
}

// static
BeatsPointer AnalyzerBeatThis::makeBeats(const QVector<audio::FramePos>& beats,
        audio::SampleRate sampleRate,
        const QString& subVersion,
        bool* pIsConstant) {
    if (pIsConstant) {
        *pIsConstant = false;
    }
    const int n = beats.size();
    if (n < 8 || !sampleRate.isValid()) {
        return nullptr;
    }
    const double rate = sampleRate.value();

    std::vector<double> t(static_cast<size_t>(n));
    for (int i = 0; i < n; ++i) {
        t[static_cast<size_t>(i)] = beats[i].value();
    }
    std::vector<double> ibi(static_cast<size_t>(n) - 1);
    for (size_t i = 1; i < t.size(); ++i) {
        ibi[i - 1] = t[i] - t[i - 1];
    }

    // The index of each beat, counting the ones the model skipped
    std::vector<double> k(static_cast<size_t>(n), 0.0);
    for (size_t i = 1; i < t.size(); ++i) {
        const size_t from = i > 9 ? i - 9 : 0;
        const size_t to = std::min(ibi.size(), i + 8);
        const double local = median(std::vector<double>(ibi.begin() + from, ibi.begin() + to));
        const double steps = local > 0 ? std::round(ibi[i - 1] / local) : 1.0;
        k[i] = k[i - 1] + std::max(1.0, steps);
    }

    // Least squares: t = a + b * k
    double sk = 0, st = 0, skk = 0, skt = 0;
    for (size_t i = 0; i < t.size(); ++i) {
        sk += k[i];
        st += t[i];
        skk += k[i] * k[i];
        skt += k[i] * t[i];
    }
    const double dn = static_cast<double>(n);
    const double denom = dn * skk - sk * sk;
    if (denom <= 0) {
        return nullptr;
    }
    const double b = (dn * skt - sk * st) / denom;
    const double a = (st - b * sk) / dn;
    if (b <= 0) {
        return nullptr;
    }
    std::vector<double> residuals(t.size());
    for (size_t i = 0; i < t.size(); ++i) {
        residuals[i] = std::abs(t[i] - (a + b * k[i]));
    }
    std::vector<double> sorted = residuals;
    std::sort(sorted.begin(), sorted.end());
    const double p95 = sorted[static_cast<size_t>(sorted.size() * 0.95)];
    const double maxResidual = sorted.back();

    const double kSteadyP95 = 0.016 * rate;
    const double kSteadyMax = 0.050 * rate;
    if (p95 < kSteadyP95 && maxResidual < kSteadyMax) {
        const double bpm = 60.0 * rate / b;
        if (pIsConstant) {
            *pIsConstant = true;
        }
        kLogger.info() << "Steady tempo" << bpm << "bpm, residual p95" << p95 / rate * 1000.0
                       << "ms max" << maxResidual / rate * 1000.0 << "ms";
        return Beats::fromConstTempo(sampleRate,
                audio::FramePos(a).toNearestFrameBoundary(),
                Bpm(bpm),
                subVersion);
    }

    // Variable tempo: every beat, the ones skipped by the model filled in,
    // lightly smoothed (the model sees 50 frames per second, 20 ms)
    std::vector<double> filled;
    filled.push_back(t[0]);
    for (size_t i = 1; i < t.size(); ++i) {
        const int gap = static_cast<int>(k[i] - k[i - 1]);
        for (int j = 1; j < gap; ++j) {
            filled.push_back(t[i - 1] + (t[i] - t[i - 1]) * j / gap);
        }
        filled.push_back(t[i]);
    }
    std::vector<double> smooth = filled;
    for (size_t i = 2; i + 2 < filled.size(); ++i) {
        smooth[i] = (filled[i - 2] + 4.0 * filled[i - 1] + 6.0 * filled[i] +
                            4.0 * filled[i + 1] + filled[i + 2]) /
                16.0;
    }
    QVector<audio::FramePos> positions;
    positions.reserve(static_cast<int>(smooth.size()));
    for (const double v : smooth) {
        positions.append(audio::FramePos(v));
    }
    kLogger.info() << "Dynamic tempo, residual p95" << p95 / rate * 1000.0 << "ms max"
                   << maxResidual / rate * 1000.0 << "ms," << positions.size() << "beats";
    return Beats::fromBeatPositions(sampleRate, positions, subVersion);
}

} // namespace mixxx
