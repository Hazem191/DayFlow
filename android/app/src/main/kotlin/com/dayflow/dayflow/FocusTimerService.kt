package com.dayflow.dayflow

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import androidx.core.app.NotificationCompat
import org.json.JSONArray
import org.json.JSONObject

/**
 * Keeps a running focus session alive and visible: a foreground service with an
 * ongoing notification that counts down with the system chronometer, so it stays
 * accurate when the app is backgrounded, throttled or swiped away.
 *
 * The session state lives in SharedPreferences, which is what lets the service
 * rebuild itself after a process death or a reboot.
 */
class FocusTimerService : Service() {
    companion object {
        // v2: channels are immutable once created, so the 1.6.0 channel that was made
        // LOW importance with no sound can never be improved in place.
        const val CHANNEL_ID = "dayflow_focus_v2"
        private const val OLD_CHANNEL_ID = "dayflow_focus"
        private const val PREFS = "dayflow_focus"
        private const val KEY = "session"
        const val ACTION_START = "com.dayflow.dayflow.focus.START"
        const val ACTION_PAUSE = "com.dayflow.dayflow.focus.PAUSE"
        const val ACTION_RESUME = "com.dayflow.dayflow.focus.RESUME"
        const val ACTION_STOP = "com.dayflow.dayflow.focus.STOP"
        private const val NOTIFICATION_ID = 9100

        fun prefs(context: Context) = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

        fun saveState(context: Context, state: JSONObject?) {
            val e = prefs(context).edit()
            if (state == null) e.remove(KEY) else e.putString(KEY, state.toString())
            e.apply()
        }

        fun readState(context: Context): JSONObject? {
            val raw = prefs(context).getString(KEY, null) ?: return null
            return try {
                JSONObject(raw)
            } catch (e: Exception) {
                null
            }
        }

        private const val PENDING = "pending"

        /**
         * Sessions that ended while the app was not running. The service is the
         * one that ends a session, so it is the one that records it; the app
         * drains this queue into the database on launch and on resume.
         */
        fun queueCompletion(context: Context, state: JSONObject, completed: Boolean) {
            if (state.optBoolean("breakMode", false)) return
            val durationMin = (state.optLong("durationMs", 0) / 60000L).toInt()
            val remainingMs = if (state.optBoolean("paused", false)) state.optLong("remaining", 0)
            else (state.optLong("endAt", 0) - System.currentTimeMillis()).coerceAtLeast(0)
            val spent = if (completed) durationMin
            else (durationMin - (remainingMs / 60000L).toInt()).coerceAtLeast(0)
            if (spent < 1) return
            val prefs = prefs(context)
            val arr = try {
                JSONArray(prefs.getString(PENDING, "[]"))
            } catch (e: Exception) {
                JSONArray()
            }
            val rec = JSONObject()
            rec.put("activityId", state.optInt("activityId", 0))
            rec.put("minutes", spent)
            rec.put("completed", completed)
            rec.put("startedAt", state.optLong("startedAt", System.currentTimeMillis()))
            arr.put(rec)
            prefs.edit().putString(PENDING, arr.toString()).apply()
        }

        /** Hands the queued records to the app and clears them, atomically enough. */
        fun drainCompletions(context: Context): String {
            val prefs = prefs(context)
            val raw = prefs.getString(PENDING, "[]") ?: "[]"
            prefs.edit().putString(PENDING, "[]").apply()
            return raw
        }

        /** True when a session is still running and has time left. */
        fun isLive(context: Context, now: Long = System.currentTimeMillis()): Boolean {
            val s = readState(context) ?: return false
            if (s.optBoolean("paused", false)) return s.optLong("remaining", 0) > 0
            return s.optLong("endAt", 0) > now
        }
    }

