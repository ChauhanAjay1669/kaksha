package com.kaksha.kaksha

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

abstract class BaseKakshaWidgetProvider(
    private val title: String,
    private val prefKey: String,
    private val fallbackText: String
) : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        val prefs = context.getSharedPreferences("kaksha_widget_prefs", Context.MODE_PRIVATE)
        val content = prefs.getString(prefKey, fallbackText) ?: fallbackText

        val launchIntent = Intent(context, MainActivity::class.java)
        val pendingIntent = PendingIntent.getActivity(
            context,
            0,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.kaksha_widget_card).apply {
                setTextViewText(R.id.widget_title, title)
                setTextViewText(R.id.widget_body, content)
                setOnClickPendingIntent(R.id.widget_root, pendingIntent)
            }
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}

class TodayClassesWidgetProvider : BaseKakshaWidgetProvider(
    title = "Today's Classes",
    prefKey = "todayClasses",
    fallbackText = "Open Kaksha to view today's schedule"
)

class NextTaskWidgetProvider : BaseKakshaWidgetProvider(
    title = "Next Task",
    prefKey = "nextTask",
    fallbackText = "No pending tasks"
)

class FocusTimerWidgetProvider : BaseKakshaWidgetProvider(
    title = "Focus Mode",
    prefKey = "focusSummary",
    fallbackText = "Tap to start a Pomodoro session"
)

class DailyProgressWidgetProvider : BaseKakshaWidgetProvider(
    title = "Daily Study Progress",
    prefKey = "progressSummary",
    fallbackText = "Track classes, tasks & focus"
)
