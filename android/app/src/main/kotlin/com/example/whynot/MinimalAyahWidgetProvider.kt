package com.example.whynot

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

class MinimalAyahWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        updateWidgets(context, appWidgetManager, appWidgetIds, advance = true)
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_NEXT_AYAH) {
            val manager = AppWidgetManager.getInstance(context)
            updateAll(context, manager, advance = true)
        }
    }

    companion object {
        const val ACTION_NEXT_AYAH = "com.example.whynot.ACTION_NEXT_AYAH"

        fun updateAll(context: Context, manager: AppWidgetManager, advance: Boolean) {
            val ids = manager.getAppWidgetIds(
                ComponentName(context, MinimalAyahWidgetProvider::class.java)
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
            val items = WidgetStore.getQuranItems(context)
            val index = WidgetStore.currentQuranIndex(context, items.size, advance)
            val item = items[index]
            val compactSource = item.source.replace("القرآن الكريم · ", "")

            val openAppIntent = WidgetStore.createLaunchPendingIntent(context, null, 201)
            val nextIntent = Intent(context, MinimalAyahWidgetProvider::class.java).apply {
                action = ACTION_NEXT_AYAH
            }
            val nextPending = PendingIntent.getBroadcast(
                context,
                202,
                nextIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            for (appWidgetId in appWidgetIds) {
                val views = RemoteViews(context.packageName, R.layout.widget_minimal_ayah)
                views.setTextViewText(R.id.widget_minimal_ayah, item.ayah)
                views.setTextViewText(R.id.widget_minimal_source, compactSource)
                views.setOnClickPendingIntent(R.id.widget_minimal_root, openAppIntent)
                views.setOnClickPendingIntent(R.id.widget_minimal_refresh, nextPending)
                manager.updateAppWidget(appWidgetId, views)
            }
        }
    }
}
