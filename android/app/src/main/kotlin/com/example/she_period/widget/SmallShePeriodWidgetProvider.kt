package com.example.she_period.widget

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import com.example.she_period.R
import es.antonborri.home_widget.HomeWidgetProvider

/** Widget 1x4: hari siklus, maskot kecil, dan penyemangat singkat. */
class SmallShePeriodWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.she_period_widget_small)
            ShePeriodWidgetRenderer.bindSmall(context, views, widgetData)
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
