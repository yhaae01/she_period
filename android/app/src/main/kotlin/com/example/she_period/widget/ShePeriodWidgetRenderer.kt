package com.example.she_period.widget

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.widget.RemoteViews
import com.example.she_period.MainActivity
import com.example.she_period.R

/**
 * Mengisi layout widget dari data yang dikirim Flutter lewat `home_widget`.
 *
 * Kunci ("widget_*") sama dengan `HomeWidgetSnapshot` di Dart dan
 * `WidgetSnapshot` di iOS. Semua punya fallback supaya widget tetap manis
 * sebelum aplikasi pernah dibuka / data belum tersedia.
 */
internal object ShePeriodWidgetRenderer {

    private const val keyPhaseLabel = "widget_phase_label"
    private const val keyStatus = "widget_status"
    private const val keyShortMessage = "widget_short_message"
    private const val keyMessage = "widget_message"
    private const val keyNextPeriod = "widget_next_period"
    private const val keyMascot = "widget_mascot"

    private fun mascotRes(context: Context, data: SharedPreferences): Int {
        val name = data.getString(keyMascot, null) ?: return R.drawable.mascot_follicular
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

    private fun text(
        context: Context,
        data: SharedPreferences,
        key: String,
        fallbackRes: Int,
    ): String {
        val value = data.getString(key, null)
        return if (value.isNullOrBlank()) context.getString(fallbackRes) else value
    }

    /** 1x4: ringkas, tetap menyapa dengan maskot & satu kalimat. */
    fun bindSmall(context: Context, views: RemoteViews, data: SharedPreferences) {
        views.setTextViewText(
            R.id.widget_status,
            text(context, data, keyStatus, R.string.widget_status_fallback),
        )
        views.setTextViewText(
            R.id.widget_short_message,
            text(context, data, keyShortMessage, R.string.widget_message_fallback),
        )
        views.setTextViewText(
            R.id.widget_phase_label,
            text(context, data, keyPhaseLabel, R.string.widget_phase_fallback),
        )
        views.setImageViewResource(R.id.widget_mascot, mascotRes(context, data))
        views.setOnClickPendingIntent(R.id.widget_root, openAppIntent(context))
    }

    /** 2x4: status lebih besar, pesan lengkap, dan prediksi haid berikutnya. */
    fun bindMedium(context: Context, views: RemoteViews, data: SharedPreferences) {
        views.setTextViewText(
            R.id.widget_status,
            text(context, data, keyStatus, R.string.widget_status_fallback),
        )
        views.setTextViewText(
            R.id.widget_phase_label,
            text(context, data, keyPhaseLabel, R.string.widget_phase_fallback),
        )
        views.setTextViewText(
            R.id.widget_message,
            text(context, data, keyMessage, R.string.widget_message_fallback),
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
        views.setImageViewResource(R.id.widget_mascot, mascotRes(context, data))
        views.setOnClickPendingIntent(R.id.widget_root, openAppIntent(context))
    }
}
