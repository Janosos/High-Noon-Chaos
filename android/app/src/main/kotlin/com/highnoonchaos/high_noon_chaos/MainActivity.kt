package com.highnoonchaos.high_noon_chaos

import android.content.Context
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val channelName = "com.highnoonchaos/audio"
    private var bgmPlayer: MediaPlayer? = null
    private var currentBgmPath: String? = null
    private val activeSfxPlayers = ArrayDeque<MediaPlayer>()
    private val maxConcurrentSfx = 8

    private val gameAudioAttrs: AudioAttributes by lazy {
        AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_GAME)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "playSfx" -> {
                        val path = call.argument<String>("path")
                        val volume = (call.argument<Double>("volume") ?: 0.8).toFloat().coerceIn(0f, 1f)
                        if (!path.isNullOrEmpty()) {
                            playSfxFile(path, volume)
                        }
                        result.success(null)
                    }
                    "setMusic" -> {
                        val path = call.argument<String>("path")
                        val volume = (call.argument<Double>("volume") ?: 0.5).toFloat().coerceIn(0f, 1f)
                        if (path.isNullOrEmpty() || volume <= 0.005f) {
                            stopBgm()
                        } else {
                            playOrUpdateBgm(path, volume)
                        }
                        result.success(null)
                    }
                    "stopMusic" -> {
                        stopBgm()
                        result.success(null)
                    }
                    "vibrate" -> {
                        val durationMs = (call.argument<Int>("durationMs") ?: 18).toLong().coerceIn(8L, 120L)
                        triggerVibration(durationMs)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun playSfxFile(path: String, volume: Float) {
        val file = File(path)
        if (!file.exists()) return
        try {
            while (activeSfxPlayers.size >= maxConcurrentSfx) {
                val oldest = activeSfxPlayers.removeFirstOrNull() ?: break
                runCatching {
                    if (oldest.isPlaying) oldest.stop()
                    oldest.release()
                }
            }
            val mp = MediaPlayer()
            mp.setAudioAttributes(gameAudioAttrs)
            mp.setDataSource(file.absolutePath)
            mp.setVolume(volume, volume)
            mp.setOnCompletionListener { player ->
                activeSfxPlayers.remove(player)
                runCatching { player.release() }
            }
            mp.setOnErrorListener { player, _, _ ->
                activeSfxPlayers.remove(player)
                runCatching { player.release() }
                true
            }
            mp.prepare()
            activeSfxPlayers.addLast(mp)
            mp.start()
        } catch (_: Exception) {
        }
    }

    private fun playOrUpdateBgm(path: String, volume: Float) {
        val file = File(path)
        if (!file.exists()) return
        try {
            val existing = bgmPlayer
            if (existing != null && currentBgmPath == path) {
                existing.setVolume(volume, volume)
                if (!existing.isPlaying) {
                    existing.start()
                }
                return
            }
            stopBgm()
            val mp = MediaPlayer()
            mp.setAudioAttributes(gameAudioAttrs)
            mp.setDataSource(file.absolutePath)
            mp.isLooping = true
            mp.setVolume(volume, volume)
            mp.prepare()
            mp.start()
            bgmPlayer = mp
            currentBgmPath = path
        } catch (_: Exception) {
        }
    }

    private fun stopBgm() {
        val existing = bgmPlayer
        bgmPlayer = null
        currentBgmPath = null
        if (existing != null) {
            runCatching {
                if (existing.isPlaying) existing.stop()
                existing.release()
            }
        }
    }

    private fun triggerVibration(durationMs: Long) {
        try {
            val vibrator: Vibrator? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val vm = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
                vm?.defaultVibrator
            } else {
                @Suppress("DEPRECATION")
                getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
            }
            if (vibrator == null || !vibrator.hasVibrator()) return
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                vibrator.vibrate(
                    VibrationEffect.createOneShot(durationMs, VibrationEffect.DEFAULT_AMPLITUDE)
                )
            } else {
                @Suppress("DEPRECATION")
                vibrator.vibrate(durationMs)
            }
        } catch (_: Exception) {
        }
    }

    override fun onDestroy() {
        stopBgm()
        while (activeSfxPlayers.isNotEmpty()) {
            val mp = activeSfxPlayers.removeFirstOrNull() ?: break
            runCatching { mp.release() }
        }
        super.onDestroy()
    }
}
