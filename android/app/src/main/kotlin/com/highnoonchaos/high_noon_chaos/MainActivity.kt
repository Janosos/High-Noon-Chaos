package com.highnoonchaos.high_noon_chaos

import android.content.Context
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.SoundPool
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

    private var sfxPool: SoundPool? = null
    private val loadedSoundIds = HashMap<String, Int>()
    private val pendingPlayVolumes = HashMap<Int, Float>()

    private val gameAudioAttrs: AudioAttributes by lazy {
        AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_GAME)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
    }

    private fun ensureSoundPool(): SoundPool {
        val existing = sfxPool
        if (existing != null) return existing
        val created = SoundPool.Builder()
            .setMaxStreams(8)
            .setAudioAttributes(gameAudioAttrs)
            .build()
        created.setOnLoadCompleteListener { pool, sampleId, status ->
            val pendingVol = pendingPlayVolumes.remove(sampleId)
            if (status == 0 && pendingVol != null) {
                pool.play(sampleId, pendingVol, pendingVol, 1, 0, 1.0f)
            }
        }
        sfxPool = created
        return created
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "playSfx" -> {
                        val path = call.argument<String>("path")
                        val volume = (call.argument<Double>("volume") ?: 0.8).toFloat().coerceIn(0f, 1f)
                        if (!path.isNullOrEmpty() && volume > 0.005f) {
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
        try {
            val pool = ensureSoundPool()
            val cachedId = loadedSoundIds[path]
            if (cachedId != null) {
                if (pendingPlayVolumes.containsKey(cachedId)) {
                    pendingPlayVolumes[cachedId] = volume
                } else {
                    pool.play(cachedId, volume, volume, 1, 0, 1.0f)
                }
                return
            }
            val file = File(path)
            if (!file.exists()) return
            val soundId = pool.load(file.absolutePath, 1)
            if (soundId > 0) {
                loadedSoundIds[path] = soundId
                pendingPlayVolumes[soundId] = volume
            }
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
        loadedSoundIds.clear()
        pendingPlayVolumes.clear()
        sfxPool?.let { pool ->
            runCatching { pool.release() }
        }
        sfxPool = null
        super.onDestroy()
    }
}
