package com.sarthak.musictranscriber.music_transcriber

import android.Manifest
import android.app.Activity
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/** Progress and "done" notifications for the offline MP3 export. */
object ExportNotifier {
    private const val CHANNEL_PROGRESS = "export_progress"
    private const val CHANNEL_DONE = "export_done"
    private const val ID = 4711

    fun register(activity: Activity, messenger: BinaryMessenger) {
        MethodChannel(messenger, "music_transcriber/export_notify").setMethodCallHandler { call, result ->
            if (call.method != "update") return@setMethodCallHandler result.notImplemented()
            val title = call.argument<String>("title") ?: "Export"
            val percent = call.argument<Int>("percent") ?: 0
            val done = call.argument<Boolean>("done") ?: false
            val failed = call.argument<Boolean>("failed") ?: false
            show(activity, title, percent, done, failed)
            result.success(null)
        }
    }

    private fun show(activity: Activity, title: String, percent: Int, done: Boolean, failed: Boolean) {
        if (Build.VERSION.SDK_INT >= 33 &&
            activity.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        ) {
            activity.requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 77)
            return
        }
        val manager = activity.getSystemService(NotificationManager::class.java)
        manager.createNotificationChannel(
            NotificationChannel(CHANNEL_PROGRESS, "Export progress", NotificationManager.IMPORTANCE_LOW)
        )
        manager.createNotificationChannel(
            NotificationChannel(CHANNEL_DONE, "Export finished", NotificationManager.IMPORTANCE_DEFAULT)
        )
        val builder = if (done || failed) {
            NotificationCompat.Builder(activity, CHANNEL_DONE)
                .setContentTitle(title)
                .setContentText(if (failed) "Export failed" else "Export complete")
                .setAutoCancel(true)
        } else {
            NotificationCompat.Builder(activity, CHANNEL_PROGRESS)
                .setContentTitle(title)
                .setContentText("$percent% complete")
                .setProgress(100, percent, false)
                .setOngoing(true)
                .setOnlyAlertOnce(true)
        }
        builder.setSmallIcon(android.R.drawable.stat_sys_download_done)
        manager.notify(ID, builder.build())
    }
}
