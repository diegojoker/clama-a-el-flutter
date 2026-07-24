package com.clamaael.app.widget

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.util.Log
import es.antonborri.home_widget.HomeWidgetProvider

/** 2x1 widget: verse + reference only. See [ClamaWidgetRenderer]. */
class ClamaWidgetSmallProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        Log.d("ClamaWidget", "===== ClamaWidgetSmallProvider.onUpdate CALLED — ids=${appWidgetIds.toList()} =====")
        appWidgetIds.forEach { widgetId ->
            try {
                val views = ClamaWidgetRenderer.buildViews(context, widgetData, WidgetSize.SMALL)
                appWidgetManager.updateAppWidget(widgetId, views)
                Log.d("ClamaWidget", "ClamaWidgetSmallProvider: updateAppWidget OK for widgetId=$widgetId")
            } catch (e: Exception) {
                Log.e("ClamaWidget", "ClamaWidgetSmallProvider: updateAppWidget FAILED for widgetId=$widgetId", e)
            }
        }
    }
}
