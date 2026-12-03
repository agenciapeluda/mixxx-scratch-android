#include "vinylcontrol/vinylcontrolxwax.h"

#include <QtDebug>
#include <algorithm>
#include <utility>
#include <cmath>
#include <numeric>

#include "audio/types.h"
#include "control/controlobject.h"
#include "control/controlproxy.h"
#include "moc_vinylcontrolxwax.cpp"
#include "util/defs.h"
#include "util/math.h"
#include "util/timer.h"
#include "vinylcontrol/defs_vinylcontrol.h"
#include "vinylcontrol/steadypitch.h"
#include "vinylcontrol/vinylsignalquality.h"
#include "waveform/visualplayposition.h"

/****** TODO *******
   Stuff to maybe implement here
   1) The smoothing thing that xwax does
   2) Tons of cleanup
   3) Speed up needle dropping
   4) Extrapolate small dropouts and keep track of "dynamics"
 ********************/

namespace {
constexpr int kChannels = 2;

// Cutlab 1.29: decoding in fast direction changes (flares)
// A short loss of signal (the needle bounces, the carrier dips as the
// record turns back) is bridged with the last speed, fading out: up to
// this long, then it counts as stopped like before.
constexpr double kDropoutHoldSeconds = 0.030;
constexpr double kDropoutFadeSeconds = 0.010;
// The speed read from the timecode can't change faster than a hand can
// move a record (a flare goes from +1 to -1 in some 20 ms, 100/s): single
// buffer spikes of the estimator are cut to this slope
constexpr double kMaxPitchSlewPerSecond = 400.0;
constexpr double kMaxPitch = 6.0;
// What the screen shows (BPM, % of pitch, the pitch fader): a mean of the
// speed of the record, so it stays still at a constant speed. The audio
// and the scratch keep using the raw speed.
constexpr double kShownRateSeconds = 0.35;
// Changes smaller than this (0.05 %) are not shown
constexpr double kShownRateStep = 0.0005;
// Level of the input for the DVS settings, about 10 times a second
constexpr double kLevelPublishSeconds = 0.1;
constexpr double kLevelFallPerSecond = 20.0; // dB
} // namespace

// Sample threshold below which we consider there to be no signal.
constexpr double kMinSignal = 75.0 / SAMPLE_MAXIMUM;

bool VinylControlXwax::s_bLUTInitialized = false;
QMutex VinylControlXwax::s_xwaxLUTMutex;

