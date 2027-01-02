package com.vexatune.music

import android.media.audiofx.Visualizer
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import kotlin.math.hypot
import kotlin.math.min

class MainActivity : AudioServiceActivity() {
    private var visualizer: Visualizer? = null
    private var eventSink: EventChannel.EventSink? = null
    private val bandCount = 24

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "com.vexatune.music/visualizer_stream")
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    eventSink = events
                }

                override fun onCancel(arguments: Any?) {
                    eventSink = null
                    releaseVisualizer()
                }
            })

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.vexatune.music/visualizer")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "start" -> {
                        val sessionId = call.argument<Int>("sessionId") ?: 0
                        val ok = startVisualizer(sessionId)
                        result.success(ok)
                    }
                    "stop" -> {
                        releaseVisualizer()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun startVisualizer(sessionId: Int): Boolean {
        return try {
            releaseVisualizer()
            val v = Visualizer(sessionId)
            val range = Visualizer.getCaptureSizeRange()
            v.captureSize = min(range[1], 512)
            v.setDataCaptureListener(object : Visualizer.OnDataCaptureListener {
                override fun onWaveFormDataCapture(
                    vis: Visualizer?,
                    waveform: ByteArray?,
                    samplingRate: Int
                ) {
                    // Using FFT stream for accurate beat/frequency bars.
                }

                override fun onFftDataCapture(
                    vis: Visualizer?,
                    fft: ByteArray?,
                    samplingRate: Int
                ) {
                    val sink = eventSink ?: return
                    if (fft == null || fft.size < 4) return

                    val magnitudes = ArrayList<Double>(bandCount)
                    val bins = fft.size / 2
                    for (i in 0 until bandCount) {
                        val startBin = (i * bins) / bandCount
                        val endBin = min(bins, ((i + 1) * bins) / bandCount)
                        var sum = 0.0
                        var count = 0
                        for (b in startBin until endBin) {
                            val re = fft[b * 2].toDouble()
                            val im = fft[b * 2 + 1].toDouble()
                            sum += hypot(re, im)
                            count++
                        }
                        val avg = if (count > 0) sum / count else 0.0
                        // Normalize gently for musical visual punch
                        val normalized = (avg / 42.0).coerceIn(0.06, 1.0)
                        magnitudes.add(normalized)
                    }
                    runOnUiThread { sink.success(magnitudes) }
                }
            }, Visualizer.getMaxCaptureRate() / 2, false, true)
            v.enabled = true
            visualizer = v
            true
        } catch (_: Throwable) {
            false
        }
    }

    private fun releaseVisualizer() {
        try {
            visualizer?.enabled = false
            visualizer?.release()
        } catch (_: Throwable) {
        } finally {
            visualizer = null
        }
    }

    override fun onDestroy() {
        releaseVisualizer()
        super.onDestroy()
    }
}
