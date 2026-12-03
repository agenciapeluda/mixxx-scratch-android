#pragma once

#include "control/pollingcontrolproxy.h"
#include "engine/controls/enginecontrol.h"
#include "preferences/usersettings.h"
#include "track/track_decl.h"

class ControlObject;
class ControlPushButton;

class VinylControlControl : public EngineControl {
    Q_OBJECT
  public:
    VinylControlControl(const QString& group, UserSettingsPointer pConfig);

    // If the engine asks for a seek, we may need to disable absolute mode.
    void notifySeekQueued();
    bool isEnabled();
    bool isScratching();
    void trackLoaded(TrackPointer pNewTrack) override;

  signals:
    void noVinylControlInputConfigured();

  private slots:
    void slotControlEnabledChangeRequest(double v);
    void slotControlVinylSeek(double fractionalPos);

  private:
    std::unique_ptr<ControlObject> m_pControlVinylRate;
    std::unique_ptr<ControlObject> m_pControlVinylSeek;
    std::unique_ptr<ControlObject> m_pControlVinylSpeedType;
    std::unique_ptr<ControlObject> m_pControlVinylStatus;
    std::unique_ptr<ControlPushButton> m_pControlVinylScratching;
    std::unique_ptr<ControlPushButton> m_pControlVinylMode;
    std::unique_ptr<ControlPushButton> m_pControlVinylEnabled;
    std::unique_ptr<ControlPushButton> m_pControlVinylWantEnabled;
    std::unique_ptr<ControlPushButton> m_pControlVinylCueing;
    std::unique_ptr<ControlPushButton> m_pControlVinylSignalEnabled;
    // Cutlab: input gain of this deck in dB (saved) and the level of its
    // input after the gain, in dBFS (peak, -90 silence)
    std::unique_ptr<ControlObject> m_pControlVinylGainDb;
    std::unique_ptr<ControlObject> m_pControlVinylInputLevel;
    std::unique_ptr<ControlObject> m_pControlVinylRpmRaw;
    std::unique_ptr<ControlObject> m_pControlVinylRpmCal;
    std::unique_ptr<ControlObject> m_pControlVinylInvert;
    // Cutlab: how well the timecode is read, 0 to 1, for the DVS badge
    std::unique_ptr<ControlObject> m_pControlVinylQuality;
    PollingControlProxy m_playEnabled;
    PollingControlProxy m_inputConfigured;

    TrackPointer m_pTrack; // is written from an engine worker thread

    bool m_bSeekRequested;
};