VinylControlXwax::VinylControlXwax(UserSettingsPointer pConfig, const QString& group)
        : VinylControl(pConfig, group),
          m_dVinylPositionOld(0.0),
          m_pWorkBuffer(MAX_BUFFER_LEN),
          m_workBufferSize(MAX_BUFFER_LEN),
          m_iQualityRingIndex(0),
          m_iQualityRingFilled(0),
          m_iQualityLastPosition(-1),
          m_dQualityLastPitch(0.0),
          m_iPosition(-1),
          m_bAtRecordEnd(false),
          m_bForceResync(false),
          m_iVCMode(static_cast<int>(mode->get())),
          m_iOldVCMode(MIXXX_VCMODE_ABSOLUTE),
          m_dOldFilePos(0.0),
          m_deltaFilePos(0.0),
          m_dOldDuration(0.0),
          m_dOldDurationInaccurate(-1.0),
          m_bWasReversed(false),
          m_iPitchRingSize(0),
          m_iPitchRingPos(0),
          m_iPitchRingFilled(0),
          m_pSteadySubtle(nullptr),
          m_pSteadyGross(nullptr),
          m_bCDControl(false),
          m_dDriftAmt(0.0),
          m_initialRelativeDriftAmt(0.0),
          m_deltaRelativeDriftAmount(0.0),
          m_dUiUpdateTime(-1.0),
          m_dSampleRate(48000.0),
          m_dLastPitch(0.0),
          m_bHasLastPitch(false),
          m_dDropoutTime(0.0),
          m_dHoldPitch(0.0),
          m_dLevelPeak(0.0),
          m_dLevelTime(0.0),
          m_dShownRate(1.0),
          m_dShownRatePublished(-1.0) {
    // TODO(rryan): Should probably live in VinylControlManager since it's not
    // specific to a VC deck.
    signalenabled->set(m_pConfig->getValueString(
                                        ConfigKey(VINYL_PREF_KEY, "show_signal_quality"))
                               .toInt());

    // Get the vinyl type and speed.
    QString strVinylType = m_pConfig->getValueString(
        ConfigKey(group,"vinylcontrol_vinyl_type"));
    QString strVinylSpeed = m_pConfig->getValueString(
        ConfigKey(group,"vinylcontrol_speed_type"));
    QString strPitchEstimator = m_pConfig->getValueString(
            ConfigKey(group, "vinylcontrol_pitch_estimator_type"));

    // libxwax indexes by C-strings so we pass libxwax string literals so we
    // don't have to deal with freeing the strings later
    const char* timecode = nullptr;

    if (strVinylType == MIXXX_VINYL_SERATOCV02VINYLSIDEA) {
        timecode = MIXXX_VINYL_SERATOCV02VINYLSIDEA_XWAX_NAME;
    } else if (strVinylType == MIXXX_VINYL_SERATOCV02VINYLSIDEB) {
        timecode = MIXXX_VINYL_SERATOCV02VINYLSIDEB_XWAX_NAME;
    } else if (strVinylType == MIXXX_VINYL_SERATOCD) {
        timecode = MIXXX_VINYL_SERATOCD_XWAX_NAME;
        m_bCDControl = true;
        // Set up very sensitive steady monitors for CDJs.
        m_pSteadySubtle = new SteadyPitch(0.06, true);
        m_pSteadyGross = new SteadyPitch(0.25, true);
    } else if (strVinylType == MIXXX_VINYL_TRAKTORSCRATCHMK1SIDEA) {
        timecode = MIXXX_VINYL_TRAKTORSCRATCHMK1SIDEA_XWAX_NAME;
    } else if (strVinylType == MIXXX_VINYL_TRAKTORSCRATCHMK1SIDEB) {
        timecode = MIXXX_VINYL_TRAKTORSCRATCHMK1SIDEB_XWAX_NAME;
    } else if (strVinylType == MIXXX_VINYL_TRAKTORSCRATCHMK2SIDEA) {
        timecode = MIXXX_VINYL_TRAKTORSCRATCHMK2SIDEA_XWAX_NAME;
    } else if (strVinylType == MIXXX_VINYL_TRAKTORSCRATCHMK2SIDEB) {
        timecode = MIXXX_VINYL_TRAKTORSCRATCHMK2SIDEB_XWAX_NAME;
    } else if (strVinylType == MIXXX_VINYL_TRAKTORSCRATCHMK2CD) {
        timecode = MIXXX_VINYL_TRAKTORSCRATCHMK2CD_XWAX_NAME;
    } else if (strVinylType == MIXXX_VINYL_MIXVIBESDVS) {
        timecode = MIXXX_VINYL_MIXVIBESDVS_XWAX_NAME;
    } else if (strVinylType == MIXXX_VINYL_MIXVIBES7INCH) {
        timecode = MIXXX_VINYL_MIXVIBES7INCH_XWAX_NAME;
    } else if (strVinylType == MIXXX_VINYL_PIONEERA) {
        timecode = MIXXX_VINYL_PIONEERA_XWAX_NAME;
    } else if (strVinylType == MIXXX_VINYL_PIONEERB) {
        timecode = MIXXX_VINYL_PIONEERB_XWAX_NAME;
    } else if (strVinylType == MIXXX_VINYL_ALGORIDDIMA) {
        timecode = MIXXX_VINYL_ALGORIDDIMA_XWAX_NAME;
    } else if (strVinylType == MIXXX_VINYL_ALGORIDDIMB) {
        timecode = MIXXX_VINYL_ALGORIDDIMB_XWAX_NAME;
    } else {
        qDebug() << "Unknown vinyl type, defaulting to" << MIXXX_VINYL_DEFAULT_XWAX_NAME;
        timecode = MIXXX_VINYL_DEFAULT_XWAX_NAME;
    }

    // If we didn't set up the steady monitors already (not CDJ), do it now.
    if (m_pSteadySubtle == nullptr) {
        m_pSteadySubtle = new SteadyPitch(0.12, false);
    }
    if (m_pSteadyGross == nullptr) {
        m_pSteadyGross = new SteadyPitch(0.5, false);
    }

    // Determine the config folder path
    std::string lut_dir_string;
    const char* lut_dir_path = nullptr;

    if (!getLutDir().isEmpty()) {
        lut_dir_string = getLutDir().toStdString();
        lut_dir_path = lut_dir_string.c_str();
    }

    // Pass the config folder path to the timecoder
    timecode_def* tc_def = timecoder_find_definition(timecode, lut_dir_path);
    if (tc_def == nullptr) {
        qDebug() << "Error finding timecode definition for " << timecode
                 << ", defaulting to" << MIXXX_VINYL_DEFAULT_XWAX_NAME;
        timecode = MIXXX_VINYL_DEFAULT_XWAX_NAME;
        tc_def = timecoder_find_definition(timecode, lut_dir_path);
    }

    double speed = 1.0;
    double rpm = 100.0 / 3.0;
    if (strVinylSpeed == MIXXX_VINYL_SPEED_45) {
        rpm = 45.0;
        speed = 1.35;
    }

    double latency = ControlObject::get(
            ConfigKey(QStringLiteral("[App]"), QStringLiteral("output_latency_ms")));
    if (latency <= 0 || latency > 200) {
        qDebug() << "Failed to get sane latency, assuming 20 as a reasonable value";
        latency = 20;
    }

    const auto sampleRate = static_cast<unsigned int>(ControlObject::get(
            ConfigKey(QStringLiteral("[App]"), QStringLiteral("samplerate"))));
    if (sampleRate > 0) {
        m_dSampleRate = sampleRate;
    }
    m_dShownRate = m_pRateRatio->get() > 0 ? m_pRateRatio->get() : 1.0;

    // Set pitch ring size to 1/4 of one revolution -- a full revolution adds
    // too much stickiness to the pitch.
    m_iPitchRingSize = static_cast<int>(60000 / (rpm * latency * 4));
    m_pPitchRing.resize(m_iPitchRingSize);

    qDebug() << "Xwax Vinyl control starting with a sample rate of:" << sampleRate;
    qDebug() << "Building timecode lookup tables for" << strVinylType << "with speed" << strVinylSpeed;

    // Initialize the timecoder structure. Use the static mutex so that we only
    // do this once across the VinylControlXwax instances.
    s_xwaxLUTMutex.lock();

    const bool use_legacy_pitch_filter = strPitchEstimator == MIXXX_VINYL_PITCH_FILTER_LEGACY;

    m_pTcDef = tc_def;
    m_dTcSpeed = speed;
    m_dNominalRpm = rpm;
    m_bTcLegacyFilter = use_legacy_pitch_filter;
    m_uiTcRate = sampleRate;
    timecoder_init(&timecoder,
            tc_def,
            speed,
            sampleRate,
            /* phono */ false,
            use_legacy_pitch_filter);
    timecoder_monitor_init(&timecoder, MIXXX_VINYL_SCOPE_SIZE);
    //Note that timecoder_init will not double-malloc the LUTs, and after this we are guaranteed
    //that the LUT has been generated unless we ran out of memory.
    s_bLUTInitialized = true;
    m_uiSafeZone = timecoder_get_safe(&timecoder);
    //}
    s_xwaxLUTMutex.unlock();

    qDebug() << "Starting vinyl control xwax thread";
}

