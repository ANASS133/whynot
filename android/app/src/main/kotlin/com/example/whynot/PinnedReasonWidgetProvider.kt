package com.example.whynot

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.widget.RemoteViews

class PinnedReasonWidgetProvider : AppWidgetProvider() {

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
                ComponentName(context, PinnedReasonWidgetProvider::class.java)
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
            val title = WidgetStore.getPinnedTitle(context)
            val body = WidgetStore.getPinnedBody(context)
            val hasPinned = title.isNotBlank() && body.isNotBlank()
            val launchMine = WidgetStore.createLaunchPendingIntent(context, "mine", 501)

            for (appWidgetId in appWidgetIds) {
                val views = RemoteViews(context.packageName, R.layout.widget_pinned_reason)
                views.setTextViewText(
                    R.id.widget_pinned_title,
                    if (hasPinned) title else "لم يتم تثبيت سبب خاص بعد"
                )
                views.setTextViewText(
                    R.id.widget_pinned_body,
                    if (hasPinned) body else "افتح التطبيق ← تبويب «أسبابي» ← اضغط أيقونة الدبوس لتثبيت أقوى سبب لك هنا."
                )
                views.setOnClickPendingIntent(R.id.widget_pinned_root, launchMine)
                manager.updateAppWidget(appWidgetId, views)
            }
        }
    }
}
