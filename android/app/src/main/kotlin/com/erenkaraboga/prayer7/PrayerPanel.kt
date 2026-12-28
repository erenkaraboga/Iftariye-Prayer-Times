package com.erenkaraboga.prayer7

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.os.Build
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetPlugin

/** Bildirim panelinde sessizce duran vakitler: geri sayım ve açılınca altı vakit. */
object PrayerPanel {
    private const val ID = 1
    private const val CHANNEL = "panel"

    fun update(context: Context) {
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val wanted = HomeWidgetPlugin.getData(context).getBoolean("panel", false)
        val next = if (wanted) Schedule.next(context) else null
        if (next == null) return manager.cancel(ID)
        if (!manager.areNotificationsEnabled()) return

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(CHANNEL, "Paneldeki vakitler", NotificationManager.IMPORTANCE_LOW)
                    .apply { setShowBadge(false) })
            Notification.Builder(context, CHANNEL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context).setPriority(Notification.PRIORITY_LOW)
        }

        fun views(layout: Int) = RemoteViews(context.packageName, layout).apply {
            setTextViewText(R.id.panel_label, "${next.toward} kalan")
            Schedule.countdown(this, R.id.panel_countdown, next.at)
        }
        val big = views(R.layout.panel_big)
        Schedule.fillCells(context, big, next, null)

        manager.notify(ID, builder
            .setSmallIcon(R.drawable.ic_stat_moon)
            .setColor(context.getColor(R.color.panel_accent))
            .setContentTitle("${next.name} ${next.time}")
            .setSubText(Schedule.place(context))
            .setStyle(Notification.DecoratedCustomViewStyle())
            .setCustomContentView(views(R.layout.panel_small))
            .setCustomBigContentView(big)
            .setContentIntent(Schedule.openApp(context))
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setShowWhen(false)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .build())
    }
}
