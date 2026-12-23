package com.dayflow.dayflow

import android.content.Context
import android.media.AudioAttributes
import android.media.Ringtone
import android.media.RingtoneManager

/**
 * The alarm tone, played straight through the phone's audio instead of through a
 * notification channel. The channel path proved unreliable on at least one ROM,
 * while this path is what the Settings test button proves works, so the end of a
 * session uses it directly.
 */
object AlarmTone {
    private var playing: Ringtone? = null
    private val handler = android.os.Handler(android.os.Looper.getMainLooper())
    private val stopper = Runnable { stop() }

    /// How long the tone may ring before it silences itself. A sound that cannot
    /// be stopped is worse than no sound at all.
    private const val MAX_MS = 20_000L

    fun play(context: Context): Boolean {
        return try {
            stop()
            val uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            val ringtone = RingtoneManager.getRingtone(context.applicationContext, uri)
            ringtone.audioAttributes = AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_ALARM)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()
            ringtone.play()
            playing = ringtone
            handler.removeCallbacks(stopper)
            handler.postDelayed(stopper, MAX_MS)
            true
        } catch (e: Exception) {
            false
        }
    }

    fun stop() {
        handler.removeCallbacks(stopper)
        try {
            playing?.stop()
        } catch (_: Exception) {
        }
        playing = null
    }
}
