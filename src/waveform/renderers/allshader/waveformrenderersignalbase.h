#pragma once

#include <QFlags>
#include <limits>

#include "rendergraph/node.h"
#include "util/class.h"
#include "waveform/renderers/waveformrenderersignalbase.h"

class WaveformWidgetRenderer;

namespace allshader {
class WaveformRendererSignalBase;
} // namespace allshader

class allshader::WaveformRendererSignalBase : public ::WaveformRendererSignalBase {
  public:
    void draw(QPainter* painter, QPaintEvent* event) override final;

    static constexpr float m_maxValue{static_cast<float>(std::numeric_limits<uint8_t>::max())};

    explicit WaveformRendererSignalBase(WaveformWidgetRenderer* waveformWidget,
            ::WaveformRendererSignalBase::Options options);

    virtual bool supportsSlip() const {
        return false;
    }

  public slots:
    void setAxesColor(const QColor& axesColor);
    void setColor(const QColor& lowColor);
    void setLowColor(const QColor& lowColor);
    void setMidColor(const QColor& midColor);
    void setHighColor(const QColor& highColor);

    void setIgnoreStem(bool value) {
        m_ignoreStem = value;
    }
    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.35: the shape of the wave (-1 = the one of Mixxx, 0 Default,
    // 1 Suave, 2 Contorno, 3 Barras) and its colors (0 Cutlab RGB, 1 the
    // scale of the deck, 2 grays), from Ajustes > Formas de onda.
    // [AI-generated text, Claude (Anthropic) — end]
    void setCutlabStyle(int value) {
        m_cutlabStyle = value;
    }
    void setCutlabColor(int value) {
        m_cutlabColor = value;
    }

  protected:
    bool m_ignoreStem;
    int m_cutlabStyle{-1};
    int m_cutlabColor{0};

    DISALLOW_COPY_AND_ASSIGN(WaveformRendererSignalBase);
};