VinylControlXwax::~VinylControlXwax() {
    delete m_pSteadySubtle;
    delete m_pSteadyGross;

    // Cleanup xwax nicely
    timecoder_monitor_clear(&timecoder);
    timecoder_clear(&timecoder);

    // TODO(rryan): This looks wrong. freeLUTs is called later by
    // VinylControlProcessor so we are probably leaking the LUTs.
    s_bLUTInitialized = false;

    m_pVCRate->set(0.0);
}

//static
void VinylControlXwax::freeLUTs() {
    s_xwaxLUTMutex.lock(); //Static mutex! We don't want two threads doing this!
    if (s_bLUTInitialized) {
        timecoder_free_lookup(); //Frees all the LUTs in xwax.
        s_bLUTInitialized = false;
    }
    s_xwaxLUTMutex.unlock();
}

QString VinylControlXwax::getLutDir() {
    QDir lutPath(m_pConfig->getSettingsPath().append("/lut/"));

    if (!lutPath.exists()) {
        if (!lutPath.mkpath(".")) {
            qWarning() << "Failed to create LUT directory at" << lutPath;
            return QString{};
        }
    }

    return lutPath.absolutePath();
}

void VinylControlXwax::syncTimecoderRate() {
    const auto rate = static_cast<unsigned int>(ControlObject::get(
            ConfigKey(QStringLiteral("[App]"), QStringLiteral("samplerate"))));
    if (rate == 0 || rate == m_uiTcRate || m_pTcDef == nullptr) {
        return;
    }
    qInfo() << "Vinyl control: audio rate is" << rate << "Hz, the timecode decoder was built for"
            << m_uiTcRate << "Hz, rebuilding it";
    s_xwaxLUTMutex.lock();
    timecoder_monitor_clear(&timecoder);
    timecoder_clear(&timecoder);
    timecoder_init(&timecoder, m_pTcDef, m_dTcSpeed, rate, /* phono */ false, m_bTcLegacyFilter);
    timecoder_monitor_init(&timecoder, MIXXX_VINYL_SCOPE_SIZE);
    s_xwaxLUTMutex.unlock();
    m_uiTcRate = rate;
    m_dSampleRate = rate;
    m_iPitchRingFilled = 0;
    m_bHasLastPitch = false;
}

bool VinylControlXwax::writeQualityReport(VinylSignalQualityReport* pReport) {
    if (pReport) {
        pReport->timecode_quality = m_fTimecodeQuality;
        pReport->angle = getAngle();
        if (timecoder.mon != nullptr) {
            memcpy(pReport->scope, timecoder.mon, sizeof(pReport->scope));
        }
        return true;
    }
    return false;
}


