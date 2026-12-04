#include "waveform/renderers/allshader/waveformrendererstem.h"

#include <algorithm>
#include <cmath>
#include <vector>

#include <QVector4D>

#include <QFont>
#include <QImage>
#include <QOpenGLTexture>

#include "control/controlproxy.h"
#include "engine/channels/enginedeck.h"
#include "engine/engine.h"
#include "rendergraph/material/rgbamaterial.h"
#include "rendergraph/vertexupdaters/rgbavertexupdater.h"
#include "track/track.h"
#include "util/assert.h"
#include "util/math.h"
#include "waveform/renderers/waveformwidgetrenderer.h"
#include "waveform/waveform.h"
#include "waveform/waveformwidgetfactory.h"

namespace {
#ifdef __SCENEGRAPH__
// FIXME this is a workaround an issue with waveform only drawing partially in
// SG. The workaround is to reduce the the number of vertices, by reducing the
// precision of waveform strips.
const float kPixelPerStrip = 2;
#else
const float kPixelPerStrip = 1;
#endif
} // namespace

using namespace rendergraph;

namespace allshader {

WaveformRendererStem::WaveformRendererStem(
        WaveformWidgetRenderer* waveformWidget,
        ::WaveformRendererAbstract::PositionSource type,
        ::WaveformRendererSignalBase::Options options)
        : WaveformRendererSignalBase(waveformWidget, options),
          m_isSlipRenderer(type == ::WaveformRendererAbstract::Slip),
          m_splitStemTracks(false),
          m_outlineOpacity(0.15f),
          m_opacity(0.75f) {
    initForRectangles<RGBAMaterial>(0);
    setUsePreprocess(true);
}

void WaveformRendererStem::onSetup(const QDomNode&) {
}

bool WaveformRendererStem::init() {
    m_pStemGain.clear();
    m_pStemMute.clear();

    // Keep a valid drawing order even for displays that provide a static track
    // without a channel group. The stem data itself is independent of the
    // per-stem volume/mute controls, so those controls are optional.
    m_stackOrder.resize(mixxx::kMaxSupportedStems);
    std::iota(m_stackOrder.begin(), m_stackOrder.end(), 0);

    if (m_waveformRenderer->getGroup().isEmpty()) {
        return true;
    }
    // 1.33.38: the EQ knobs of the deck, for the Cutlab lanes (getGains)
    // (AI-generated, Claude)
    ::WaveformRendererSignalBase::init();
    for (int stemIdx = 0; stemIdx < mixxx::kMaxSupportedStems; stemIdx++) {
        QString stemGroup = EngineDeck::getGroupForStem(m_waveformRenderer->getGroup(), stemIdx);
        m_pStemGain.emplace_back(
                std::make_unique<ControlProxy>(stemGroup,
                        QStringLiteral("volume")));
        m_pStemMute.emplace_back(
                std::make_unique<ControlProxy>(stemGroup,
                        QStringLiteral("mute")));
        auto bringToForeground = [this, stemIdx](double) {
            if (!m_reorderOnChange) {
                return;
            }
            m_stackOrder.removeAll(stemIdx);
            m_stackOrder.append(stemIdx);
        };
        m_pStemGain.back()->connectValueChanged(this, bringToForeground);
        m_pStemMute.back()->connectValueChanged(this, bringToForeground);
    }

#ifndef __SCENEGRAPH__
    auto* pWaveformWidgetFactory = WaveformWidgetFactory::instance();
    setSplitStemTracks(pWaveformWidgetFactory->isStemSplitTracks());
    connect(pWaveformWidgetFactory,
            &WaveformWidgetFactory::stemSplitTracksChanged,
            this,
            &WaveformRendererStem::setSplitStemTracks);
    setReorderOnChange(pWaveformWidgetFactory->isStemReorderOnChange());
    connect(pWaveformWidgetFactory,
            &WaveformWidgetFactory::stemReorderOnChangeChanged,
            this,
            &WaveformRendererStem::setReorderOnChange);
    setOutlineOpacity(pWaveformWidgetFactory->getStemOutlineOpacity());
    connect(pWaveformWidgetFactory,
            &WaveformWidgetFactory::stemOutlineOpacityChanged,
            this,
            &WaveformRendererStem::setOutlineOpacity);
    setOpacity(pWaveformWidgetFactory->getStemOpacity());
    connect(pWaveformWidgetFactory,
            &WaveformWidgetFactory::stemOpacityChanged,
            this,
            &WaveformRendererStem::setOpacity);
#endif
    return true;
}

void WaveformRendererStem::preprocess() {
    if (!preprocessInner()) {
        if (geometry().vertexCount() != 0) {
            geometry().allocate(0);
            markDirtyGeometry();
        }
    }
}

bool WaveformRendererStem::preprocessInner() {
    if (m_cutlabLanes > 0) {
        return preprocessCutlab();
    }
    TrackPointer pTrack = m_waveformRenderer->getTrackInfo();

    if (!pTrack || (m_isSlipRenderer && !m_waveformRenderer->isSlipActive())) {
        return false;
    }

    auto stemInfo = pTrack->getStemInfo();
    // If this track isn't a stem track, skip the rendering
    if (stemInfo.isEmpty()) {
        return false;
    }
    auto positionType = m_isSlipRenderer ? ::WaveformRendererAbstract::Slip
                                         : ::WaveformRendererAbstract::Play;

    ConstWaveformPointer waveform = pTrack->getWaveform();
    if (waveform.isNull()) {
        return false;
    }

    const int dataSize = waveform->getDataSize();
    if (dataSize <= 1) {
        return false;
    }

    const WaveformData* data = waveform->data();
    if (data == nullptr) {
        return false;
    }
    // If this waveform doesn't contain stem data, skip the rendering
    if (!waveform->hasStem()) {
        return false;
    }

    uint selectedStems = m_waveformRenderer->getSelectedStems();

    const float devicePixelRatio = m_waveformRenderer->getDevicePixelRatio();
    const int length = static_cast<int>(m_waveformRenderer->getLength());
    const int pixelLength = static_cast<int>(m_waveformRenderer->getLength() * devicePixelRatio);
    const int stripLength = static_cast<int>(static_cast<float>(pixelLength) / kPixelPerStrip);
    const float invDevicePixelRatio = kPixelPerStrip / devicePixelRatio;
    const float halfStripSize = kPixelPerStrip / 2.0f / devicePixelRatio;

    // See waveformrenderersimple.cpp for a detailed explanation of the frame and index calculation
    const int visualFramesSize = dataSize / 2;
    const double firstVisualFrame =
            m_waveformRenderer->getFirstDisplayedPosition(positionType) * visualFramesSize;
    const double lastVisualFrame =
            m_waveformRenderer->getLastDisplayedPosition(positionType) * visualFramesSize;

    // Represents the # of visual frames per horizontal pixel.
    const double visualIncrementPerPixel =
            (lastVisualFrame - firstVisualFrame) / static_cast<double>(stripLength);
    if (visualIncrementPerPixel == 0.0) {
        return false;
    }

    // Per-band gain from the EQ knobs.
    float allGain(1.0);
    getGains(&allGain, nullptr, nullptr, nullptr);

    const float breadth = static_cast<float>(m_waveformRenderer->getBreadth());
    const float stemBreadth = m_splitStemTracks ? breadth / 4.0f : 0;
    const float halfBreadth = (m_splitStemTracks ? stemBreadth : breadth) / 2.0f;

    const float heightFactor = allGain * halfBreadth / m_maxValue;

    // Effective visual frame for x
    double xVisualFrame = qRound(firstVisualFrame / visualIncrementPerPixel) *
            visualIncrementPerPixel;

    const int numVerticesPerLine = 6; // 2 triangles

    const int reserved = numVerticesPerLine *
            (mixxx::audio::ChannelCount::stem() * stripLength + 1);

    geometry().setDrawingMode(Geometry::DrawingMode::Triangles);
    geometry().allocate(reserved);
    markDirtyGeometry();

    RGBAVertexUpdater vertexUpdater{geometry().vertexDataAs<Geometry::RGBAColoredPoint2D>()};
    vertexUpdater.addRectangle({0.f,
                                       halfBreadth - 0.5f},
            {static_cast<float>(length),
                    m_isSlipRenderer ? halfBreadth : halfBreadth + 0.5f},
            {0.f, 0.f, 0.f, 0.f});

    const double maxSamplingRange = visualIncrementPerPixel / 2.0;

    for (int visualIdx = 0; visualIdx < stripLength; visualIdx++) {
        int stemLayer = 0;
        for (int stemIdx : std::as_const(m_stackOrder)) {
            if (stemIdx >= stemInfo.size()) {
                continue;
            }
            // Stem is drawn twice with different opacity level, this allow to
            // see the maximum signal by transparency
            for (int layerIdx = 0; layerIdx < 2; layerIdx++) {
                QColor stemColor = stemInfo[stemIdx].getColor();
                float color_r = stemColor.redF(),
                      color_g = stemColor.greenF(),
                      color_b = stemColor.blueF(),
                      color_a = stemColor.alphaF() * (layerIdx ? m_opacity : m_outlineOpacity);
                const int visualFrameStart = std::lround(xVisualFrame - maxSamplingRange);
                const int visualFrameStop = std::lround(xVisualFrame + maxSamplingRange);

                const int visualIndexStart = std::max(visualFrameStart * 2, 0);
                const int visualIndexStop =
                        std::min(std::max(visualFrameStop, visualFrameStart + 1) * 2, dataSize - 1);

                const float fVisualIdx = static_cast<float>(visualIdx) * invDevicePixelRatio;

                // Find the max values for current eq in the waveform data.
                // - Max of left and right
                uchar u8max{};
                for (int chn = 0; chn < 2; chn++) {
                    // data is interleaved left / right
                    for (int i = visualIndexStart + chn; i < visualIndexStop + chn; i += 2) {
                        const WaveformData& waveformData = data[i];

                        u8max = math_max(u8max, waveformData.stems[stemIdx]);
                    }
                }

                // Cast to float
                // Each stem's peak is only a fraction of the full mix peak, so on
                // linear scale the waveform looks tiny. A square-root curve lifts
                // low levels so a lone stem (vocals, bass) stays readable.
                // 1.33.23: the gain (trim) is applied once, in heightFactor; it
                // was also applied here, so it counted squared and with a high
                // trim the stems overflowed their lane (AI-generated, Claude)
                float max = m_maxValue *
                        std::sqrt(static_cast<float>(u8max) / m_maxValue);

                // Apply the gains
                if (layerIdx) {
                    if (selectedStems) {
                        max *= !(selectedStems & 1 << stemIdx)
                                ? 0.f
                                : 1.f;
                    } else if (!m_pStemMute.empty() && m_pStemMute[stemIdx]->toBool()) {
                        max = 0;
                    } else {
                        float volume = m_pStemGain.empty()
                                ? 1.f
                                : static_cast<float>(m_pStemGain[stemIdx]->get());
                        max *= volume;
                    }
                }

                // Lines are thin rectangles
                // shadow
                float height = heightFactor * max;
                if (m_splitStemTracks) {
                    height = std::min(height, halfBreadth);
                }
                const int yIndex = m_splitStemTracks ? stemIdx : stemLayer;
                vertexUpdater.addRectangle(
                        {fVisualIdx - halfStripSize,
                                yIndex * stemBreadth + halfBreadth - height},
                        {fVisualIdx + halfStripSize,
                                m_isSlipRenderer
                                        ? yIndex * stemBreadth + halfBreadth
                                        : yIndex * stemBreadth + halfBreadth + height},
                        {color_r, color_g, color_b, color_a});
            }
            stemLayer++;
        }

        xVisualFrame += visualIncrementPerPixel;
    }

    DEBUG_ASSERT(reserved == vertexUpdater.index());

    markDirtyMaterial();

    return true;
}

// [AI-generated text, Claude (Anthropic) — start]
// Cutlab 1.33.35: the stems in lanes, like djay Neural Mix.
//  1 lane: all together · 2: voice / the rest · 3: voice / instruments (with
//  the bass) / drums · 4: voice / instruments / bass / drums.
// A lane that joins stems adds them up and takes, at each instant, the color
// of the stem that sounds the most there. Each stem has its own scale (voice
// sea green to blue, instruments blue to teal, bass red to orange, drums
// violet to pink and white) and moves inside it with the tone of that instant
// (taken from the lows, mids and highs of the whole track: the stems only
// store their level) and with its level (louder = brighter). In the deck
// scale and in grays the same, in those colors. A muted or lowered stem is
// drawn faint.
namespace {
enum StemRole { kVoice = 0, kInst = 1, kBass = 2, kDrums = 3 };

int roleOf(const QString& label, int index) {
    const QString l = label.toLower();
    if (l.contains(QStringLiteral("voc")) || l.contains(QStringLiteral("voz"))) {
        return kVoice;
    }
    if (l.contains(QStringLiteral("drum")) || l.contains(QStringLiteral("bat"))) {
        return kDrums;
    }
    if (l.contains(QStringLiteral("bass")) || l.contains(QStringLiteral("bajo"))) {
        return kBass;
    }
    if (!l.isEmpty()) {
        return kInst;
    }
    // The order of the separators: drums, bass, other, vocals
    constexpr int kByIndex[4] = {kDrums, kBass, kInst, kVoice};
    return kByIndex[std::clamp(index, 0, 3)];
}

// hue (degrees), saturation and lightness (0..1) at the low, middle and high tone
constexpr float kStemScale[4][3][3] = {
        {{168, .70f, .52f}, {200, .80f, .58f}, {232, .75f, .62f}}, // voice
        {{205, .70f, .48f}, {188, .65f, .52f}, {150, .55f, .55f}}, // instruments
        {{8, .72f, .46f}, {22, .80f, .52f}, {38, .85f, .58f}},     // bass
        {{250, .55f, .60f}, {330, .70f, .66f}, {210, .25f, .92f}}, // drums
};

QColor stemColor(int role, int mode, const QColor& deck, float tone, float level) {
    tone = std::clamp(tone, 0.f, 1.f);
    level = std::clamp(level, 0.f, 1.f);
    if (mode == 2) {
        return QColor::fromHslF(0, 0, std::min(0.94f, (0.30f + 0.50f * tone) * (0.6f + 0.5f * level)));
    }
    if (mode == 1) {
        float h = deck.hslHueF();
        if (h < 0) {
            h = 0;
        }
        h = std::fmod(h + (18.f * (tone - 0.5f) + 4.f * role) / 360.f + 1.f, 1.f);
        return QColor::fromHslF(h,
                std::clamp(deck.hslSaturationF() * (0.6f + 0.3f * level), 0.f, 1.f),
                std::min(0.90f, (0.30f + 0.45f * tone) * (0.65f + 0.5f * level)));
    }
    const float u = tone * 2.f;
    const int i = std::min(1, static_cast<int>(u));
    const float f = u - i;
    const float* a = kStemScale[role][i];
    const float* b = kStemScale[role][i + 1];
    float hue = a[0] + (b[0] - a[0]) * f;
    hue = std::fmod(hue + 360.f, 360.f) / 360.f;
    const float sat = (a[1] + (b[1] - a[1]) * f) * (0.7f + 0.35f * level);
    const float light = (a[2] + (b[2] - a[2]) * f) * (0.6f + 0.55f * level);
    return QColor::fromHslF(hue, std::clamp(sat, 0.f, 1.f), std::min(0.92f, light));
}
} // namespace

bool WaveformRendererStem::preprocessCutlab() {
    TrackPointer pTrack = m_waveformRenderer->getTrackInfo();
    if (!pTrack || (m_isSlipRenderer && !m_waveformRenderer->isSlipActive())) {
        return false;
    }
    auto stemInfo = pTrack->getStemInfo();
    if (stemInfo.isEmpty()) {
        return false;
    }
    auto positionType = m_isSlipRenderer ? ::WaveformRendererAbstract::Slip
                                         : ::WaveformRendererAbstract::Play;
    ConstWaveformPointer waveform = pTrack->getWaveform();
    if (waveform.isNull()) {
        return false;
    }
    const int dataSize = waveform->getDataSize();
    if (dataSize <= 1) {
        return false;
    }
    const WaveformData* data = waveform->data();
    if (data == nullptr || !waveform->hasStem()) {
        return false;
    }
    const uint selectedStems = m_waveformRenderer->getSelectedStems();

    const float devicePixelRatio = m_waveformRenderer->getDevicePixelRatio();
    const int length = static_cast<int>(m_waveformRenderer->getLength());
    const int pixelLength = static_cast<int>(m_waveformRenderer->getLength() * devicePixelRatio);
    const int stripLength = static_cast<int>(static_cast<float>(pixelLength) / kPixelPerStrip);
    if (stripLength <= 0) {
        return false;
    }
    const float stripWidth = kPixelPerStrip / devicePixelRatio;

    const int visualFramesSize = dataSize / 2;
    const double firstVisualFrame =
            m_waveformRenderer->getFirstDisplayedPosition(positionType) * visualFramesSize;
    const double lastVisualFrame =
            m_waveformRenderer->getLastDisplayedPosition(positionType) * visualFramesSize;
    const double visualIncrementPerPixel =
            (lastVisualFrame - firstVisualFrame) / static_cast<double>(stripLength);
    if (visualIncrementPerPixel == 0.0) {
        return false;
    }
    float allGain(1.0);
    // 1.33.38 (Lui): the lanes follow the EQ knobs too, like the other waves:
    // the bands of the mix, weighed by the knobs, set the tone and how tall
    // each instant is (a kill takes its band out) (AI-generated, Claude)
    float lowGain(1.0), midGain(1.0), highGain(1.0);
    getGains(&allGain, &lowGain, &midGain, &highGain);

    // The stems of each lane
    const int stemCount = std::min(static_cast<int>(stemInfo.size()), mixxx::kMaxSupportedStems);
    int roleStem[4] = {-1, -1, -1, -1};
    for (int stemIdx = 0; stemIdx < stemCount; ++stemIdx) {
        const int role = roleOf(stemInfo[stemIdx].getLabel(), stemIdx);
        if (roleStem[role] < 0) {
            roleStem[role] = stemIdx;
        }
    }
    QVector<QVector<int>> lanes;
    auto lane = [&](std::initializer_list<int> roles) {
        QVector<int> stems;
        for (int role : roles) {
            if (roleStem[role] >= 0) {
                stems.append(roleStem[role]);
            }
        }
        if (!stems.isEmpty()) {
            lanes.append(stems);
        }
    };
    switch (std::clamp(m_cutlabLanes, 1, 4)) {
    case 1:
        lane({kVoice, kInst, kBass, kDrums});
        break;
    case 2:
        lane({kVoice});
        lane({kInst, kBass, kDrums});
        break;
    case 3:
        lane({kVoice});
        lane({kInst, kBass});
        lane({kDrums});
        break;
    default:
        lane({kVoice});
        lane({kInst});
        lane({kBass});
        lane({kDrums});
        break;
    }
    if (lanes.isEmpty()) {
        return false;
    }
    QVector<int> stemRole(stemCount, kInst);
    for (int role = 0; role < 4; ++role) {
        if (roleStem[role] >= 0) {
            stemRole[roleStem[role]] = role;
        }
    }

    // How much each stem sounds in the mix (mute, volume, selection)
    float stemLevel[mixxx::kMaxSupportedStems];
    for (int stemIdx = 0; stemIdx < mixxx::kMaxSupportedStems; ++stemIdx) {
        float level = 1.f;
        if (stemIdx < stemCount) {
            if (selectedStems) {
                level = (selectedStems & 1 << stemIdx) ? 1.f : 0.f;
            } else if (!m_pStemMute.empty() && m_pStemMute[stemIdx]->toBool()) {
                level = 0.f;
            } else if (!m_pStemGain.empty()) {
                level = std::clamp(static_cast<float>(m_pStemGain[stemIdx]->get()), 0.f, 1.f);
            }
        }
        stemLevel[stemIdx] = level;
    }

    const float breadth = static_cast<float>(m_waveformRenderer->getBreadth());
    const int laneCount = static_cast<int>(lanes.size());
    const float gap = laneCount > 1 ? 1.f : 0.f;
    const float laneBreadth = (breadth - gap * (laneCount - 1)) / laneCount;
    const float halfLane = laneBreadth / 2.f;

    // Per strip and lane: level (0..1) and color
    std::vector<float> amp(static_cast<size_t>(stripLength) * laneCount);
    std::vector<QColor> color(static_cast<size_t>(stripLength) * laneCount);
    std::vector<float> alpha(static_cast<size_t>(stripLength) * laneCount);
    double xVisualFrame = qRound(firstVisualFrame / visualIncrementPerPixel) *
            visualIncrementPerPixel;
    const double maxSamplingRange = visualIncrementPerPixel / 2.0;
    for (int strip = 0; strip < stripLength; ++strip) {
        const int visualFrameStart = std::lround(xVisualFrame - maxSamplingRange);
        const int visualFrameStop = std::lround(xVisualFrame + maxSamplingRange);
        const int visualIndexStart = std::max(visualFrameStart * 2, 0);
        const int visualIndexStop =
                std::min(std::max(visualFrameStop, visualFrameStart + 1) * 2, dataSize - 1);
        uchar stemMax[mixxx::kMaxSupportedStems]{};
        uchar low = 0, mid = 0, high = 0, allMax = 0;
        for (int i = visualIndexStart; i <= visualIndexStop && i < dataSize; ++i) {
            const WaveformData& d = data[i];
            for (int stemIdx = 0; stemIdx < stemCount; ++stemIdx) {
                stemMax[stemIdx] = math_max(stemMax[stemIdx], d.stems[stemIdx]);
            }
            allMax = math_max(allMax, d.filtered.all);
            low = math_max(low, d.filtered.low);
            mid = math_max(mid, d.filtered.mid);
            high = math_max(high, d.filtered.high);
        }
        const float rawBands = static_cast<float>(low) + mid + high;
        const float gLow = low * lowGain, gMid = mid * midGain, gHigh = high * highGain;
        const float bands = gLow + gMid + gHigh;
        const float tone = bands > 0.f ? (gHigh + 0.5f * gMid) / bands : 0.5f;
        const float eqGain = rawBands > 0.f ? bands / rawBands : 1.f;
        for (int l = 0; l < laneCount; ++l) {
            float sum = 0.f;
            float best = -1.f;
            int bestStem = lanes[l][0];
            float levelSum = 0.f;
            float rawSum = 0.f, rawTop = 0.f;
            for (int stemIdx : std::as_const(lanes[l])) {
                const float raw = static_cast<float>(stemMax[stemIdx]) / m_maxValue;
                rawSum += raw;
                rawTop = std::max(rawTop, raw);
                // A square-root curve keeps a lone stem readable (as in Mixxx)
                const float v = std::sqrt(static_cast<float>(stemMax[stemIdx]) / m_maxValue);
                sum += v;
                levelSum += stemLevel[stemIdx];
                if (v > best) {
                    best = v;
                    bestStem = stemIdx;
                }
            }
            // 1.33.39 (Lui): summed (x0.6) a lane of several stems filled up
            // whole ("exploded"). A lane with every stem is the mix: its
            // height is the mix's, like the normal wave. A lane with some
            // of them: the loudest leads and the rest add a quarter, on the
            // same square-root curve as a lone stem (AI-generated, Claude)
            float a;
            if (lanes[l].size() >= stemCount && stemCount > 1) {
                a = static_cast<float>(allMax) / m_maxValue;
            } else if (lanes[l].size() > 1) {
                a = std::sqrt(std::min(1.f, rawTop + 0.25f * (rawSum - rawTop)));
            } else {
                a = sum;
            }
            a = std::min(1.f, a * eqGain);
            const size_t k = static_cast<size_t>(strip) * laneCount + l;
            amp[k] = a;
            color[k] = stemColor(stemRole[bestStem], m_cutlabColor, m_deckColor, tone, std::min(1.f, best * eqGain));
            alpha[k] = 0.25f + 0.75f * (levelSum / lanes[l].size());
        }
        xVisualFrame += visualIncrementPerPixel;
    }

    struct Rect {
        float x0, y0, x1, y1;
        QVector4D color;
    };
    std::vector<Rect> rects;
    rects.reserve(static_cast<size_t>(stripLength) * laneCount * 2 + 1);
    const float heightFactor = std::min(2.f, allGain) * (halfLane - 0.5f);
    auto rgba = [](const QColor& c, float a) {
        return QVector4D(c.redF(), c.greenF(), c.blueF(), a);
    };
    const float edge = 1.f;
    for (int l = 0; l < laneCount; ++l) {
        const float center = l * (laneBreadth + gap) + halfLane;
        // Contorno and Suave are smoothed
        std::vector<float> a(stripLength);
        for (int strip = 0; strip < stripLength; ++strip) {
            a[strip] = amp[static_cast<size_t>(strip) * laneCount + l];
        }
        if (m_cutlabStyle == 1 || m_cutlabStyle == 2) {
            const int radius = m_cutlabStyle == 1 ? 2 : 1;
            std::vector<float> s(stripLength);
            for (int strip = 0; strip < stripLength; ++strip) {
                float sum = 0.f;
                int count = 0;
                for (int j = std::max(0, strip - radius); j <= std::min(stripLength - 1, strip + radius); ++j) {
                    sum += a[j];
                    ++count;
                }
                s[strip] = sum / count;
            }
            a.swap(s);
        }
        if (m_cutlabStyle == 3) { // Barras: 1.6 wide every 2.2
            for (float x = 0.f; x < static_cast<float>(length); x += 2.2f) {
                const int from = std::clamp(static_cast<int>(x / stripWidth), 0, stripLength - 1);
                const int to = std::clamp(static_cast<int>((x + 2.2f) / stripWidth), from + 1, stripLength);
                int peak = from;
                for (int strip = from; strip < to; ++strip) {
                    if (a[strip] > a[peak]) {
                        peak = strip;
                    }
                }
                const size_t k = static_cast<size_t>(peak) * laneCount + l;
                const float h = std::max(0.5f, heightFactor * a[peak]);
                rects.push_back({x, center - h, x + 1.6f,
                        m_isSlipRenderer ? center : center + h, rgba(color[k], alpha[k])});
            }
            continue;
        }
        for (int strip = 0; strip < stripLength; ++strip) {
            const size_t k = static_cast<size_t>(strip) * laneCount + l;
            const float h = heightFactor * a[strip];
            if (h <= 0.f) {
                continue;
            }
            const float x0 = strip * stripWidth;
            const float x1 = x0 + stripWidth;
            rects.push_back({x0, center - h, x1, m_isSlipRenderer ? center : center + h,
                    rgba(color[k], alpha[k] * (m_cutlabStyle == 1 ? 0.9f : 1.f))});
            if (m_cutlabStyle == 2 && h > edge) { // the light edge of Contorno
                const QVector4D light(0.92f, 0.92f, 0.95f, 0.55f * alpha[k]);
                rects.push_back({x0, center - h, x1, center - h + edge, light});
                if (!m_isSlipRenderer) {
                    rects.push_back({x0, center + h - edge, x1, center + h, light});
                }
            } else if (m_cutlabStyle == 1) { // Suave: a light core on the high tones
                const QColor& c = color[k];
                const float core = h * 0.7f * std::clamp(c.lightnessF(), 0.f, 1.f);
                if (core > 0.5f) {
                    rects.push_back({x0, center - core, x1,
                            m_isSlipRenderer ? center : center + core,
                            QVector4D(1.f, 1.f, 1.f, 0.30f * alpha[k])});
                }
            }
        }
    }

    geometry().setDrawingMode(Geometry::DrawingMode::Triangles);
    geometry().allocate(static_cast<int>(std::max<size_t>(rects.size(), 1)) * 6);
    markDirtyGeometry();
    RGBAVertexUpdater vertexUpdater{geometry().vertexDataAs<Geometry::RGBAColoredPoint2D>()};
    if (rects.empty()) {
        vertexUpdater.addRectangle({0.f, 0.f}, {0.f, 0.f}, {0.f, 0.f, 0.f, 0.f});
    }
    for (const Rect& r : rects) {
        vertexUpdater.addRectangle({r.x0, r.y0}, {r.x1, r.y1}, r.color);
    }
    markDirtyMaterial();
    return true;
}
// [AI-generated text, Claude (Anthropic) — end]

} // namespace allshader
