#include "waveform/renderers/allshader/waveformrendererrgb.h"

#include <algorithm>
#include <cmath>
#include <vector>

#include <QVector3D>

#include "rendergraph/material/rgbmaterial.h"
#include "rendergraph/vertexupdaters/rgbvertexupdater.h"
#include "track/track.h"
#include "util/colorcomponents.h"
#include "util/math.h"
#include "waveform/renderers/waveformwidgetrenderer.h"
#include "waveform/waveform.h"

using namespace rendergraph;

namespace allshader {

WaveformRendererRGB::WaveformRendererRGB(WaveformWidgetRenderer* waveformWidget,
        ::WaveformRendererAbstract::PositionSource type,
        ::WaveformRendererSignalBase::Options options)
        : WaveformRendererSignalBase(waveformWidget, options),
          m_isSlipRenderer(type == ::WaveformRendererAbstract::Slip),
          m_options(options) {
    initForRectangles<RGBMaterial>(0);
    setUsePreprocess(true);
}

void WaveformRendererRGB::onSetup(const QDomNode&) {
}

void WaveformRendererRGB::preprocess() {
    if (!preprocessInner()) {
        if (geometry().vertexCount() != 0) {
            geometry().allocate(0);
            markDirtyGeometry();
        }
    }
}

bool WaveformRendererRGB::preprocessInner() {
    if (m_cutlabStyle >= 0 &&
            !(m_options & ::WaveformRendererSignalBase::Option::SplitStereoSignal)) {
        return preprocessCutlab();
    }
    TrackPointer pTrack = m_waveformRenderer->getTrackInfo();

    if (!pTrack || (m_isSlipRenderer && !m_waveformRenderer->isSlipActive())) {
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
#ifdef __STEM__
    auto stemInfo = pTrack->getStemInfo();
    // If this track is a stem track, skip the rendering
    if (!stemInfo.isEmpty() && waveform->hasStem() && !m_ignoreStem) {
        return false;
    }
#endif

    const float devicePixelRatio = m_waveformRenderer->getDevicePixelRatio();
    const int length = static_cast<int>(m_waveformRenderer->getLength());
    const int pixelLength = static_cast<int>(m_waveformRenderer->getLength() * devicePixelRatio);
    const float invDevicePixelRatio = 1.f / devicePixelRatio;
    const float halfPixelSize = 0.5f / devicePixelRatio;

    // See waveformrenderersimple.cpp for a detailed explanation of the frame and index calculation
    const int visualFramesSize = dataSize / 2;
    const double firstVisualFrame =
            m_waveformRenderer->getFirstDisplayedPosition(positionType) * visualFramesSize;
    const double lastVisualFrame =
            m_waveformRenderer->getLastDisplayedPosition(positionType) * visualFramesSize;

    // Represents the # of visual frames per horizontal pixel.
    const double visualIncrementPerPixel =
            (lastVisualFrame - firstVisualFrame) / static_cast<double>(pixelLength);

    // Fixes a sporadic crash caused by a division by zero on waveform initialization
    if (visualIncrementPerPixel == 0.0) {
        return false;
    }

    // Per-band gain from the EQ knobs.
    float allGain = 1.0f;
    float lowGain = 1.0f;
    float midGain = 1.0f;
    float highGain = 1.0f;
    getGains(&allGain, &lowGain, &midGain, &highGain);

    const float breadth = static_cast<float>(m_waveformRenderer->getBreadth());
    const float halfBreadth = breadth / 2.0f;

    const float heightFactorAbs = allGain * halfBreadth / m_maxValue;
    const float heightFactor[2] = {-heightFactorAbs, heightFactorAbs};
    const bool splitLeftRight = m_options & ::WaveformRendererSignalBase::Option::SplitStereoSignal;

    const float low_r = static_cast<float>(m_rgbLowColor_r);
    const float mid_r = static_cast<float>(m_rgbMidColor_r);
    const float high_r = static_cast<float>(m_rgbHighColor_r);
    const float low_g = static_cast<float>(m_rgbLowColor_g);
    const float mid_g = static_cast<float>(m_rgbMidColor_g);
    const float high_g = static_cast<float>(m_rgbHighColor_g);
    const float low_b = static_cast<float>(m_rgbLowColor_b);
    const float mid_b = static_cast<float>(m_rgbMidColor_b);
    const float high_b = static_cast<float>(m_rgbHighColor_b);

    // Effective visual frame for x
    double xVisualFrame = qRound(firstVisualFrame / visualIncrementPerPixel) *
            visualIncrementPerPixel;

    const int numVerticesPerLine = 6; // 2 triangles

    const int reserved = numVerticesPerLine *
            // Slip renderer only render a single channel, so the vertices count doesn't change
            ((splitLeftRight && !m_isSlipRenderer ? pixelLength * 2 : pixelLength) + 1);

    geometry().setDrawingMode(Geometry::DrawingMode::Triangles);
    geometry().allocate(reserved);
    markDirtyGeometry();

    RGBVertexUpdater vertexUpdater{geometry().vertexDataAs<Geometry::RGBColoredPoint2D>()};
    vertexUpdater.addRectangle({0.f,
                                       halfBreadth - 0.5f},
            {static_cast<float>(length),
                    m_isSlipRenderer ? halfBreadth : halfBreadth + 0.5f},
            {static_cast<float>(m_axesColor_r),
                    static_cast<float>(m_axesColor_g),
                    static_cast<float>(m_axesColor_b)});

    const double maxSamplingRange = visualIncrementPerPixel / 2.0;

    for (int pos = 0; pos < pixelLength; ++pos) {
        const int visualFrameStart = std::lround(xVisualFrame - maxSamplingRange);
        const int visualFrameStop = std::lround(xVisualFrame + maxSamplingRange);

        const int visualIndexStart = std::max(visualFrameStart * 2, 0);
        const int visualIndexStop =
                std::min(std::max(visualFrameStop, visualFrameStart + 1) * 2, dataSize - 1);

        const float fpos = static_cast<float>(pos) * invDevicePixelRatio;

        // Find the max values for low, mid, high and all in the waveform data.
        // - Max of left and right
        uchar u8maxLow[2]{};
        uchar u8maxMid[2]{};
        uchar u8maxHigh[2]{};
        // - Per channel
        uchar u8maxAllChn[2]{};
        for (int chn = 0; chn < 2; chn++) {
            // In case we don't render individual color per channel, we use only
            // the first field of the arrays to perform signal max
            int signalChn = splitLeftRight ? chn : 0;
            // data is interleaved left / right
            for (int i = visualIndexStart + chn; i < visualIndexStop + chn; i += 2) {
                const WaveformData& waveformData = data[i];

                u8maxLow[signalChn] = math_max(u8maxLow[signalChn], waveformData.filtered.low);
                u8maxMid[signalChn] = math_max(u8maxMid[signalChn], waveformData.filtered.mid);
                u8maxHigh[signalChn] = math_max(u8maxHigh[signalChn], waveformData.filtered.high);
                u8maxAllChn[signalChn] = math_max(
                        u8maxAllChn[signalChn], waveformData.filtered.all);
            }
        }
        float maxAllChn[2]{static_cast<float>(u8maxAllChn[0]), static_cast<float>(u8maxAllChn[1])};

        // In case we don't render individual color per channel, all the
        // signal information is in the first field of each array. If
        // this is the split render, we only render the left channel
        // anyway.
        for (int chn = 0;
                chn < (splitLeftRight && !m_isSlipRenderer ? 2 : 1);
                chn++) {
            // Cast to float
            float maxLowU = static_cast<float>(u8maxLow[chn]);
            float maxMidU = static_cast<float>(u8maxMid[chn]);
            float maxHighU = static_cast<float>(u8maxHigh[chn]);

            // Apply the gains
            float maxLow = maxLowU * lowGain;
            float maxMid = maxMidU * midGain;
            float maxHigh = maxHighU * highGain;

            float allUnscaled = maxLowU + maxMidU + maxHighU;
            float eqGain = 1.0f;
            if (allUnscaled > 0.0f) {
                eqGain = (maxLow + maxMid + maxHigh) / allUnscaled;
            }

            // Use the gained maxLow, maxMid and maxHigh values to calculate the color components
            float red = maxLow * low_r + maxMid * mid_r + maxHigh * high_r;
            float green = maxLow * low_g + maxMid * mid_g + maxHigh * high_g;
            float blue = maxLow * low_b + maxMid * mid_b + maxHigh * high_b;

            // Normalize the color components using the maximum of the three
            const float maxComponent = math_max3(red, green, blue);
            if (maxComponent == 0.f) {
                // Avoid division by 0
                red = 0.f;
                green = 0.f;
                blue = 0.f;
            } else {
                const float normFactor = 1.f / maxComponent;
                red *= normFactor;
                green *= normFactor;
                blue *= normFactor;
            }

            // Lines are thin rectangles
            if (!splitLeftRight) {
                vertexUpdater.addRectangle(
                        {fpos - halfPixelSize,
                                halfBreadth -
                                        heightFactorAbs * eqGain *
                                                maxAllChn[chn]},
                        {fpos + halfPixelSize,
                                m_isSlipRenderer ? halfBreadth
                                                 : halfBreadth +
                                                heightFactorAbs * eqGain *
                                                        maxAllChn[chn]},
                        {red, green, blue});
            } else {
                // note: heightFactor is the same for left and right,
                // but negative for left (chn 0) and positive for right (chn 1)
                vertexUpdater.addRectangle({fpos - halfPixelSize,
                                                   halfBreadth},
                        {fpos + halfPixelSize,
                                halfBreadth + heightFactor[chn] * eqGain * maxAllChn[chn]},
                        {red,
                                green,
                                blue});
            }
        }

        xVisualFrame += visualIncrementPerPixel;
    }

    DEBUG_ASSERT(reserved == vertexUpdater.index());

    markDirtyMaterial();

    return true;
}

// [AI-generated text, Claude (Anthropic) — start]
// Cutlab 1.33.35: the waves of Ajustes > Formas de onda.
//  - Default: a thin line per pixel, each one in the color of that instant
//  - Suave: lows, mids and highs filled and mirrored, one over the other
//  - Contorno: one filled shape in the color of each instant, with a light edge
//  - Barras: thin bars with air between them, each one in its color
// The color of an instant mixes the low, mid and high colors by how much each
// band weighs (squared, so the band that leads tints more); in Cutlab RGB the
// mix is normalized to its strongest component (vivid colors, like Serato and
// djay) and in the deck scale and grays it is not (lows dark, highs light).
// Quieter instants are darker.
bool WaveformRendererRGB::preprocessCutlab() {
    TrackPointer pTrack = m_waveformRenderer->getTrackInfo();
    if (!pTrack || (m_isSlipRenderer && !m_waveformRenderer->isSlipActive())) {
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
#ifdef __STEM__
    if (!pTrack->getStemInfo().isEmpty() && waveform->hasStem() && !m_ignoreStem) {
        return false;
    }
#endif

    const float devicePixelRatio = m_waveformRenderer->getDevicePixelRatio();
    const int length = static_cast<int>(m_waveformRenderer->getLength());
    const int pixelLength = static_cast<int>(m_waveformRenderer->getLength() * devicePixelRatio);
    if (pixelLength <= 0) {
        return false;
    }
    const float invDevicePixelRatio = 1.f / devicePixelRatio;
    const float halfPixelSize = 0.5f / devicePixelRatio;

    const int visualFramesSize = dataSize / 2;
    const double firstVisualFrame =
            m_waveformRenderer->getFirstDisplayedPosition(positionType) * visualFramesSize;
    const double lastVisualFrame =
            m_waveformRenderer->getLastDisplayedPosition(positionType) * visualFramesSize;
    const double visualIncrementPerPixel =
            (lastVisualFrame - firstVisualFrame) / static_cast<double>(pixelLength);
    if (visualIncrementPerPixel == 0.0) {
        return false;
    }

    float allGain = 1.0f;
    float lowGain = 1.0f;
    float midGain = 1.0f;
    float highGain = 1.0f;
    getGains(&allGain, &lowGain, &midGain, &highGain);

    const float breadth = static_cast<float>(m_waveformRenderer->getBreadth());
    const float halfBreadth = breadth / 2.0f;
    const float heightFactorAbs = allGain * halfBreadth / m_maxValue;

    // The bands of each pixel, 0..255 after the gains, and its height
    std::vector<float> lows(pixelLength), mids(pixelLength), highs(pixelLength), all(pixelLength);
    double xVisualFrame = qRound(firstVisualFrame / visualIncrementPerPixel) *
            visualIncrementPerPixel;
    const double maxSamplingRange = visualIncrementPerPixel / 2.0;
    for (int pos = 0; pos < pixelLength; ++pos) {
        const int visualFrameStart = std::lround(xVisualFrame - maxSamplingRange);
        const int visualFrameStop = std::lround(xVisualFrame + maxSamplingRange);
        const int visualIndexStart = std::max(visualFrameStart * 2, 0);
        const int visualIndexStop =
                std::min(std::max(visualFrameStop, visualFrameStart + 1) * 2, dataSize - 1);
        uchar maxLow = 0, maxMid = 0, maxHigh = 0, maxAll = 0;
        for (int i = visualIndexStart; i < visualIndexStop + 1 && i < dataSize; ++i) {
            const WaveformData& d = data[i];
            maxLow = math_max(maxLow, d.filtered.low);
            maxMid = math_max(maxMid, d.filtered.mid);
            maxHigh = math_max(maxHigh, d.filtered.high);
            maxAll = math_max(maxAll, d.filtered.all);
        }
        const float lowU = maxLow, midU = maxMid, highU = maxHigh;
        lows[pos] = lowU * lowGain;
        mids[pos] = midU * midGain;
        highs[pos] = highU * highGain;
        const float unscaled = lowU + midU + highU;
        const float eqGain = unscaled > 0.f ? (lows[pos] + mids[pos] + highs[pos]) / unscaled : 1.f;
        all[pos] = static_cast<float>(maxAll) * eqGain;
        xVisualFrame += visualIncrementPerPixel;
    }
    auto smooth = [pixelLength](const std::vector<float>& in, int radius) {
        if (radius <= 0) {
            return in;
        }
        std::vector<float> out(pixelLength);
        float sum = 0.f;
        int count = 0;
        for (int i = -radius; i <= radius; ++i) {
            if (i >= 0 && i < pixelLength) {
                sum += in[i];
                ++count;
            }
        }
        for (int i = 0; i < pixelLength; ++i) {
            out[i] = count ? sum / count : 0.f;
            const int drop = i - radius;
            const int add = i + radius + 1;
            if (drop >= 0) {
                sum -= in[drop];
                --count;
            }
            if (add < pixelLength) {
                sum += in[add];
                ++count;
            }
        }
        return out;
    };

    const float lowC[3] = {m_rgbLowColor_r, m_rgbLowColor_g, m_rgbLowColor_b};
    const float midC[3] = {m_rgbMidColor_r, m_rgbMidColor_g, m_rgbMidColor_b};
    const float highC[3] = {m_rgbHighColor_r, m_rgbHighColor_g, m_rgbHighColor_b};
    const bool vivid = m_cutlabColor == 0;
    auto colorAt = [&](int pos) {
        const float l = lows[pos] * lows[pos] * 1.8f;
        const float m = mids[pos] * mids[pos];
        const float h = highs[pos] * highs[pos] * 1.6f;
        const float t = l + m + h;
        QVector3D c(0.f, 0.f, 0.f);
        if (t <= 0.f) {
            return c;
        }
        float rgb[3];
        for (int k = 0; k < 3; ++k) {
            rgb[k] = (l * lowC[k] + m * midC[k] + h * highC[k]) / t;
        }
        const float amp = std::min(1.f, all[pos] / m_maxValue);
        float scale;
        if (vivid) {
            const float maxComponent = math_max3(rgb[0], rgb[1], rgb[2]);
            scale = maxComponent > 0.f ? (0.55f + 0.45f * amp) / maxComponent : 0.f;
        } else {
            scale = 0.7f + 0.45f * amp;
        }
        return QVector3D(std::min(1.f, rgb[0] * scale),
                std::min(1.f, rgb[1] * scale),
                std::min(1.f, rgb[2] * scale));
    };

    struct Rect {
        float x0, y0, x1, y1;
        QVector3D color;
    };
    std::vector<Rect> rects;
    rects.reserve(static_cast<size_t>(pixelLength) * 3 + 1);
    rects.push_back({0.f,
            halfBreadth - 0.5f,
            static_cast<float>(length),
            m_isSlipRenderer ? halfBreadth : halfBreadth + 0.5f,
            QVector3D(m_axesColor_r, m_axesColor_g, m_axesColor_b)});
    auto addLine = [&](float x0, float x1, float height, const QVector3D& color) {
        if (height <= 0.f) {
            return;
        }
        rects.push_back({x0,
                halfBreadth - height,
                x1,
                m_isSlipRenderer ? halfBreadth : halfBreadth + height,
                color});
    };
    const int dp = std::max(1, static_cast<int>(std::lround(devicePixelRatio)));

    switch (m_cutlabStyle) {
    case 1: { // Suave
        const std::vector<float> sl = smooth(lows, 2 * dp);
        const std::vector<float> sm = smooth(mids, 2 * dp);
        const std::vector<float> sh = smooth(highs, 2 * dp);
        const QVector3D cl(lowC[0], lowC[1], lowC[2]);
        const QVector3D cm(midC[0], midC[1], midC[2]);
        const QVector3D ch(highC[0], highC[1], highC[2]);
        for (int pos = 0; pos < pixelLength; ++pos) {
            const float fpos = pos * invDevicePixelRatio;
            addLine(fpos - halfPixelSize, fpos + halfPixelSize, heightFactorAbs * sl[pos], cl);
            addLine(fpos - halfPixelSize, fpos + halfPixelSize, heightFactorAbs * sm[pos] * 0.85f, cm);
            addLine(fpos - halfPixelSize, fpos + halfPixelSize, heightFactorAbs * sh[pos] * 0.6f, ch);
        }
        break;
    }
    case 2: { // Contorno
        const std::vector<float> sa = smooth(all, dp);
        const float edge = 1.2f * invDevicePixelRatio * dp;
        for (int pos = 0; pos < pixelLength; ++pos) {
            const float fpos = pos * invDevicePixelRatio;
            const float height = heightFactorAbs * sa[pos];
            const QVector3D color = colorAt(pos);
            addLine(fpos - halfPixelSize, fpos + halfPixelSize, height, color);
            if (height > edge) {
                const QVector3D light = color * 0.35f + QVector3D(0.65f, 0.65f, 0.65f);
                rects.push_back({fpos - halfPixelSize, halfBreadth - height,
                        fpos + halfPixelSize, halfBreadth - height + edge, light});
                if (!m_isSlipRenderer) {
                    rects.push_back({fpos - halfPixelSize, halfBreadth + height - edge,
                            fpos + halfPixelSize, halfBreadth + height, light});
                }
            }
        }
        break;
    }
    case 3: { // Barras: 1.6 wide every 2.2 (in dp)
        const float step = 2.2f;
        const float barWidth = 1.6f;
        for (float x = 0.f; x < static_cast<float>(length); x += step) {
            const int from = std::clamp(static_cast<int>(x * devicePixelRatio), 0, pixelLength - 1);
            const int to = std::clamp(static_cast<int>((x + step) * devicePixelRatio), from + 1, pixelLength);
            int peak = from;
            for (int pos = from; pos < to; ++pos) {
                if (all[pos] > all[peak]) {
                    peak = pos;
                }
            }
            addLine(x, x + barWidth, std::max(0.5f, heightFactorAbs * all[peak]), colorAt(peak));
        }
        break;
    }
    default: // Default
        for (int pos = 0; pos < pixelLength; ++pos) {
            const float fpos = pos * invDevicePixelRatio;
            addLine(fpos - halfPixelSize, fpos + halfPixelSize, heightFactorAbs * all[pos], colorAt(pos));
        }
        break;
    }

    geometry().setDrawingMode(Geometry::DrawingMode::Triangles);
    geometry().allocate(static_cast<int>(rects.size()) * 6);
    markDirtyGeometry();
    RGBVertexUpdater vertexUpdater{geometry().vertexDataAs<Geometry::RGBColoredPoint2D>()};
    for (const Rect& r : rects) {
        vertexUpdater.addRectangle({r.x0, r.y0}, {r.x1, r.y1}, r.color);
    }
    markDirtyMaterial();
    return true;
}
// [AI-generated text, Claude (Anthropic) — end]

} // namespace allshader