void VinylControlXwax::analyzeSamples(CSAMPLE* pSamples, size_t nFrames) {
    ScopedTimer t(QStringLiteral("VinylControlXwax::analyzeSamples"));
    // Cutlab: the gain of the deck (Settings > Turntables) on top of the
    // global one. Below 1 too: a hot preamp can be turned down.
    syncTimecoderRate();
    const double deckGainDb = m_pDeckGainDb->get();
    auto gain = static_cast<CSAMPLE_GAIN>(m_pVinylControlInputGain->get() *
            std::pow(10.0, deckGainDb / 20.0));
    gain = std::clamp(gain, 0.25f, 100.0f);

    size_t samplesSize = nFrames * kChannels;

    if (samplesSize > m_workBufferSize) {
        m_pWorkBuffer.resize(samplesSize);
        m_workBufferSize = samplesSize;
    }

    // Convert CSAMPLE samples to shorts, preventing overflow. The peak is
    // taken over the whole buffer.
    CSAMPLE peak = 0;
    for (int i = 0; i < static_cast<int>(samplesSize); ++i) {
        CSAMPLE sample = pSamples[i] * gain;
        peak = std::max(peak, std::fabs(sample));
        sample *= SAMPLE_MAXIMUM;

        if (sample > SAMPLE_MAXIMUM) {
            m_pWorkBuffer[i] = SAMPLE_MAXIMUM;
        } else if (sample < SAMPLE_MINIMUM) {
            m_pWorkBuffer[i] = SAMPLE_MINIMUM;
        } else {
            m_pWorkBuffer[i] = static_cast<short>(sample);
        }
    }

    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.10: cables crossed: left and right swapped before decoding
    // [AI-generated text, Claude (Anthropic) — end]
    if (m_pInvert->get() > 0) {
        for (size_t i = 0; i + 1 < samplesSize; i += kChannels) {
            std::swap(m_pWorkBuffer[i], m_pWorkBuffer[i + 1]);
        }
    }

    // Submit the samples to the xwax timecode processor. The size argument is
    // in stereo frames.
    timecoder_submit(&timecoder, m_pWorkBuffer.data(), nFrames);

    const double dt = static_cast<double>(nFrames) / m_dSampleRate;
    publishInputLevel(peak, dt);

    // Up to 1.28 only the first frame of the buffer was looked at: a buffer
    // that started near a zero crossing (often in a flare) counted as no
    // signal and the deck kept its old speed for the whole buffer.
    const bool bSignalNow = peak > kMinSignal;
    const double measuredPitch = timecoder_get_pitch(&timecoder);
    // Speed calibration of the turntable (Settings > Turntables)
    const double rpmCal = std::clamp(m_pRpmCal->get(), 0.8, 1.2);
    double dVinylPitch = measuredPitch * rpmCal;
    const double rawPitch = dVinylPitch;
    if (bSignalNow && measuredPitch > 0.5) {
        // RPM the decoder measures, before the calibration. Smoothed over
        // about 1 s and shown about 4 times a second.
        const double alpha = std::min(1.0, dt);
        m_dRawRpmSmooth = m_dRawRpmSmooth <= 0.0
                ? measuredPitch * m_dNominalRpm
                : m_dRawRpmSmooth + alpha * (measuredPitch * m_dNominalRpm - m_dRawRpmSmooth);
        m_dRawRpmTime += dt;
        if (m_dRawRpmTime >= 0.25) {
            m_dRawRpmTime = 0.0;
            m_pRpmRaw->set(std::round(m_dRawRpmSmooth * 100.0) / 100.0);
        }
    } else if (!bSignalNow) {
        m_dRawRpmSmooth = 0.0;
        m_pRpmRaw->set(0.0);
    }
    bool bHaveSignal = bSignalNow;
    bool bBridging = false;
    if (bSignalNow) {
        m_dDropoutTime = 0.0;
        dVinylPitch = limitPitch(dVinylPitch, dt);
        m_dHoldPitch = dVinylPitch;
    } else if (m_bHasLastPitch && m_dDropoutTime < kDropoutHoldSeconds) {
        // A short loss: carry on with the last speed, fading out
        m_dDropoutTime += dt;
        dVinylPitch = m_dHoldPitch * std::exp(-m_dDropoutTime / kDropoutFadeSeconds);
        m_dLastPitch = dVinylPitch;
        bHaveSignal = true;
        bBridging = true;
    } else {
        m_bHasLastPitch = false;
        m_dLastPitch = 0.0;
    }

    //TODO: Move all these config object get*() calls to an "updatePrefs()" function,
    //        and make that get called when any options get changed in the preferences dialog, rather than
    //        polling every time we get a buffer.

    // Check if vinyl control is enabled...
    m_bIsEnabled = enabled && checkEnabled(m_bIsEnabled, enabled->toBool());

    if (bSignalNow) {
        // Always analyze the input samples
        m_iPosition = timecoder_get_position(&timecoder, nullptr);
        //Notify the UI if the timecode quality is good
        double qualityPitch = rawPitch;
        establishQuality(qualityPitch);
    } else if (bBridging) {
        // No position while bridging
        m_iPosition = -1;
    }

    //are we even playing and enabled at all?
    if (!m_bIsEnabled) {
        return;
    }

    // Has a new track been loaded? Currently we use track duration which is
    // integer seconds in the song. However, for calculations we need the
    // higher-accuracy duration found by dividing the track samples by the
    // samplerate.
    // TODO(XXX): we should really sync on all track changes
    // TODO(rryan): Should we calculate the true duration to check if it
    // changed?  It's just an extra division by trackSampleRate.
    double duration_inaccurate = duration->get();
    if (duration_inaccurate != m_dOldDurationInaccurate) {
        m_bForceResync = true;
        m_dOldDurationInaccurate = duration_inaccurate;
        m_dOldDuration = trackSamples->get() / 2 / trackSampleRate->get();

        // we were at record end, so turn it off and restore mode
        if(m_bAtRecordEnd) {
            disableRecordEndMode();
            if (m_iOldVCMode == MIXXX_VCMODE_CONSTANT) {
                m_iVCMode = MIXXX_VCMODE_RELATIVE;
            } else {
                m_iVCMode = m_iOldVCMode;
            }
        }
    }

    // make sure m_dVinylPosition only has good values
    if (m_iPosition != -1) {
        m_dVinylPosition = static_cast<double>(m_iPosition) / 1000.0 - m_iLeadInTime;
    }

    // Get the playback position in the file in seconds.
    const double fractionalPos = m_visualPlayPos->getEnginePlayPos();
    const double filePosition = fractionalPos * m_dOldDuration;

    int reportedMode = static_cast<int>(mode->get());
    bool reportedPlayButton = playButton->toBool();

    if (m_iVCMode != reportedMode) {
        //if we are playing, don't allow change
        //to absolute mode (would cause sudden track skip)
        if (reportedPlayButton && reportedMode == MIXXX_VCMODE_ABSOLUTE) {
            m_iVCMode = MIXXX_VCMODE_RELATIVE;
            mode->set((double)m_iVCMode);
        } else {
            // go ahead and switch
            m_iVCMode = reportedMode;
            if (reportedMode == MIXXX_VCMODE_ABSOLUTE) {
                m_bForceResync = true;
            }
        }

        //if we are out of error mode...
        if (vinylStatus->get() == VINYL_STATUS_ERROR &&
                m_iVCMode == MIXXX_VCMODE_RELATIVE) {
            vinylStatus->set(VINYL_STATUS_OK);
        }
    }

    //if looping has been enabled, don't allow absolute mode
    if (loopEnabled->toBool() && m_iVCMode == MIXXX_VCMODE_ABSOLUTE) {
        m_iVCMode = MIXXX_VCMODE_RELATIVE;
        mode->set((double)m_iVCMode);
    }

    // Don't allow cueing mode to be enabled in absolute mode.
    if (m_iVCMode == MIXXX_VCMODE_ABSOLUTE &&
            cueing->get() != MIXXX_RELATIVE_CUE_OFF) {
        cueing->set(MIXXX_RELATIVE_CUE_OFF);
    }

    //are we newly playing near the end of the record?  (in absolute mode, this happens
    //when the filepos is past safe (more accurate),
    //but it can also happen in relative mode if the vinylpos is nearing the end
    //If so, change to constant mode so DJ can move the needle safely

    if (!m_bAtRecordEnd && reportedPlayButton) {
        if (m_iVCMode == MIXXX_VCMODE_ABSOLUTE &&
                (filePosition + m_iLeadInTime) * 1000.0 > m_uiSafeZone &&
                !m_bForceResync) {
            // corner case: we are waiting for resync so don't enable just yet
            enableRecordEndMode();
        } else if (m_iVCMode != MIXXX_VCMODE_ABSOLUTE &&
                       m_iPosition != -1 &&
                       m_iPosition > static_cast<int>(m_uiSafeZone)) {
            enableRecordEndMode();
        }
    }

    if (m_bAtRecordEnd) {
        //if m_bAtRecordEnd was true, maybe it no longer applies:

        if (!reportedPlayButton) {
            //if we turned off play button, also disable
            disableRecordEndMode();
        } else if (m_iPosition != -1 &&
                   m_iPosition <= static_cast<int>(m_uiSafeZone) &&
                   m_dVinylPosition > 0 &&
                   checkSteadyPitch(dVinylPitch, filePosition) > 0.5) {
            // if good position, and safe, and not in lead-in, and steady,
            // disable
            disableRecordEndMode();
        }

        if (m_bAtRecordEnd) {
            //ok, it's still valid, blink
            if ((reportedPlayButton && (int)(filePosition * 2.0) % 2) ||
                    (!reportedPlayButton && (int)(m_iPosition / 500.0) % 2)) {
                vinylStatus->set(VINYL_STATUS_WARNING);
            } else {
                vinylStatus->set(VINYL_STATUS_DISABLED);
            }
        }
    }

    if (m_iVCMode == MIXXX_VCMODE_CONSTANT) {
        // when we enabled constant mode we set the rate slider
        // now we just either set scratch val to 0 (stops playback)
        // or 1 (plays back at that rate)

        double newScratch = reportedPlayButton ? m_pRateRatio->get() : 0.0;
        m_pVCRate->set(newScratch);

        // is there any reason we'd need to do anything else?
        return;
    }

    // CONSTANT MODE NO LONGER APPLIES...

    // When there's a timecode signal available
    // This is set when we analyze samples (no need for lock I think)
    if(bHaveSignal) {
        //POSITION: MAYBE  PITCH: YES

        if (m_iPosition != -1) {
            //POSITION: YES  PITCH: YES

            bool reversed = static_cast<bool>(reverseButton->get());
            if (!reversed && m_bWasReversed) {
                resetSteadyPitch(dVinylPitch, m_dVinylPosition);
            }
            m_bWasReversed = reversed;

            //save the absolute amount of drift for when we need to estimate vinyl position
            m_dDriftAmt = m_dVinylPosition - filePosition;

            if (m_iVCMode == MIXXX_VCMODE_RELATIVE) {
                m_deltaFilePos = filePosition - m_dOldFilePos;
                m_deltaRelativeDriftAmount = calcDeltaRelativeDriftAmount(m_deltaFilePos);
            }

            //qDebug() << "drift" << m_dDriftAmt;

            if (m_bForceResync) {
                //if forceresync was set but we're no longer absolute,
                //it no longer applies
                //if we're in relative mode then we'll do a sync
                //because it might select a cue
                if (m_iVCMode == MIXXX_VCMODE_ABSOLUTE ||
                        (m_iVCMode == MIXXX_VCMODE_RELATIVE && cueing->toBool())) {
                    syncPosition();
                    resetSteadyPitch(dVinylPitch, m_dVinylPosition);
                }
                m_bForceResync = false;
            } else if (fabs(m_dDriftAmt) > 0.1 &&
                    m_dVinylPosition < -2.0) {
                // At first I thought it was a bug to resync to lead-in in relative mode,
                // but after using it that way it's actually pretty convenient.
                // qDebug() << "Vinyl lead-in";
                syncPosition();
                resetSteadyPitch(dVinylPitch, m_dVinylPosition);
                if (uiUpdateTime(filePosition)) {
                    showRate(fabs(dVinylPitch), true);
                }
            } else if (m_iVCMode == MIXXX_VCMODE_ABSOLUTE &&
                    (fabs(m_dVinylPosition - m_dVinylPositionOld) >= 5.0)) {
                //If the position from the timecode is more than a few seconds off, resync the position.
                //qDebug() << "resync position (>15.0 sec)";
                //qDebug() << m_dVinylPosition << m_dVinylPositionOld << m_dVinylPosition - m_dVinylPositionOld;
                syncPosition();
                resetSteadyPitch(dVinylPitch, m_dVinylPosition);
            } else if (m_iVCMode == MIXXX_VCMODE_ABSOLUTE && m_bCDControl &&
                    fabs(m_dVinylPosition - m_dVinylPositionOld) >= 0.1) {
                //qDebug() << "CDJ resync position (>0.1 sec)";
                syncPosition();
                resetSteadyPitch(dVinylPitch, m_dVinylPosition);
            } else if (fractionalPos >= 1.0 && dVinylPitch > 0) {
                //end of track, force stop
                togglePlayButton(false);
                resetSteadyPitch(0.0, 0.0);
                m_pVCRate->set(0.0);
                m_iPitchRingPos = 0;
                m_iPitchRingFilled = 0;
                return;
            } else {
                togglePlayButton(checkSteadyPitch(dVinylPitch, filePosition) > 0.5);
            }

            m_dVinylPositionOld = m_dVinylPosition;
        } else {
            //POSITION: NO  PITCH: YES
            //if we don't have valid position, we're not playing so reset time to current
            //estimate vinyl position

            if (fractionalPos >= 1.0 && dVinylPitch > 0) {
                //end of track, force stop
                togglePlayButton(false);
                resetSteadyPitch(0.0, 0.0);
                m_pVCRate->set(0.0);
                m_iPitchRingPos = 0;
                m_iPitchRingFilled = 0;
                return;
            }

            if (m_iVCMode == MIXXX_VCMODE_ABSOLUTE &&
                    fabs(dVinylPitch) < 0.05 &&
                    fabs(m_dDriftAmt) >= 1.0) {
                //qDebug() << "slow, out of sync, syncing position";
                syncPosition();
            }

            m_dVinylPositionOld = filePosition + m_dDriftAmt;

            if (dVinylPitch > 0.2) {
                togglePlayButton(checkSteadyPitch(dVinylPitch, filePosition) > 0.5);
            }
        }

        // Vinyl rate is exactly what is detected.
        m_pVCRate->set(dVinylPitch);

        //playbutton status may have changed
        reportedPlayButton = playButton->toBool();

        if (reportedPlayButton) {
            // Only add to the ring if pitch is stable
            m_pPitchRing[m_iPitchRingPos] = dVinylPitch;
            if (m_iPitchRingFilled < m_iPitchRingSize) {
                m_iPitchRingFilled++;
            }
            m_iPitchRingPos = (m_iPitchRingPos + 1) % m_iPitchRingSize;
        } else {
            // Reset ring if pitch isn't steady
            m_iPitchRingPos = 0;
            m_iPitchRingFilled = 0;
        }

        // Smoothed pitch is only used for UI display, not actual rate.
        double averagePitch = 0.0;
        if (m_iPosition != -1 && reportedPlayButton) {
            for (int i = 0; i < m_iPitchRingFilled; ++i) {
                averagePitch += m_pPitchRing[i];
            }
            averagePitch /= m_iPitchRingFilled;
            // Round out some of the noise
            averagePitch = round(averagePitch * 10000.0);
            averagePitch /= 10000.0;
        } else {
            averagePitch = dVinylPitch;
        }

        // Cutlab: the screen shows a mean of the speed of the record while
        // it plays steady; scratching, stopped or out of range it keeps
        // what it showed (up to 1.28 it jumped to 0 % each time)
        if (reportedPlayButton && !scratching->toBool() && !bBridging &&
                dVinylPitch < 1.9 && dVinylPitch > 0.2) {
            const double alpha = 1.0 - std::exp(-dt / kShownRateSeconds);
            m_dShownRate += alpha * (averagePitch - m_dShownRate);
            if (uiUpdateTime(filePosition)) {
                showRate(m_dShownRate, false);
                m_dUiUpdateTime = filePosition;
            }
        }

        m_dOldFilePos = filePosition;
    } else {
        // No pitch data available (the needle is up/stopped.... or *really*
        // crappy signal)

        //POSITION: NO  PITCH: NO
        //if it's been a long time, we're stopped.
        //if it hasn't been long,
        //let the track play a bit more before deciding we've stopped

        // Cutlab: the screen keeps the last tempo (like a record that stops)

        if (fabs(filePosition - m_dOldFilePos) >= 0.3 ||
                filePosition == m_dOldFilePos) {
            //We are not playing any more
            togglePlayButton(false);
            resetSteadyPitch(0.0, 0.0);
            m_pVCRate->set(0.0);
            //resetSteadyPitch(dVinylPitch, filePosition);
            // Notify the UI that the timecode quality is garbage/missing.
            m_fTimecodeQuality = 0.0f;
            m_dQualityLastPitch = 0.0;
            m_iQualityLastPosition = -1;
            m_iQualityRingIndex = 0;
            m_iQualityRingFilled = 0;
            m_bForceResync = true;
            vinylStatus->set(VINYL_STATUS_OK);
        }
    }
}

