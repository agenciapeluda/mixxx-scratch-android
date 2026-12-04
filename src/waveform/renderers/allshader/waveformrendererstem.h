#pragma once

#include <vector>

#include <QColor>

#include "rendergraph/geometrynode.h"
#include "util/class.h"
#include "waveform/renderers/allshader/waveformrenderersignalbase.h"

class QOpenGLTexture;
class ControlProxy;

namespace allshader {
class WaveformRendererStem;
} // namespace allshader

class allshader::WaveformRendererStem final
        : public allshader::WaveformRendererSignalBase,
          public rendergraph::GeometryNode {
  public:
    explicit WaveformRendererStem(WaveformWidgetRenderer* waveformWidget,
            ::WaveformRendererAbstract::PositionSource type =
                    ::WaveformRendererAbstract::Play,
            ::WaveformRendererSignalBase::Options options =
                    ::WaveformRendererSignalBase::Option::None);

    // Pure virtual from WaveformRendererSignalBase, not used
    void onSetup(const QDomNode& node) override;

    bool init() override;

    bool supportsSlip() const override {
        return true;
    }

    // Virtuals for rendergraph::Node
    void preprocess() override;

  public slots:
    void setSplitStemTracks(bool splitStemTracks) {
        if (m_splitStemTracks != splitStemTracks) {
            m_splitStemTracks = splitStemTracks;
            markDirtyGeometry();
        }
    }
    void setReorderOnChange(bool value) {
        m_reorderOnChange = value;
        // Reset the stem layer stack to the natural order
        std::iota(m_stackOrder.begin(), m_stackOrder.end(), 0);
    }
    void setOutlineOpacity(float value) {
        m_outlineOpacity = value;
        markDirtyGeometry();
    }
    void setOpacity(float value) {
        m_opacity = value;
        markDirtyGeometry();
    }
    // Cutlab 1.33.35: 1 to 4 lanes like djay Neural Mix (0 = the stems of
    // Mixxx), the shape and colors of Ajustes > Formas de onda
    void setCutlabLanes(int value) {
        m_cutlabLanes = value;
    }
    void setCutlabStyle(int value) {
        m_cutlabStyle = value;
    }
    void setCutlabColor(int value) {
        m_cutlabColor = value;
    }
    void setDeckColor(const QColor& value) {
        m_deckColor = value;
    }

  private:
    bool m_isSlipRenderer;
    bool m_splitStemTracks;

    bool m_reorderOnChange;
    float m_outlineOpacity;
    float m_opacity;

    std::vector<std::unique_ptr<ControlProxy>> m_pStemGain;
    std::vector<std::unique_ptr<ControlProxy>> m_pStemMute;

    QVarLengthArray<int, mixxx::kMaxSupportedStems> m_stackOrder;

    int m_cutlabLanes{0};
    int m_cutlabStyle{0};
    int m_cutlabColor{0};
    QColor m_deckColor{QColor(0x7f, 0x71, 0xf6)};

    bool preprocessInner();
    bool preprocessCutlab();

    DISALLOW_COPY_AND_ASSIGN(WaveformRendererStem);
};
