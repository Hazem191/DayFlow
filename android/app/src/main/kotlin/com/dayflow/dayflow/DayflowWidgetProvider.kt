package com.dayflow.dayflow

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.os.Bundle

class DayflowWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        appWidgetIds.forEach { WidgetUpdater.update(context, appWidgetManager, it, false) }
        WidgetUpdater.scheduleMidnightRefresh(context)
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle
    ) {
        // Resized: pick the layout that fits the new width.
        WidgetUpdater.update(context, appWidgetManager, appWidgetId, false)
    }

    override fun onEnabled(context: Context) {
        WidgetUpdater.updateAll(context)
        WidgetUpdater.scheduleMidnightRefresh(context)
    }
}
