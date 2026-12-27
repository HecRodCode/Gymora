package com.hecrodcode.gymora

import android.app.UiModeManager
import android.content.Intent
import android.media.AudioManager
import android.media.ToneGenerator
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var tones: ToneGenerator? = null

    // The other side is lib/core/device.dart.
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "gymora/device")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "beep" -> beep(isLong = call.arguments == true)
                    "keepScreenOn" -> keepScreenOn(call.arguments == true)
                    "openWithTheme" -> openWithTheme(call.arguments as String)
                    "openSettings" -> openSettings()
                    else -> return@setMethodCallHandler result.notImplemented()
                }
                result.success(null)
            }
    }

    /** Uses the media volume, so that it is heard from far away. */
    private fun beep(isLong: Boolean) {
        try {
            val tones = tones
                ?: ToneGenerator(AudioManager.STREAM_MUSIC, ToneGenerator.MAX_VOLUME).also { tones = it }
            if (isLong) tones.startTone(ToneGenerator.TONE_DTMF_D, 500)
            else tones.startTone(ToneGenerator.TONE_DTMF_1, 120)
        } catch (_: RuntimeException) {
            // The phone has no free audio channel. The countdown is also on the screen.
        }
    }

    private fun keepScreenOn(isOn: Boolean) {
        val flag = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
        if (isOn) window.addFlags(flag) else window.clearFlags(flag)
    }

    /** The app may be dark while the phone is not. Android remembers it. */
    private fun openWithTheme(name: String) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return
        getSystemService(UiModeManager::class.java).setApplicationNightMode(
            when (name) {
                "dark" -> UiModeManager.MODE_NIGHT_YES
                "light" -> UiModeManager.MODE_NIGHT_NO
                else -> UiModeManager.MODE_NIGHT_AUTO
            },
        )
    }

    private fun openSettings() {
        val app = Uri.fromParts("package", packageName, null)
        startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, app))
    }

    override fun onDestroy() {
        tones?.release()
        tones = null
        super.onDestroy()
    }
}
