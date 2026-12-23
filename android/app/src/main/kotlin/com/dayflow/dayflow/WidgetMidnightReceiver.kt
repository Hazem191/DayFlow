package com.dayflow.dayflow

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** Fires just after midnight: refresh the widget and arm tomorrow's refresh. */
class WidgetMidnightReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        WidgetUpdater.updateAll(context)
        WidgetUpdater.scheduleMidnightRefresh(context)
    }
}
