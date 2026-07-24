package com.clamaael.app.widget

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.util.Log
import es.antonborri.home_widget.HomeWidgetProvider

/** 4x2 widget: full verse + reference + logo + mood. See [ClamaWidgetRenderer]. */
class ClamaWidgetLargeProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        Log.d("ClamaWidget", "===== ClamaWidgetLargeProvider.onUpdate CALLED — ids=${appWidgetIds.toList()} =====")
        appWidgetIds.forEach { widgetId ->
            try {
                val views = ClamaWidgetRenderer.buildViews(context, widgetData, WidgetSize.LARGE)
                appWidgetManager.updateAppWidget(widgetId, views)
                Log.d("ClamaWidget", "ClamaWidgetLargeProvider: updateAppWidget OK for widgetId=$widgetId")
            } catch (e: Exception) {
                Log.e("ClamaWidget", "ClamaWidgetLargeProvider: updateAppWidget FAILED for widgetId=$widgetId", e)
            }
        }
    }
}