// returns the delta between the current drift amount and the last reset value of the drift amount.
double VinylControlXwax::calcDeltaRelativeDriftAmount(double deltaFilePos) {
    // Reset m_relativeDriftAmtMem in case of needle drop, file position change (hotcue, loop etc.),
    // when passthrough is enabled or is playing in reverse
    if (std::fabs(m_deltaRelativeDriftAmount) > 1.5 ||
            std::fabs(deltaFilePos) > 0.03 || // TODO: thresholds to adjust probably
            m_passthroughEnabled.toBool() || reverseButton->toBool() ||
            m_scratchPositionEnabled.toBool()) {
        m_initialRelativeDriftAmt = m_dDriftAmt;
    }

    return m_dDriftAmt - m_initialRelativeDriftAmt;
}

void VinylControlXwax::enableRecordEndMode() {
    qDebug() << "record end, setting constant mode";
    vinylStatus->set(VINYL_STATUS_WARNING);
    enableConstantMode();
    m_bAtRecordEnd = true;
}

void VinylControlXwax::enableConstantMode() {
    m_iOldVCMode = m_iVCMode;
    m_iVCMode = MIXXX_VCMODE_CONSTANT;
    mode->set((double)m_iVCMode);
    togglePlayButton(true);
    double rate = m_pVCRate->get();
    showRate(fabs(rate), true);
    m_pVCRate->set(rate);
}

