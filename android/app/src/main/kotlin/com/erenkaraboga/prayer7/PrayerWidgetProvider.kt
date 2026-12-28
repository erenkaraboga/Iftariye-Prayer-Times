package com.erenkaraboga.prayer7

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.Build
import android.os.SystemClock
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONArray

/**
 * Sıradaki vakte geri sayar. Vakit listesi uygulamadan gelir; vakit girince
 * widget uygulama açılmadan kendini bir sonrakine geçirir.
 */
class PrayerWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val now = System.currentTimeMillis()
        val events = JSONArray(widgetData.getString("events", null) ?: "[]")
        val next = (0 until events.length())
            .map { events.getJSONObject(it) }
            .firstOrNull { it.getLong("t") > now }

        val views = RemoteViews(context.packageName, R.layout.prayer_widget)
        views.setTextViewText(R.id.widget_place, widgetData.getString("place", "İftariye"))
        if (next == null) {
            views.setTextViewText(R.id.widget_label, "Uygulamayı açın")
            views.setTextViewText(R.id.widget_time, "")
            views.setViewVisibility(R.id.widget_countdown, View.GONE)
        } else {
            val at = next.getLong("t")
            views.setTextViewText(R.id.widget_label, next.getString("l"))
            views.setTextViewText(R.id.widget_time, next.getString("h"))
            views.setViewVisibility(R.id.widget_countdown, View.VISIBLE)
            views.setChronometer(
                R.id.widget_countdown, SystemClock.elapsedRealtime() + (at - now), null, true)
            views.setChronometerCountDown(R.id.widget_countdown, true)
            scheduleRefresh(context, at + 500)
        }
        val open = Intent(context, MainActivity::class.java)
        views.setOnClickPendingIntent(
            R.id.widget_root,
            PendingIntent.getActivity(context, 0, open, PendingIntent.FLAG_IMMUTABLE))
        appWidgetManager.updateAppWidget(appWidgetIds, views)
    }

    private fun scheduleRefresh(context: Context, at: Long) {
        val ids = AppWidgetManager.getInstance(context)
            .getAppWidgetIds(ComponentName(context, PrayerWidgetProvider::class.java))
        val intent = Intent(context, PrayerWidgetProvider::class.java)
            .setAction(AppWidgetManager.ACTION_APPWIDGET_UPDATE)
            .putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
        val pending = PendingIntent.getBroadcast(
            context, 1, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val alarms = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || alarms.canScheduleExactAlarms()) {
            alarms.setExact(AlarmManager.RTC, at, pending)
        } else {
            alarms.set(AlarmManager.RTC, at, pending)
        }
    }
}
