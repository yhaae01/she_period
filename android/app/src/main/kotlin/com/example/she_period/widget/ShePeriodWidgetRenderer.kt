package com.example.she_period.widget

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.widget.RemoteViews
import com.example.she_period.MainActivity
import com.example.she_period.R
import org.json.JSONArray
import org.json.JSONException
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Mengisi layout widget dari data yang dikirim Flutter lewat `home_widget`.
 *
 * Kunci ("widget_*") sama dengan `HomeWidgetSnapshot` di Dart dan
 * `WidgetKeys` di iOS. Selain nilai terakhir, Flutter mengirim tabel
 * `widget_days` (hari ini + 60 hari ke depan). Renderer memilih entri hari
 * ini dari tabel tersebut, jadi "haid ke berapa", fase, maskot, dan
 * penyemangat tetap benar ketika sistem memperbarui widget sendiri
 * (updatePeriodMillis / ponsel restart) tanpa aplikasi dibuka.
 */
internal object ShePeriodWidgetRenderer {

    private const val keyPhaseLabel = "widget_phase_label"
    private const val keyStatus = "widget_status"
    private const val keyShortMessage = "widget_short_message"
    private const val keyMessage = "widget_message"
    private const val keyNextPeriod = "widget_next_period"
    private const val keyMascot = "widget_mascot"
    private const val keyDays = "widget_days"

    /** Sama dengan format `HomeWidgetDaySnapshot.dateKeyOf` di Dart. */
    private val dateFormat = SimpleDateFormat("yyyy-MM-dd", Locale.US)

    private fun todayKey(): String = dateFormat.format(Date())

    /** Entri `widget_days` untuk hari ini, atau null jika belum tersedia. */
    private fun todayDay(data: SharedPreferences): JSONObject? {
        val raw = data.getString(keyDays, null) ?: return null
        return try {
            val days = JSONArray(raw)
            val key = todayKey()
            for (index in 0 until days.length()) {
                val day = days.optJSONObject(index) ?: continue
                if (day.optString("date", "") == key) return day
            }
            null
        } catch (error: JSONException) {
            // data rusak -> pakai nilai terakhir dari Flutter
            null
        }
    }

    /**
     * Ambil teks dari tabel harian lebih dulu (paling baru), lalu nilai
     * terakhir dari Flutter, terakhir fallback statis.
     */
    private fun text(
        context: Context,
        data: SharedPreferences,
        day: JSONObject?,
        dayKey: String,
        key: String,
        fallbackRes: Int,
    ): String {
        val fromDay = day?.optString(dayKey, null)
        if (!fromDay.isNullOrBlank()) return fromDay
        val stored = data.getString(key, null)
        return if (stored.isNullOrBlank()) context.getString(fallbackRes) else stored
    }

    private fun mascotRes(context: Context, data: SharedPreferences, day: JSONObject?): Int {
        val name = day?.optString("mascot", null)?.takeIf { it.isNotBlank() }
            ?: data.getString(keyMascot, null)
            ?: return R.drawable.mascot_follicular
        val id = context.resources.getIdentifier(name, "drawable", context.packageName)
        return if (id != 0) id else R.drawable.mascot_follicular
    }

    private fun openAppIntent(context: Context): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        return PendingIntent.getActivity(
            context,
            0,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    /** 1x4: ringkas, tetap menyapa dengan maskot & satu kalimat. */
    fun bindSmall(context: Context, views: RemoteViews, data: SharedPreferences) {
        val day = todayDay(data)
        views.setTextViewText(
            R.id.widget_status,
            text(context, data, day, "status", keyStatus, R.string.widget_status_fallback),
        )
        views.setTextViewText(
            R.id.widget_short_message,
            text(context, data, day, "short_message", keyShortMessage, R.string.widget_message_fallback),
        )
        views.setTextViewText(
            R.id.widget_phase_label,
            text(context, data, day, "phase_label", keyPhaseLabel, R.string.widget_phase_fallback),
        )
        views.setImageViewResource(R.id.widget_mascot, mascotRes(context, data, day))
        views.setOnClickPendingIntent(R.id.widget_root, openAppIntent(context))
    }

    /** 2x4: status lebih besar, pesan lengkap, dan prediksi haid berikutnya. */
    fun bindMedium(context: Context, views: RemoteViews, data: SharedPreferences) {
        val day = todayDay(data)
        views.setTextViewText(
            R.id.widget_status,
            text(context, data, day, "status", keyStatus, R.string.widget_status_fallback),
        )
        views.setTextViewText(
            R.id.widget_phase_label,
            text(context, data, day, "phase_label", keyPhaseLabel, R.string.widget_phase_fallback),
        )
        views.setTextViewText(
            R.id.widget_message,
            text(context, data, day, "message", keyMessage, R.string.widget_message_fallback),
        )
        val next = data.getString(keyNextPeriod, null)
        views.setTextViewText(
            R.id.widget_next_period,
            if (next.isNullOrBlank()) {
                context.getString(R.string.widget_next_period_fallback)
            } else {
                context.getString(R.string.widget_next_period_format, next)
            },
        )
        views.setImageViewResource(R.id.widget_mascot, mascotRes(context, data, day))
        views.setOnClickPendingIntent(R.id.widget_root, openAppIntent(context))
    }
}
