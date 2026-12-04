package org.mixxx;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.app.Service;
import android.content.Context;
import android.content.Intent;
import android.content.pm.ServiceInfo;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.drawable.Icon;
import android.media.MediaMetadata;
import android.media.session.MediaSession;
import android.media.session.PlaybackState;
import android.os.Build;
import android.os.IBinder;
import android.util.Log;

// [AI-generated text, Claude (Anthropic) — start]
/// Cutlab 1.33.45: a player notification (lock screen and notification
/// shade, like Spotify) with the track that is sounding: cover, title,
/// artist, deck and BPM, its position, play/pause and "next" (mix now to
/// the next track of the Auto DJ queue). The buttons of Bluetooth headsets
/// are ignored on purpose, so they never stop a set by accident.
/// Mixxx (QmlCutlab) calls update() and stop(); the buttons come back to
/// it through the native command().
// [AI-generated text, Claude (Anthropic) — end]
public class NowPlayingService extends Service {
    private static final String TAG = "CutlabNowPlaying";
    private static final String CHANNEL_ID = "now_playing";
    private static final int NOTIFICATION_ID = 7431;
    private static final String ACTION_UPDATE = "org.mixxx.nowplaying.UPDATE";
    private static final String ACTION_PLAY_PAUSE = "org.mixxx.nowplaying.PLAY_PAUSE";
    private static final String ACTION_NEXT = "org.mixxx.nowplaying.NEXT";

    public static final int COMMAND_PLAY_PAUSE = 1;
    public static final int COMMAND_NEXT = 2;

    private static native void nowPlayingCommand(int command);

    // The state the notification shows; written by update(), read on the
    // service's (main) thread
    private static String sTitle = "";
    private static String sArtist = "";
    private static String sDetail = "";
    private static Bitmap sCover;
    private static boolean sPlaying;
    private static boolean sCanNext;
    private static long sPositionMs;
    private static long sDurationMs;
    private static float sSpeed = 1f;

    private MediaSession mSession;

    public static void update(Context context, String title, String artist, String detail,
            byte[] cover, boolean playing, boolean canNext, long positionMs, long durationMs,
            float speed) {
        synchronized (NowPlayingService.class) {
            sTitle = title != null ? title : "";
            sArtist = artist != null ? artist : "";
            sDetail = detail != null ? detail : "";
            if (cover != null) {
                sCover = cover.length > 0
                        ? BitmapFactory.decodeByteArray(cover, 0, cover.length) : null;
            }
            sPlaying = playing;
            sCanNext = canNext;
            sPositionMs = positionMs;
            sDurationMs = durationMs;
            sSpeed = speed;
        }
        Intent intent = new Intent(context, NowPlayingService.class).setAction(ACTION_UPDATE);
        try {
            context.startForegroundService(intent);
        } catch (RuntimeException e) {
            Log.w(TAG, "Unable to show the player notification", e);
        }
    }

    public static void stop(Context context) {
        context.stopService(new Intent(context, NowPlayingService.class));
    }

    @Override
    public void onCreate() {
        super.onCreate();
        mSession = new MediaSession(this, "Cutlab");
        mSession.setCallback(new MediaSession.Callback() {
            @Override
            public boolean onMediaButtonEvent(Intent mediaButtonIntent) {
                // Headset and Bluetooth buttons: ignored, so they never
                // pause a set by accident
                return true;
            }

            @Override
            public void onPlay() {
                sendCommand(COMMAND_PLAY_PAUSE);
            }

            @Override
            public void onPause() {
                sendCommand(COMMAND_PLAY_PAUSE);
            }

            @Override
            public void onSkipToNext() {
                sendCommand(COMMAND_NEXT);
            }
        });
        mSession.setActive(true);
    }

