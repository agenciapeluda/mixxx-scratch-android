#include "waveform/renderers/waveformrendermarkbase.h"

#include "moc_waveformrendermarkbase.cpp"
#include "track/track.h"
#include "waveform/renderers/waveformwidgetrenderer.h"

WaveformRenderMarkBase::WaveformRenderMarkBase(
        WaveformWidgetRenderer* pWaveformWidgetRenderer,
        bool updateImagesImmediately)
        : WaveformRendererAbstract(pWaveformWidgetRenderer),
          m_updateImagesImmediately(updateImagesImmediately) {
}

void WaveformRenderMarkBase::setup(const QDomNode& node, const SkinContext& context) {
    WaveformSignalColors signalColors = *m_waveformRenderer->getWaveformSignalColors();
    m_marks.setup(m_waveformRenderer->getGroup(), node, context, signalColors);
    m_marks.connectVisibleChanged(this, &WaveformRenderMarkBase::onMarkChanged);
}

void WaveformRenderMarkBase::onSetTrack() {
    updateMarksFromCues();

    const TrackPointer pTrackInfo = m_waveformRenderer->getTrackInfo();
    if (!pTrackInfo) {
        return;
    }

    // IMPORTANT: make this a QueuedConnection so the slot is called AFTER
    // objects with DirectConnection (eg. CueControl, which updates the position
    // COs we need when we iterate over the cues and update marks)
    connect(pTrackInfo.get(),
            &Track::cuesUpdated,
            this,
            &WaveformRenderMarkBase::slotCuesUpdated,
            Qt::QueuedConnection);
}

void WaveformRenderMarkBase::onResize() {
    m_marks.setBreadth(m_waveformRenderer->getBreadth());
    if (m_updateImagesImmediately) {
        updateMarkImages();
    }
}

void WaveformRenderMarkBase::onMarkChanged(double v) {
    Q_UNUSED(v);

    updateMarks();
}

void WaveformRenderMarkBase::slotCuesUpdated() {
    updateMarksFromCues();
}

void WaveformRenderMarkBase::updateMarksFromCues() {
    const TrackPointer pTrackInfo = m_waveformRenderer->getTrackInfo();
    if (!pTrackInfo) {
        return;
    }

    const int dimBrightThreshold = m_waveformRenderer->getDimBrightThreshold();
    const QList<CuePointer> loadedCues = pTrackInfo->getCuePoints();
    for (const CuePointer& pCue : loadedCues) {
        const int hotCue = pCue->getHotCue();
        if (hotCue == Cue::kNoHotCue) {
            continue;
        }

        // Here we assume no two cues can have the same hotcue assigned,
        // because WaveformMarkSet stores one mark for each hotcue.
        WaveformMarkPointer pMark = m_marks.getHotCueMark(hotCue);
        if (pMark.isNull()) {
            continue;
        }

        // [AI-generated text, Claude (Anthropic) — start]
        // Cutlab 1.33.13: the label of the prototype, "N: NAME" (or just the
        // number when the cue has no name)
        QString cueName = pCue->getLabel().trimmed();
        // 1.33.21: a name that already starts with the number ("1: INTRO",
        // or just "7") is not numbered twice ("1: 1: INTRO", "7: 7")
        {
            const QString num = QString::number(hotCue + 1);
            if (cueName == num) {
                cueName.clear();
            } else if (cueName.startsWith(num + QLatin1Char(':'))) {
                cueName = cueName.mid(num.size() + 1).trimmed();
            }
        }
        // 1.33.27 (Lui): just the name ("DROP") or the number ("8"); the
        // number is no longer prepended in WaveformMark::generateImage either
        QString newLabel = cueName.isEmpty()
                ? QString::number(hotCue + 1)
                : cueName.toUpper();
        // [AI-generated text, Claude (Anthropic) — end]
        QColor newColor = mixxx::RgbColor::toQColor(pCue->getColor());
        pMark->setText(newLabel);
        pMark->setBaseColor(newColor, dimBrightThreshold);
        if (pMark->isJump()) {
            pMark->setNeedsImageUpdate();
        }
    }

    updateMarks();
}

void WaveformRenderMarkBase::updateMarks() {
    m_marks.update();
    if (m_updateImagesImmediately) {
        updateMarkImages();
    }
}

void WaveformRenderMarkBase::updateMarkImages() {
    for (const auto& pMark : m_marks) {
        if (pMark->needsImageUpdate()) {
            updateMarkImage(pMark);
        }
        if (pMark->needsEndImageUpdate()) {
            updateEndMarkImage(pMark);
        }
    }
}
