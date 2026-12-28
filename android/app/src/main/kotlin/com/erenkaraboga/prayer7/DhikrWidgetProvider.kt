package com.erenkaraboga.prayer7

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RadialGradient
import android.graphics.Shader
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.min
import kotlin.math.sin

/**
 * Ana ekrandan zikir çekilen tesbih. Sayı uygulamayla ortaktır: aynı kayda yazar,
 * uygulama öne gelince oradan okur.
 */
class DhikrWidgetProvider : AppWidgetProvider() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == COUNT) {
            val prefs = prefs(context)
            prefs.edit().putLong(KEY, prefs.getLong(KEY, 0) + 1).apply()
            updateAll(context)
        } else {
            super.onReceive(context, intent)
        }
    }

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) = updateAll(context)

    companion object {
        private const val COUNT = "com.erenkaraboga.prayer7.COUNT"

        // shared_preferences eklentisinin dosyası ve anahtar öneki
        private const val KEY = "flutter.v3.dhikr"
        private const val TARGET = "flutter.v3.dhikrTarget"
        private fun prefs(context: Context) =
            context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)

        fun updateAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, DhikrWidgetProvider::class.java))
            if (ids.isEmpty()) return
            val total = prefs(context).getLong(KEY, 0).toInt()
            val target = prefs(context).getLong(TARGET, 33).toInt().coerceAtLeast(1)
            val round = if (total == 0) 0 else (total - 1) % target + 1

            val views = RemoteViews(context.packageName, R.layout.dhikr_widget)
            views.setTextViewText(R.id.dhikr_count, "$round")
            views.setTextViewText(R.id.dhikr_note, if (total > target) "Toplam $total" else "$target tane")
            views.setImageViewBitmap(R.id.dhikr_beads, beads(round, target))
            views.setContentDescription(R.id.widget_root, "Zikir say. $total")
            val count = Intent(context, DhikrWidgetProvider::class.java)
                .setAction(COUNT).addFlags(Intent.FLAG_RECEIVER_FOREGROUND)
            views.setOnClickPendingIntent(
                R.id.widget_root,
                PendingIntent.getBroadcast(context, 2, count, PendingIntent.FLAG_IMMUTABLE))
            views.setOnClickPendingIntent(
                R.id.dhikr_open,
                HomeWidgetLaunchIntent.getActivity(
                    context, MainActivity::class.java, Uri.parse("iftariye://zikir")))
            manager.updateAppWidget(ids, views)
        }

        /** Hedef kadar kehribar tane; sayılanla sayılmayan arasında boşluk kalır. */
        private fun beads(count: Int, target: Int): Bitmap {
            val size = 340
            val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bitmap)
            val c = size / 2f
            val slack = 2.4
            val ends = 1.2
            val step = 2 * PI / (target + slack + ends)
            val r = min(size * 0.044, (c - 8) / (1 + step / 2) * step / 2).toFloat()
            val radius = c - r - 3
            val paint = Paint(Paint.ANTI_ALIAS_FLAG)
            paint.style = Paint.Style.STROKE
            paint.strokeWidth = 2.5f
            paint.color = 0xFFD9C7A0.toInt()
            canvas.drawCircle(c, c, radius, paint)
            paint.style = Paint.Style.FILL
            paint.shader = RadialGradient(
                -0.3f, -0.4f, 1.35f,
                intArrayOf(0xFFFFF0C8.toInt(), 0xFFF5AE3E.toInt(), 0xFFC06A12.toInt(), 0xFF6B2C06.toInt()),
                floatArrayOf(0f, 0.35f, 0.75f, 1f), Shader.TileMode.CLAMP)
            for (i in 0 until target) {
                val at = i + 0.5 + ends / 2 + if (i >= count) slack else 0.0
                val a = PI / 2 + at * step
                canvas.save()
                canvas.translate((c + cos(a) * radius).toFloat(), (c + sin(a) * radius).toFloat())
                canvas.scale(r, r)
                canvas.drawCircle(0f, 0f, 1f, paint)
                canvas.restore()
            }
            return bitmap
        }
    }
}