void VinylControlXwax::enableConstantMode(double rate) {
    m_iOldVCMode = m_iVCMode;
    m_iVCMode = MIXXX_VCMODE_CONSTANT;
    mode->set((double)m_iVCMode);
    togglePlayButton(true);
    showRate(fabs(rate), true);
    m_pVCRate->set(rate);
}

void VinylControlXwax::disableRecordEndMode() {
    vinylStatus->set(VINYL_STATUS_OK);
    m_bAtRecordEnd = false;
    m_iVCMode = MIXXX_VCMODE_RELATIVE;
    mode->set((double)m_iVCMode);
}

void VinylControlXwax::togglePlayButton(bool on) {
    if (m_bIsEnabled && (playButton->get() > 0) != on) {
        playButton->set((float)on); //and we all float on all right
    }
}

void VinylControlXwax::resetSteadyPitch(double pitch, double time) {
    m_pSteadySubtle->reset(pitch, time);
    m_pSteadyGross->reset(pitch, time);
}

double VinylControlXwax::checkSteadyPitch(double pitch, double time) {
    // If the track is in reverse we can't really know what's going on.
    if (m_bWasReversed) {
        return 0;
    }
    if (m_pSteadyGross->check(pitch, time) < 0.5) {
        scratching->set(1.0);
    } else {
        scratching->set(0.0);
    }
    return m_pSteadySubtle->check(pitch, time);
}

