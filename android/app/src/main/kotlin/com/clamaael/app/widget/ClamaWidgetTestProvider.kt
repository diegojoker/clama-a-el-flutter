package com.clamaael.app.widget

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.widget.RemoteViews
import com.clamaael.app.R

/**
 * Ultra-minimal diagnostic widget: hardcoded content, no SharedPreferences
 * read, no [ClamaWidgetRenderer] involvement at all — isolates whether
 * "Can't load widget" comes from the app's regular layouts (Small/Medium/
 * Large, all now RemoteViews-safe after removing the bare `<View>` overlay)
 * or from something else entirely (signing, receiver registration, a
 * launcher-specific quirk). Add this one to the home screen: if it also
 * fails, the layouts were never the problem.
 */
class ClamaWidgetTestProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.widget_test_minimal)
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