    private val handler = Handler(Looper.getMainLooper())
    private var ticker: Runnable? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        createChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_PAUSE -> {
                val s = readState(this)
                if (s == null) {
                    stopEverything()
                    return START_NOT_STICKY
                }
                val remaining = (s.optLong("endAt", 0) - System.currentTimeMillis()).coerceAtLeast(0)
                s.put("paused", true)
                s.put("remaining", remaining)
                saveState(this, s)
                publish(s)
            }
            ACTION_RESUME -> {
                val s = readState(this)
                if (s == null) {
                    stopEverything()
                    return START_NOT_STICKY
                }
                val remaining = s.optLong("remaining", 0)
                s.put("paused", false)
                s.put("endAt", System.currentTimeMillis() + remaining)
                saveState(this, s)
                publish(s)
            }
            ACTION_STOP -> {
                AlarmTone.stop()
                readState(this)?.let { queueCompletion(this, it, completed = false) }
                saveState(this, null)
                stopEverything()
                return START_NOT_STICKY
            }
            ACTION_START -> {
                val title = intent.getStringExtra("title") ?: ""
                val durationMs = intent.getLongExtra("durationMs", 0)
                val endAt = intent.getLongExtra("endAt", System.currentTimeMillis() + durationMs)
                val activityId = intent.getIntExtra("activityId", 0)
                val breakMode = intent.getBooleanExtra("breakMode", false)
                val s = JSONObject()
                s.put("title", title)
                s.put("activityId", activityId)
                s.put("durationMs", durationMs)
                s.put("endAt", endAt)
                s.put("remaining", durationMs)
                s.put("paused", false)
                s.put("breakMode", breakMode)
                s.put("startedAt", System.currentTimeMillis())
                s.put("silent", intent.getBooleanExtra("silent", false))
                saveState(this, s)
                publish(s)
            }
            else -> {
                val s = readState(this)
                if (s == null) {
                    stopEverything()
                    return START_NOT_STICKY
                }
                publish(s)
            }
        }
        return START_STICKY
    }

    private fun stopEverything() {
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    private fun createChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val mgr = getSystemService(NotificationManager::class.java)
            if (mgr.getNotificationChannel(CHANNEL_ID) == null) {
                val ch = NotificationChannel(
                    CHANNEL_ID,
                    getString(R.string.focus_channel_name),
                    NotificationManager.IMPORTANCE_DEFAULT
                )
                ch.description = getString(R.string.focus_channel_desc)
                ch.setShowBadge(false)
                ch.setSound(null, null)
                mgr.createNotificationChannel(ch)
            }
            // The 1.6.0 channel is retired so nothing keeps posting to it.
            runCatching { mgr.deleteNotificationChannel(OLD_CHANNEL_ID) }
        }
    }

    private fun publish(state: JSONObject) {
        val title = state.optString("title", "")
        val paused = state.optBoolean("paused", false)
        val remaining = if (paused) state.optLong("remaining", 0)
        else (state.optLong("endAt", 0) - System.currentTimeMillis()).coerceAtLeast(0)

        if (remaining <= 0 && !paused) {
            // Finished: record it here, then clear. The app drains this queue
            // whenever it next runs, so a session that ends while the app is
            // closed is still counted.
            queueCompletion(this, state, completed = true)
            saveState(this, null)
            // The alarm channel was silent on at least one phone even at max
            // importance, so the sound no longer depends on it: the service
            // plays the tone itself, in the same process that owned the session.
            if (!state.optBoolean("breakMode", false) && !state.optBoolean("silent", false)) {
                AlarmTone.play(this)
            }
            stopEverything()
            return
        }

        val open = PendingIntent.getActivity(
            this, 0, Intent(this, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val toggle = if (paused) {
            NotificationCompat.Action(
                0, getString(R.string.focus_resume),
                PendingIntent.getService(this, 1, Intent(this, FocusTimerService::class.java).setAction(ACTION_RESUME),
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
            )
        } else {
            NotificationCompat.Action(
                0, getString(R.string.focus_pause),
                PendingIntent.getService(this, 2, Intent(this, FocusTimerService::class.java).setAction(ACTION_PAUSE),
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
            )
        }
        val stop = NotificationCompat.Action(
            0, getString(R.string.focus_stop),
            PendingIntent.getService(this, 3, Intent(this, FocusTimerService::class.java).setAction(ACTION_STOP),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        )

        val builder = NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_focus)
            .setContentTitle(title.ifEmpty { getString(R.string.focus_channel_name) })
            .setContentText(if (paused) getString(R.string.focus_paused_text) else getString(R.string.focus_running_text))
            .setContentIntent(open)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setSilent(true)
            .addAction(toggle)
            .addAction(stop)
            .setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE)
            // Readable at a glance and in the shade: task, state, time left.
            .setCategory(NotificationCompat.CATEGORY_STOPWATCH)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setStyle(
                NotificationCompat.BigTextStyle().bigText(
                    title.ifEmpty { getString(R.string.focus_channel_name) } + " · " +
                        (if (paused) getString(R.string.focus_paused_text) else getString(R.string.focus_running_text))
                )
            )

        if (paused) {
            builder.setWhen(0).setShowWhen(false)
            builder.setProgress(0, 0, false)
            val mins = remaining / 60000
            val secs = (remaining % 60000) / 1000
            builder.setSubText(String.format("%02d:%02d", mins, secs))
        } else {
            builder.setWhen(System.currentTimeMillis() + remaining)
            builder.setUsesChronometer(true)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) builder.setChronometerCountDown(true)
            // A bar the person can read at a glance: how far into the session.
            val total = state.optLong("durationMs", 0).coerceAtLeast(1)
            val done = (total - remaining).coerceIn(0, total)
            builder.setProgress((total / 1000L).toInt(), (done / 1000L).toInt(), false)
        }

        val notification: Notification = builder.build()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(NOTIFICATION_ID, notification, android.content.pm.ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }

        // Wake exactly at the end so the notification goes away on time.
        ticker?.let { handler.removeCallbacks(it) }
        if (!paused) {
            val wait = (state.optLong("endAt", 0) - System.currentTimeMillis()).coerceAtLeast(0)
            ticker = Runnable {
                val s = readState(this)
                if (s == null) stopEverything() else publish(s)
            }
            handler.postDelayed(ticker!!, wait + 500)
        }
    }

    override fun onDestroy() {
        ticker?.let { handler.removeCallbacks(it) }
        super.onDestroy()
    }
}

/** Puts a still-running session back after a reboot. */
class FocusBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        if (intent?.action != Intent.ACTION_BOOT_COMPLETED &&
            intent?.action != Intent.ACTION_MY_PACKAGE_REPLACED
        ) return
        val state = FocusTimerService.readState(context) ?: return
        if (!FocusTimerService.isLive(context)) {
            FocusTimerService.saveState(context, null)
            return
        }
        try {
            val i = Intent(context, FocusTimerService::class.java).setAction(FocusTimerService.ACTION_START)
            i.putExtra("title", state.optString("title", ""))
            i.putExtra("durationMs", state.optLong("durationMs", 0))
            i.putExtra("endAt", state.optLong("endAt", 0))
            i.putExtra("activityId", state.optInt("activityId", 0))
            i.putExtra("breakMode", state.optBoolean("breakMode", false))
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) context.startForegroundService(i)
            else context.startService(i)
        } catch (_: Exception) {
            // Android may refuse a foreground start from boot; the session state
            // stays, and the app picks it up the next time it opens.
        }
    }
}
