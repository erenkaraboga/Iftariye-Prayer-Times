package com.erenkaraboga.prayer7

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.SystemClock
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetPlugin
import org.json.JSONArray

/** Bir gün: altı vaktin anı, saati, adı ve yönelme hâli ("Akşama"). */
class Day(val at: List<Long>, val time: List<String>, val name: List<String>, val toward: List<String>)

/** Sıradaki vakit ve ait olduğu gün */
class Next(val day: Day, val index: Int) {
    val at get() = day.at[index]
    val time get() = day.time[index]
    val name get() = day.name[index]
    val toward get() = day.toward[index]
}

/** Uygulamanın bıraktığı vakit listesi; uygulama kapalıyken de okunur. */
object Schedule {
    fun place(context: Context): String =
        HomeWidgetPlugin.getData(context).getString("place", null) ?: "İftariye"

    fun next(context: Context, now: Long = System.currentTimeMillis()): Next? {
        val days = JSONArray(HomeWidgetPlugin.getData(context).getString("schedule", null) ?: "[]")
        for (d in 0 until days.length()) {
            val j = days.getJSONObject(d)
            fun <T> list(key: String, read: JSONArray.(Int) -> T) =
                j.getJSONArray(key).let { a -> List(a.length()) { a.read(it) } }
            val at = list("t") { getLong(it) }
            val index = at.indexOfFirst { it > now }
            if (index < 0) continue
            return Next(
                Day(at, list("h") { getString(it) }, list("n") { getString(it) }, list("to") { getString(it) }),
                index,
            )
        }
        return null
    }

    /** Widget'ları ve paneldeki bildirimi yeniler, bir sonraki vakit için alarm kurar. */
    fun refresh(context: Context) {
        PrayerWidgetProvider.updateAll(context)
        PrayerPanel.update(context)
        next(context)?.let { alarm(context, it.at + 500) }
    }

    private fun alarm(context: Context, at: Long) {
        val pending = PendingIntent.getBroadcast(
            context, 1, Intent(context, RefreshReceiver::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val alarms = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        try {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || alarms.canScheduleExactAlarms()) {
                return alarms.setExact(AlarmManager.RTC, at, pending)
            }
        } catch (_: SecurityException) {
            // İzin tam bu sırada geri alınmış olabilir.
        }
        // Tam alarm izni yoksa sistemin izin verdiği en dar pencere 10 dakikadır.
        alarms.setWindow(AlarmManager.RTC, at, 10 * 60_000L, pending)
    }

    /** Altı vakti hücrelere yazar; sıradakini ampul sarısı kutuyla gösterir. */
    fun fillCells(context: Context, views: RemoteViews, next: Next, plain: Int?) {
        for (i in 0 until 6) {
            val on = i == next.index
            views.setTextViewText(names[i], next.day.name[i])
            views.setTextViewText(times[i], next.day.time[i])
            views.setInt(cells[i], "setBackgroundResource", if (on) R.drawable.widget_pill else 0)
            val color = if (on) context.getColor(R.color.brand_navy) else plain ?: continue
            views.setTextColor(names[i], color)
            views.setTextColor(times[i], color)
        }
    }

    fun countdown(views: RemoteViews, id: Int, at: Long) {
        views.setViewVisibility(id, View.VISIBLE)
        views.setChronometer(id, SystemClock.elapsedRealtime() + at - System.currentTimeMillis(), null, true)
        views.setChronometerCountDown(id, true)
    }

    fun openApp(context: Context): PendingIntent = PendingIntent.getActivity(
        context, 0, Intent(context, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE)

    private val cells = intArrayOf(R.id.cell_0, R.id.cell_1, R.id.cell_2, R.id.cell_3, R.id.cell_4, R.id.cell_5)
    private val names = intArrayOf(R.id.name_0, R.id.name_1, R.id.name_2, R.id.name_3, R.id.name_4, R.id.name_5)
    private val times = intArrayOf(R.id.time_0, R.id.time_1, R.id.time_2, R.id.time_3, R.id.time_4, R.id.time_5)
}

/** Vakit girince, telefon açılınca, saat değişince ve uygulama güncellenince çalışır. */
class RefreshReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) = Schedule.refresh(context)
}
