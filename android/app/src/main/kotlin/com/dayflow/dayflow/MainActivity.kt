package com.dayflow.dayflow

import android.content.Intent
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.dayflow.dayflow/widget"
    private val backupChannelName = "com.dayflow.dayflow/backup"
    private val focusChannelName = "com.dayflow.dayflow/focus"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        registerBackupChannel(flutterEngine)
        registerFocusChannel(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "update" -> {
                        WidgetUpdater.updateAll(this)
                        WidgetUpdater.scheduleMidnightRefresh(this)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun registerBackupChannel(flutterEngine: FlutterEngine) {
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, backupChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "save" -> {
                        val name = call.argument<String>("name") ?: "dayflow-backup.json"
                        val content = call.argument<String>("content") ?: ""
                        result.success(BackupStore.save(this, name, content))
                    }
                    "list" -> result.success(BackupStore.list(this).toString())
                    "delete" -> {
                        val uri = call.argument<String>("uri") ?: ""
                        result.success(BackupStore.delete(this, uri))
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun registerFocusChannel(flutterEngine: FlutterEngine) {
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, focusChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "start" -> {
                        val i = Intent(this, FocusTimerService::class.java)
                            .setAction(FocusTimerService.ACTION_START)
                            .putExtra("title", call.argument<String>("title") ?: "")
                            .putExtra("activityId", call.argument<Int>("activityId") ?: 0)
                            .putExtra("durationMs", (call.argument<Number>("durationMs") ?: 0).toLong())
                            .putExtra("endAt", System.currentTimeMillis() + (call.argument<Number>("durationMs") ?: 0).toLong())
                            .putExtra("breakMode", call.argument<Boolean>("breakMode") ?: false)
                            .putExtra("silent", call.argument<Boolean>("silent") ?: false)
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) startForegroundService(i) else startService(i)
                        result.success(true)
                    }
                    "pause", "resume", "stop" -> {
                        val action = when (call.method) {
                            "pause" -> FocusTimerService.ACTION_PAUSE
                            "resume" -> FocusTimerService.ACTION_RESUME
                            else -> FocusTimerService.ACTION_STOP
                        }
                        val i = Intent(this, FocusTimerService::class.java).setAction(action)
                        call.argument<Number>("remainingMs")?.let { ms ->
                            if (call.method == "pause") {
                                // The service derives the remainder from endAt; nothing else needed.
                            }
                        }
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && call.method == "resume") {
                            startForegroundService(i)
                        } else {
                            startService(i)
                        }
                        result.success(true)
                    }
                    "state" -> result.success(FocusTimerService.readState(this)?.toString())
                    "channelInfo" -> result.success(focusChannelInfo())
                    "playAlarmSound" -> result.success(playAlarmSound())
                    "stopAlarmSound" -> {
                        AlarmTone.stop()
                        result.success(true)
                    }
                    "pending" -> result.success(FocusTimerService.drainCompletions(this))
                    else -> result.notImplemented()
                }
            }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        WidgetUpdater.scheduleMidnightRefresh(this)
    }

    /// What the system actually holds for the end-of-session channel, so a
    /// person (and I) can see whether the problem is the channel or the phone.
    private fun focusChannelInfo(): String {
        val nm = getSystemService(android.app.NotificationManager::class.java)
        val id = "dayflow_focus_end_v2"
        val obj = org.json.JSONObject()
        obj.put("channelId", id)
        obj.put("notificationsEnabled", nm.areNotificationsEnabled())
        obj.put("interruptionFilter", nm.currentInterruptionFilter)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val ch = nm.getNotificationChannel(id)
            obj.put("exists", ch != null)
            if (ch != null) {
                obj.put("importance", ch.importance)
                obj.put("sound", ch.sound?.toString() ?: "null")
                obj.put("vibration", ch.shouldVibrate())
                obj.put("soundBlockedByDnd", ch.sound == null)
                obj.put("audioUsage", ch.audioAttributes?.usage ?: -1)
            }
        } else {
            obj.put("exists", true)
        }
        return obj.toString()
    }

    /// Plays the phone's alarm sound directly, outside the notification system.
    /// If this is heard and the notification is not, the channel is the problem;
    /// if neither is heard, the phone's sound settings are.
    private fun playAlarmSound(): Boolean = AlarmTone.play(this)
}
