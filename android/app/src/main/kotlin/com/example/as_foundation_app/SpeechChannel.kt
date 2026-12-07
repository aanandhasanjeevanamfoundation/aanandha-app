package com.example.as_foundation_app

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

/** Reads text aloud with the phone's own text-to-speech engine. */
class SpeechChannel(context: Context, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "asf/speech")
    private var tts: TextToSpeech? = null
    private var ready = false
    private var rate = 1.0f
    private var language = Locale.US
    private var lastId = ""
    private var queued: (() -> Unit)? = null
    private val main = Handler(Looper.getMainLooper())

    private fun tell(method: String) = main.post { channel.invokeMethod(method, null) }

    init {
        tts = TextToSpeech(context.applicationContext) { status ->
            ready = status == TextToSpeech.SUCCESS
            if (ready) {
                tts?.setOnUtteranceProgressListener(listener)
                queued?.invoke()
            }
            queued = null
        }
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "isLanguageAvailable" -> whenReady(result) {
                    val code = tts?.isLanguageAvailable(Locale.forLanguageTag(call.arguments as String))
                    result.success(code != null && code >= TextToSpeech.LANG_AVAILABLE)
                }
                "setLanguage" -> {
                    language = Locale.forLanguageTag(call.arguments as String)
                    result.success(1)
                }
                "setSpeechRate" -> {
                    // 0.5 in the app is the normal speed.
                    rate = ((call.arguments as Double) * 2).toFloat()
                    result.success(1)
                }
                "speak" -> whenReady(result) { speak(call.arguments as String, result) }
                "stop" -> {
                    tts?.stop()
                    result.success(1)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun whenReady(result: MethodChannel.Result, action: () -> Unit) {
        when {
            ready -> action()
            tts == null -> result.success(0)
            else -> queued = action
        }
    }

    private fun speak(text: String, result: MethodChannel.Result) {
        val engine = tts ?: return result.success(0)
        engine.language = language
        engine.setSpeechRate(rate)
        // The engine refuses very long text, so it is read in pieces.
        val limit = TextToSpeech.getMaxSpeechInputLength() - 1
        val pieces = text.chunked(limit.coerceAtMost(3000))
        engine.stop()
        pieces.forEachIndexed { i, piece ->
            val id = "asf_${System.nanoTime()}_$i"
            if (i == pieces.lastIndex) lastId = id
            val mode = if (i == 0) TextToSpeech.QUEUE_FLUSH else TextToSpeech.QUEUE_ADD
            if (engine.speak(piece, mode, null, id) != TextToSpeech.SUCCESS) {
                return result.success(0)
            }
        }
        result.success(1)
    }

    private val listener = object : UtteranceProgressListener() {
        override fun onStart(utteranceId: String?) {}

        override fun onDone(utteranceId: String?) {
            if (utteranceId == lastId) tell("completed")
        }

        @Deprecated("Deprecated in Java")
        override fun onError(utteranceId: String?) {
            tell("error")
        }

        override fun onStop(utteranceId: String?, interrupted: Boolean) {
            if (utteranceId == lastId) tell("cancelled")
        }
    }

    fun shutdown() {
        tts?.stop()
        tts?.shutdown()
        tts = null
    }
}
