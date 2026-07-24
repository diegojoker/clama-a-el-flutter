package com.clamaael.app.widget

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.util.Log
import es.antonborri.home_widget.HomeWidgetProvider

/** 2x2 widget: verse + reference + logo. See [ClamaWidgetRenderer]. */
class ClamaWidgetMediumProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        Log.d("ClamaWidget", "===== ClamaWidgetMediumProvider.onUpdate CALLED — ids=${appWidgetIds.toList()} =====")
        appWidgetIds.forEach { widgetId ->
            try {
                val views = ClamaWidgetRenderer.buildViews(context, widgetData, WidgetSize.MEDIUM)
                appWidgetManager.updateAppWidget(widgetId, views)
                Log.d("ClamaWidget", "ClamaWidgetMediumProvider: updateAppWidget OK for widgetId=$widgetId")
            } catch (e: Exception) {
                Log.e("ClamaWidget", "ClamaWidgetMediumProvider: updateAppWidget FAILED for widgetId=$widgetId", e)
            }
        }
    }
}
