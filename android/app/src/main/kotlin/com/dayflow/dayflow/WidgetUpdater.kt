package com.dayflow.dayflow

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews
import org.json.JSONObject
import java.util.Calendar

/** Renders the DAYFLOW home-screen widget from the snapshot the app writes. */
object WidgetUpdater {
    private const val PREFS = "FlutterSharedPreferences"
    private const val KEY = "flutter.dayflow_widget_json"

    fun snapshot(context: Context): JSONObject? {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val raw = prefs.getString(KEY, null) ?: return null
        return try {
            JSONObject(raw)
        } catch (e: Exception) {
            null
        }
    }

    fun updateAll(context: Context) {
        val manager = AppWidgetManager.getInstance(context)
        manager.getAppWidgetIds(ComponentName(context, DayflowWidgetProvider::class.java))
            .forEach { update(context, manager, it, forceWide = false) }
        manager.getAppWidgetIds(ComponentName(context, DayflowWidgetWideProvider::class.java))
            .forEach { update(context, manager, it, forceWide = true) }
    }

    /** [forceWide] is set by the 4x2 provider, which always draws the wide layout. */
    fun update(
        context: Context,
        manager: AppWidgetManager,
        widgetId: Int,
        forceWide: Boolean = false
    ) {
        val data = snapshot(context)
        val options: Bundle? = manager.getAppWidgetOptions(widgetId)
        val minWidth = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH) ?: 110
        val wide = forceWide || minWidth >= 220

        val layout = if (wide) R.layout.dayflow_widget_wide else R.layout.dayflow_widget_small
        val views = RemoteViews(context.packageName, layout)

        val rtl = data?.optBoolean("rtl", false) ?: false
        val direction = if (rtl) View.LAYOUT_DIRECTION_RTL else View.LAYOUT_DIRECTION_LTR
        views.setInt(R.id.widget_root, "setLayoutDirection", direction)

        val percent = data?.optInt("percent", 0) ?: 0
        val date = data?.optString("date", "") ?: ""
        val nextTitle = data?.optString("nextTitle", "") ?: ""
        val nextTime = data?.optString("nextTime", "") ?: ""
        val hasNext = data?.optBoolean("hasNext", false) ?: false
        val done = data?.optInt("done", 0) ?: 0
        val total = data?.optInt("total", 0) ?: 0

        views.setTextViewText(R.id.widget_date, date.ifEmpty { context.getString(R.string.widget_no_data) })
        views.setTextViewText(R.id.widget_percent, "$percent%")
        // In Arabic the widget lays out RTL, which would flip "3 / 8" into "8 / 3".
        // View.setTextDirection is not a @RemotableViewMethod, so sending it through
        // RemoteViews throws when the launcher applies the actions and the widget
        // fails to load. Force the run left-to-right with embedding characters instead.
        views.setTextViewText(R.id.widget_counts, "\u202A$done / $total\u202C")
        views.setProgressBar(R.id.widget_bar, 100, percent, false)

        val nextLabel = context.getString(R.string.widget_next)
        if (hasNext) {
            views.setTextViewText(R.id.widget_next_label, nextLabel)
            views.setTextViewText(R.id.widget_next_title, nextTitle)
            views.setTextViewText(R.id.widget_next_time, nextTime)
        } else {
            views.setTextViewText(R.id.widget_next_label, nextLabel)
            views.setTextViewText(R.id.widget_next_title, context.getString(R.string.widget_all_done))
            views.setTextViewText(R.id.widget_next_time, "")
        }

        // Tapping anywhere opens the app on today's dashboard.
        val intent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pending = PendingIntent.getActivity(
            context,
            0,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        views.setOnClickPendingIntent(R.id.widget_root, pending)

        manager.updateAppWidget(widgetId, views)
    }

    /** Refreshes the widget just after midnight so the date and plan roll over. */
    fun scheduleMidnightRefresh(context: Context) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        val intent = Intent(context, WidgetMidnightReceiver::class.java)
        val pending = PendingIntent.getBroadcast(
            context,
            7,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val next = Calendar.getInstance().apply {
            add(Calendar.DAY_OF_YEAR, 1)
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 5)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        try {
            // Inexact on purpose: this never needs an exact-alarm permission.
            alarmManager.setWindow(
                AlarmManager.RTC,
                next.timeInMillis,
                10 * 60 * 1000L,
                pending
            )
        } catch (_: Exception) {
            // A refused alarm is not worth failing the app for.
        }
    }
}
