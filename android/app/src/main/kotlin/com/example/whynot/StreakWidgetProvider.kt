package com.example.whynot

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.widget.RemoteViews

class StreakWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        updateWidgets(context, appWidgetManager, appWidgetIds)
    }

    companion object {
        fun updateAll(context: Context, manager: AppWidgetManager) {
            val ids = manager.getAppWidgetIds(
                ComponentName(context, StreakWidgetProvider::class.java)
            )
            if (ids.isNotEmpty()) {
                updateWidgets(context, manager, ids)
            }
        }

        private fun updateWidgets(
            context: Context,
            manager: AppWidgetManager,
            appWidgetIds: IntArray
        ) {
            val days = WidgetStore.getDaysClean(context)
            val pledged = WidgetStore.isPledgedToday(context)
            val launchPledge = WidgetStore.createLaunchPendingIntent(context, "pledge", 401)

            for (appWidgetId in appWidgetIds) {
                val views = RemoteViews(context.packageName, R.layout.widget_streak)
                views.setTextViewText(R.id.widget_streak_days, days.toString())
                if (pledged) {
                    views.setTextViewText(R.id.widget_streak_pledge, "تم عهد اليوم ✓")
                    views.setInt(
                        R.id.widget_streak_pledge,
                        "setBackgroundResource",
                        R.drawable.widget_pill_emerald
                    )
                    views.setTextColor(R.id.widget_streak_pledge, 0xFFFFFFFF.toInt())
                } else {
                    views.setTextViewText(R.id.widget_streak_pledge, "جدّد عهد اليوم")
                    views.setInt(
                        R.id.widget_streak_pledge,
                        "setBackgroundResource",
                        R.drawable.widget_pill_gold
                    )
                    views.setTextColor(R.id.widget_streak_pledge, 0xFF17251E.toInt())
                }
                views.setOnClickPendingIntent(R.id.widget_streak_root, launchPledge)
                manager.updateAppWidget(appWidgetId, views)
            }
        }
    }
}
