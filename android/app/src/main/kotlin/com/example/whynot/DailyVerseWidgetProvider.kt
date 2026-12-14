package com.example.whynot

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

class DailyVerseWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        updateWidgets(context, appWidgetManager, appWidgetIds, advance = true)
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_NEXT_VERSE) {
            val manager = AppWidgetManager.getInstance(context)
            updateAll(context, manager, advance = true)
        }
    }

    companion object {
        const val ACTION_NEXT_VERSE = "com.example.whynot.ACTION_NEXT_VERSE"

        fun updateAll(context: Context, manager: AppWidgetManager, advance: Boolean) {
            val ids = manager.getAppWidgetIds(
                ComponentName(context, DailyVerseWidgetProvider::class.java)
            )
            if (ids.isNotEmpty()) {
                updateWidgets(context, manager, ids, advance)
            }
        }

        private fun updateWidgets(
            context: Context,
            manager: AppWidgetManager,
            appWidgetIds: IntArray,
            advance: Boolean
        ) {
            val items = WidgetStore.getRotatingItems(context)
            val index = WidgetStore.currentRotatingIndex(context, items.size, advance)
            val item = items[index]

            val openAppIntent = WidgetStore.createLaunchPendingIntent(context, null, 101)
            val nextIntent = Intent(context, DailyVerseWidgetProvider::class.java).apply {
                action = ACTION_NEXT_VERSE
            }
            val nextPending = PendingIntent.getBroadcast(
                context,
                102,
                nextIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            for (appWidgetId in appWidgetIds) {
                val views = RemoteViews(context.packageName, R.layout.widget_daily_verse)
                views.setTextViewText(
                    R.id.widget_daily_title,
                    item.title.ifBlank { "لمَ لا؟" }
                )
                views.setTextViewText(R.id.widget_daily_text, item.text)
                views.setTextViewText(R.id.widget_daily_source, item.source)
                views.setOnClickPendingIntent(R.id.widget_daily_root, openAppIntent)
                views.setOnClickPendingIntent(R.id.widget_daily_refresh, nextPending)
                manager.updateAppWidget(appWidgetId, views)
            }
        }
    }
}
