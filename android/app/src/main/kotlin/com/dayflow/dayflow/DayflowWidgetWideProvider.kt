package com.dayflow.dayflow

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.os.Bundle

/**
 * The 4x2 widget. It exists as its own provider because some launchers (MagicOS among them) do not
 * offer resize handles for a 2x2 widget, which left the wide layout unreachable. This one is
 * declared at four cells and always draws [R.layout.dayflow_widget_wide].
 */
class DayflowWidgetWideProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        appWidgetIds.forEach { WidgetUpdater.update(context, appWidgetManager, it, true) }
        WidgetUpdater.scheduleMidnightRefresh(context)
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle
    ) {
        WidgetUpdater.update(context, appWidgetManager, appWidgetId, true)
    }

    override fun onEnabled(context: Context) {
        WidgetUpdater.updateAll(context)
        WidgetUpdater.scheduleMidnightRefresh(context)
    }
}
