package com.erenkaraboga.prayer7

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews

/** Sıradaki vakte geri sayar; yer varsa altı vakti de gösterir. */
class PrayerWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) =
        Schedule.refresh(context)

    override fun onAppWidgetOptionsChanged(
        context: Context, manager: AppWidgetManager, id: Int, options: Bundle,
    ) = manager.updateAppWidget(id, build(context, options))

    companion object {
        fun updateAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            for (id in manager.getAppWidgetIds(ComponentName(context, PrayerWidgetProvider::class.java))) {
                manager.updateAppWidget(id, build(context, manager.getAppWidgetOptions(id)))
            }
        }

        private fun build(context: Context, options: Bundle): RemoteViews {
            val next = Schedule.next(context)
            val width = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 300)
            val height = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 140)
            val wide = next != null && width >= 250 && height >= 120
            val views = RemoteViews(
                context.packageName, if (wide) R.layout.prayer_widget else R.layout.prayer_widget_small)
            views.setOnClickPendingIntent(R.id.widget_root, Schedule.openApp(context))
            views.setTextViewText(R.id.widget_place, Schedule.place(context))
            if (next == null) {
                views.setTextViewText(R.id.widget_label, "Vakitler için uygulamayı açın")
                views.setViewVisibility(R.id.widget_countdown, View.GONE)
                return views
            }
            Schedule.countdown(views, R.id.widget_countdown, next.at)
            if (wide) {
                views.setTextViewText(R.id.widget_label, "${next.toward} kalan")
                Schedule.fillCells(context, views, next, context.getColor(R.color.widget_text))
            } else {
                views.setTextViewText(R.id.widget_label, "${next.name} ${next.time}")
            }
            return views
        }
    }
}
