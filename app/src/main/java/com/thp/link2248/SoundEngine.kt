package com.thp.link2248

import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import java.util.concurrent.Executors
import kotlin.math.PI
import kotlin.math.exp
import kotlin.math.sin

class SoundEngine {
    private val exec = Executors.newSingleThreadExecutor()
    private val sampleRate = 22050
    private val scaleHz = doubleArrayOf(
        523.25, 587.33, 659.25, 783.99, 880.00,
        1046.50, 1174.66, 1318.51, 1567.98, 1760.00
    )

    @Volatile
    var enabled: Boolean = true

    fun playLinkStep(stepIndex: Int) {
        if (!enabled) return
        val freq = scaleHz[stepIndex.coerceIn(0, scaleHz.lastIndex)]
        playTone(freq, 58, 0.28)
    }

    fun playMerge(chainLen: Int) {
        if (!enabled) return
        val base = scaleHz[(chainLen - 1).coerceIn(0, scaleHz.lastIndex - 2)]
        playChord(base, base * 1.25, 130, 0.32)
    }

    fun playMagic() {
        if (!enabled) return
        playChord(659.25, 987.77, 190, 0.36)
    }

    fun playError() {
        if (!enabled) return
        playTone(210.0, 90, 0.25)
    }

    private fun playTone(freqHz: Double, durationMs: Int, volume: Double) {
        exec.execute {
            try {
                val count = (sampleRate * durationMs) / 1000
                val pcm = ShortArray(count)
                for (i in 0 until count) {
                    val t = i.toDouble() / sampleRate
                    val env = exp(-t * 28.0) * (1.0 - exp(-t * 420.0))
                    val s = sin(2.0 * PI * freqHz * t) * env * volume
                    pcm[i] = (s * Short.MAX_VALUE).toInt().coerceIn(Short.MIN_VALUE.toInt(), Short.MAX_VALUE.toInt()).toShort()
                }
                writePcm(pcm)
            } catch (_: Exception) {
            }
        }
    }

    private fun playChord(f1: Double, f2: Double, durationMs: Int, volume: Double) {
        exec.execute {
            try {
                val count = (sampleRate * durationMs) / 1000
                val pcm = ShortArray(count)
                for (i in 0 until count) {
                    val t = i.toDouble() / sampleRate
                    val env = exp(-t * 16.0) * (1.0 - exp(-t * 360.0))
                    val s = (sin(2.0 * PI * f1 * t) * 0.6 + sin(2.0 * PI * f2 * t) * 0.4) * env * volume
                    pcm[i] = (s * Short.MAX_VALUE).toInt().coerceIn(Short.MIN_VALUE.toInt(), Short.MAX_VALUE.toInt()).toShort()
                }
                writePcm(pcm)
            } catch (_: Exception) {
            }
        }
    }

    private fun writePcm(pcm: ShortArray) {
        val bufBytes = pcm.size * 2
        val track = AudioTrack.Builder()
            .setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_GAME)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
            )
            .setAudioFormat(
                AudioFormat.Builder()
                    .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                    .setSampleRate(sampleRate)
                    .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                    .build()
            )
            .setBufferSizeInBytes(bufBytes.coerceAtLeast(2048))
            .setTransferMode(AudioTrack.MODE_STATIC)
            .build()
        track.write(pcm, 0, pcm.size)
        track.play()
        Thread.sleep((pcm.size * 1000L) / sampleRate + 20L)
        track.stop()
        track.release()
    }

    fun release() {
        try { exec.shutdownNow() } catch (_: Exception) {}
    }
}