//Synchronize Mixxx's position to the position of the timecoded vinyl.
void VinylControlXwax::syncPosition() {
    //qDebug() << "sync position" << m_dVinylPosition / m_dOldDuration;
    // VinylPos in seconds / total length of song.
    vinylSeek->set(m_dVinylPosition / m_dOldDuration);
}

bool VinylControlXwax::checkEnabled(bool was, bool is) {
    // if we're not enabled, but the last object was, try turning ourselves on
    // XXX: is this just a race that's working right now?
    if (!is && wantenabled->get() > 0) {
        enabled->set(true);
        wantenabled->set(false); //don't try to do this over and over
        return true; //optimism!
    }

    if (was != is) {
        // we reset the scratch value, but we don't reset the rate slider.
        // This means if we are playing, and we disable vinyl control,
        // the track will keep playing at the previous rate.
        // This allows for single-deck control, dj handoffs, etc.

        togglePlayButton(playButton->toBool() || fabs(m_pVCRate->get()) > 0.05);
        m_pVCRate->set(m_pRateRatio->get());
        resetSteadyPitch(0.0, 0.0);
        m_bForceResync = true;
        if (!was) {
            m_dOldFilePos = 0.0;
        }
        m_iVCMode = static_cast<int>(mode->get());
        m_bAtRecordEnd = false;
    }

    if (is && !was) {
        vinylStatus->set(VINYL_STATUS_OK);
    } else if (!is) {
        vinylStatus->set(VINYL_STATUS_DISABLED);
    }

    return is;
}

