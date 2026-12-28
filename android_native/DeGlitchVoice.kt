package com.deglitch.device

import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import android.speech.tts.TextToSpeech
import java.util.Locale

/**
 * Listens for one spoken sentence and reads short replies aloud. Must be used on the main thread.
 * On-device recognition is tried first (Android 12+), because it is quicker and works without internet.
 */
class DeGlitchVoice(private val context: Context, private val send: (Map<String, Any>) -> Unit) {
    private var recognizer: SpeechRecognizer? = null
    private var session = 0
    private var tts: TextToSpeech? = null
    private var ttsReady = false
    private var waiting: Pair<String, String>? = null

    private val onDeviceReady: Boolean
        get() = Build.VERSION.SDK_INT >= 31 && SpeechRecognizer.isOnDeviceRecognitionAvailable(context)

    fun available(): Boolean = onDeviceReady || SpeechRecognizer.isRecognitionAvailable(context)

    fun start(language: String, hints: List<String>) {
        cancel()
        tts?.stop()
        listen(language, hints, onDeviceReady)
    }

    private fun listen(language: String, hints: List<String>, onDevice: Boolean) {
        val id = ++session
        val r = if (onDevice && Build.VERSION.SDK_INT >= 31) SpeechRecognizer.createOnDeviceSpeechRecognizer(context)
                else SpeechRecognizer.createSpeechRecognizer(context)
        recognizer = r
        r.setRecognitionListener(object : RecognitionListener {
            private fun emit(type: String, vararg more: Pair<String, Any>) {
                if (id == session) send(mapOf("type" to type) + more)
            }
            private fun texts(b: Bundle?) =
                b?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)?.filter { it.isNotBlank() } ?: emptyList()

            override fun onReadyForSpeech(params: Bundle?) = emit("ready")
            override fun onPartialResults(b: Bundle?) { val t = texts(b); if (t.isNotEmpty()) emit("partial", "texts" to t) }
            override fun onResults(b: Bundle?) { emit("final", "texts" to texts(b)); if (id == session) release() }
            override fun onError(error: Int) {
                if (id != session) return
                release()
                // The phone may not have this language downloaded; the normal recogniser may still know it.
                val missingLanguage = error == 12 || error == 13
                if (onDevice && missingLanguage && SpeechRecognizer.isRecognitionAvailable(context)) {
                    listen(language, hints, false)
                } else {
                    send(mapOf("type" to "error", "code" to when (error) {
                        SpeechRecognizer.ERROR_NO_MATCH, SpeechRecognizer.ERROR_SPEECH_TIMEOUT -> "nothing_heard"
                        SpeechRecognizer.ERROR_NETWORK, SpeechRecognizer.ERROR_NETWORK_TIMEOUT, SpeechRecognizer.ERROR_SERVER -> "network"
                        SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS -> "permission"
                        12, 13 -> "language"
                        else -> "other"
                    }))
                }
            }
            override fun onRmsChanged(rms: Float) {}
            override fun onBeginningOfSpeech() {}
            override fun onBufferReceived(buffer: ByteArray?) {}
            override fun onEndOfSpeech() = emit("end")
            override fun onEvent(type: Int, params: Bundle?) {}
        })
        val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH)
            .putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
            .putExtra(RecognizerIntent.EXTRA_LANGUAGE, language)
            .putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
            .putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 5)
            .putExtra(RecognizerIntent.EXTRA_SPEECH_INPUT_COMPLETE_SILENCE_LENGTH_MILLIS, 700L)
        if (Build.VERSION.SDK_INT >= 33) intent.putStringArrayListExtra(RecognizerIntent.EXTRA_BIASING_STRINGS, ArrayList(hints))
        r.startListening(intent)
    }

    private fun release() { recognizer?.destroy(); recognizer = null }

    fun cancel() { session++; recognizer?.cancel(); release() }

    fun speak(text: String, language: String) {
        if (tts == null) {
            waiting = text to language
            tts = TextToSpeech(context) { status ->
                ttsReady = status == TextToSpeech.SUCCESS
                waiting?.let { (t, l) -> waiting = null; say(t, l) }
            }
        } else if (ttsReady) say(text, language) else waiting = text to language
    }

    private fun say(text: String, language: String) {
        val engine = tts ?: return
        if (!ttsReady || engine.setLanguage(Locale.forLanguageTag(language)) < TextToSpeech.LANG_AVAILABLE) return
        engine.speak(text, TextToSpeech.QUEUE_FLUSH, null, "deglitch")
    }

    fun stopSpeaking() { waiting = null; tts?.stop() }

    fun dispose() { cancel(); tts?.shutdown(); tts = null; ttsReady = false }
}