    private static void sendCommand(int value) {
        try {
            nowPlayingCommand(value);
        } catch (UnsatisfiedLinkError e) {
            Log.w(TAG, "Mixxx is not running", e);
        }
    }

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        final String action = intent != null ? intent.getAction() : null;
        if (ACTION_PLAY_PAUSE.equals(action)) {
            sendCommand(COMMAND_PLAY_PAUSE);
        } else if (ACTION_NEXT.equals(action)) {
            sendCommand(COMMAND_NEXT);
        }
        show();
        return START_NOT_STICKY;
    }

    private PendingIntent actionIntent(String action, int requestCode) {
        Intent intent = new Intent(this, NowPlayingService.class).setAction(action);
        return PendingIntent.getService(this, requestCode, intent,
                PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT);
    }

    private void show() {
        String title;
        String artist;
        String detail;
        Bitmap cover;
        boolean playing;
        boolean canNext;
        long position;
        long duration;
        float speed;
        synchronized (NowPlayingService.class) {
            title = sTitle;
            artist = sArtist;
            detail = sDetail;
            cover = sCover;
            playing = sPlaying;
            canNext = sCanNext;
            position = sPositionMs;
            duration = sDurationMs;
            speed = sSpeed;
        }

        MediaMetadata.Builder metadata = new MediaMetadata.Builder()
                .putString(MediaMetadata.METADATA_KEY_TITLE, title)
                .putString(MediaMetadata.METADATA_KEY_ARTIST, artist)
                .putString(MediaMetadata.METADATA_KEY_ALBUM, detail)
                .putLong(MediaMetadata.METADATA_KEY_DURATION, duration);
        if (cover != null) {
            metadata.putBitmap(MediaMetadata.METADATA_KEY_ALBUM_ART, cover);
        }
        mSession.setMetadata(metadata.build());
        long actions = PlaybackState.ACTION_PLAY | PlaybackState.ACTION_PAUSE
                | PlaybackState.ACTION_PLAY_PAUSE;
        if (canNext) {
            actions |= PlaybackState.ACTION_SKIP_TO_NEXT;
        }
        mSession.setPlaybackState(new PlaybackState.Builder()
                .setActions(actions)
                .setState(playing ? PlaybackState.STATE_PLAYING : PlaybackState.STATE_PAUSED,
                        position, playing ? speed : 0f)
                .build());

        NotificationManager manager = getSystemService(NotificationManager.class);
        if (manager.getNotificationChannel(CHANNEL_ID) == null) {
            NotificationChannel channel = new NotificationChannel(
                    CHANNEL_ID, "Sonando", NotificationManager.IMPORTANCE_LOW);
            channel.setShowBadge(false);
            manager.createNotificationChannel(channel);
        }
        Notification.Builder builder = new Notification.Builder(this, CHANNEL_ID)
                .setSmallIcon(getApplicationInfo().icon)
                .setContentTitle(title)
                .setContentText(artist)
                .setSubText(detail)
                .setOngoing(playing)
                .setOnlyAlertOnce(true)
                .setShowWhen(false)
                .setVisibility(Notification.VISIBILITY_PUBLIC)
                .setCategory(Notification.CATEGORY_TRANSPORT);
        if (cover != null) {
            builder.setLargeIcon(cover);
        }
        Intent openApp = getPackageManager().getLaunchIntentForPackage(getPackageName());
        if (openApp != null) {
            builder.setContentIntent(PendingIntent.getActivity(this, 0, openApp,
                    PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT));
        }
        builder.addAction(new Notification.Action.Builder(
                Icon.createWithResource(this,
                        playing ? android.R.drawable.ic_media_pause
                                : android.R.drawable.ic_media_play),
                playing ? "Pausa" : "Play",
                actionIntent(ACTION_PLAY_PAUSE, 1))
                        .build());
        int[] compact;
        if (canNext) {
            builder.addAction(new Notification.Action.Builder(
                    Icon.createWithResource(this, android.R.drawable.ic_media_next),
                    "Mezclar al siguiente",
                    actionIntent(ACTION_NEXT, 2))
                            .build());
            compact = new int[] {0, 1};
        } else {
            compact = new int[] {0};
        }
        builder.setStyle(new Notification.MediaStyle()
                .setMediaSession(mSession.getSessionToken())
                .setShowActionsInCompactView(compact));

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(NOTIFICATION_ID, builder.build(),
                        ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK);
            } else {
                startForeground(NOTIFICATION_ID, builder.build());
            }
        } catch (RuntimeException e) {
            Log.w(TAG, "Unable to run the player notification in the foreground", e);
            stopSelf();
        }
    }

    @Override
    public void onDestroy() {
        if (mSession != null) {
            mSession.setActive(false);
            mSession.release();
            mSession = null;
        }
        super.onDestroy();
    }

    @Override
    public IBinder onBind(Intent intent) {
        return null;
    }
}