double VinylControlXwax::limitPitch(double pitch, double dt) {
    if (!std::isfinite(pitch)) {
        pitch = m_dLastPitch;
    }
    pitch = std::clamp(pitch, -kMaxPitch, kMaxPitch);
    if (m_bHasLastPitch) {
        const double maxStep = kMaxPitchSlewPerSecond * dt;
        pitch = std::clamp(pitch, m_dLastPitch - maxStep, m_dLastPitch + maxStep);
    }
    m_dLastPitch = pitch;
    m_bHasLastPitch = true;
    return pitch;
}

void VinylControlXwax::showRate(double rate, bool now) {
    // With SYNC on the deck shows the tempo of the sync, the record only
    // moves its position
    if (m_pSyncEnabled->toBool()) {
        m_dShownRate = rate;
        return;
    }
    if (now) {
        m_dShownRate = rate;
    }
    const double shown = std::round(rate * 10000.0) / 10000.0;
    if (now || m_dShownRatePublished < 0 ||
            std::fabs(shown - m_dShownRatePublished) >= kShownRateStep) {
        m_dShownRatePublished = shown;
        m_pRateRatio->set(shown);
    }
}

void VinylControlXwax::publishInputLevel(CSAMPLE peak, double dt) {
    // Peak that falls slowly, in dBFS, about 10 times a second
    const double peakDb = peak > 0 ? 20.0 * std::log10(static_cast<double>(peak)) : -90.0;
    const double fallen = m_dLevelPeak - kLevelFallPerSecond * dt;
    m_dLevelPeak = std::max({peakDb, fallen, -90.0});
    m_dLevelTime += dt;
    if (m_dLevelTime >= kLevelPublishSeconds) {
        m_dLevelTime = 0.0;
        m_pInputLevel->set(std::round(m_dLevelPeak * 10.0) / 10.0);
        m_pQuality->set(std::round(m_fTimecodeQuality * 100.0f) / 100.0);
    }
}

bool VinylControlXwax::uiUpdateTime(double now) {
    if (m_dUiUpdateTime > now || now - m_dUiUpdateTime > 0.05) {
        m_dUiUpdateTime = now;
        return true;
    }
    return false;
}

int VinylControlXwax::getPositionQuality() {
    int positionQualityPercent;

    if (m_iPosition == -1) {
        // No position code - happens when control vinyl is spinning slow (or during scratching) or the setup is incorrect
        positionQualityPercent = 0;
    } else if ((m_iPosition <= m_iQualityLastPosition - 5) ||
            (m_iPosition >= m_iQualityLastPosition + 5)) {
        // Position code changed not by more than 5. This indicates a normal spinning control vinyl.
        positionQualityPercent = 100;
    } else {
        // Position code changed by more than 5. This indicates a fast spinning control vinyl, a jumping needle or a false signal.
        // This covers also the case of m_iQualityLastPosition == -1
        positionQualityPercent = 50;
    }

    m_iQualityLastPosition = m_iPosition;

    return positionQualityPercent;
}

int VinylControlXwax::getPitchQuality(double& pitch) {
    int pitchQualityPercent;

    if (m_iQualityRingFilled == 0) {
        m_dQualityLastPitch = pitch;
        pitchQualityPercent = 0;
        return pitchQualityPercent; // First value - but at least two values needed for calculation
    }

    double pitchDifference = pitch - m_dQualityLastPitch;
    m_dQualityLastPitch = pitch;

    if (pitchDifference != 0) {
        double pitchStability = std::fabs(pitch / pitchDifference);

        if (pitchStability < 3.0) {
            // Unlikely that this pitch difference is from a proper set up control vinyl
            pitchQualityPercent = 0;
        } else if (pitchStability > 6.0) {
            // Typical pitch difference for normal spinning control vinyl
            pitchQualityPercent = 100;
        } else {
            // Weak pitch difference for a control vinyl slow spinning ,or for scratching
            pitchQualityPercent = 75;
        }
    } else {
        // Unlikely case of two identical float values for pitch
        pitchQualityPercent = 0;
    }
    return pitchQualityPercent;
}

void VinylControlXwax::establishQuality(double& pitch) {
    m_iQualityRing[m_iQualityRingIndex] = getPositionQuality() + getPitchQuality(pitch);
    m_fTimecodeQuality = std::max<float>(0.0,
            std::min<float>(1.0,
                    static_cast<float>(std::accumulate(m_iQualityRing,
                            m_iQualityRing + m_iQualityRingFilled,
                            0)) /
                            2.0f / 100.0f /
                            static_cast<float>(
                                    m_iQualityRingFilled))); // Two information in percent per datapoint

    if (m_iQualityRingFilled < QUALITY_RING_SIZE) {
        m_iQualityRingFilled++;
    }

    m_iQualityRingIndex = (m_iQualityRingIndex + 1) % QUALITY_RING_SIZE;
}

float VinylControlXwax::getAngle() {
    float pos = timecoder_get_position(&timecoder, nullptr);

    if (pos == -1) {
        return -1.0;
    }

    const auto rps = static_cast<float>(timecoder_revs_per_sec(&timecoder));
    // Invert angle to make vinyl spin direction correct.
    return 360 - (static_cast<int>(pos / 1000.0f * 360.0f * rps) % 360);
}
