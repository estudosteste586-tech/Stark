package __PKG__

import android.Manifest
import android.app.ActivityManager
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.MediaRecorder
import android.os.BatteryManager
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.os.StatFs
import android.provider.OpenableColumns
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import java.util.Locale
import java.util.UUID

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.stark/native"
    private var recorder: MediaRecorder? = null
    private var recordFile: File? = null
    private var tts: TextToSpeech? = null
    private var ttsReady = false
    private var mediaPlayer: MediaPlayer? = null
    private var pendingSpeakResult: MethodChannel.Result? = null
    private var pendingPickResult: MethodChannel.Result? = null
    private var speechRecognizer: SpeechRecognizer? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        tts = TextToSpeech(applicationContext) { status ->
            if (status == TextToSpeech.SUCCESS) {
                val res = tts?.setLanguage(Locale("pt", "BR"))
                if (res == TextToSpeech.LANG_MISSING_DATA || res == TextToSpeech.LANG_NOT_SUPPORTED) {
                    tts?.setLanguage(Locale("pt", "PT"))
                }
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                    tts?.setAudioAttributes(
                        AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_MEDIA)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                            .build()
                    )
                }
                tts?.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
                    override fun onStart(utteranceId: String?) {}
                    override fun onDone(utteranceId: String?) {
                        runOnUiThread {
                            pendingSpeakResult?.success(true)
                            pendingSpeakResult = null
                        }
                    }
                    @Deprecated("Deprecated in Java")
                    override fun onError(utteranceId: String?) {
                        runOnUiThread {
                            pendingSpeakResult?.success(false)
                            pendingSpeakResult = null
                        }
                    }
                    override fun onError(utteranceId: String?, errorCode: Int) {
                        runOnUiThread {
                            pendingSpeakResult?.success(false)
                            pendingSpeakResult = null
                        }
                    }
                })
                ttsReady = true
            }
        }
    }

    private fun getTelemetry(): Map<String, Any> {
        val batIntent = registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
        val level = batIntent?.getIntExtra(BatteryManager.EXTRA_LEVEL, -1) ?: -1
        val scale = batIntent?.getIntExtra(BatteryManager.EXTRA_SCALE, -1) ?: -1
        val batteryPct = if (level >= 0 && scale > 0) (level * 100 / scale) else 0
        val status = batIntent?.getIntExtra(BatteryManager.EXTRA_STATUS, -1) ?: -1
        val charging = status == BatteryManager.BATTERY_STATUS_CHARGING || status == BatteryManager.BATTERY_STATUS_FULL

        val am = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
        val memInfo = ActivityManager.MemoryInfo()
        am.getMemoryInfo(memInfo)
        val ramTotalMb = (memInfo.totalMem / (1024 * 1024)).toInt()
        val ramAvailMb = (memInfo.availMem / (1024 * 1024)).toInt()
        val ramUsedPct = if (ramTotalMb > 0) ((ramTotalMb - ramAvailMb) * 100 / ramTotalMb) else 0

        val stat = StatFs(Environment.getDataDirectory().path)
        val storageTotal = stat.blockCountLong * stat.blockSizeLong
        val storageFree = stat.availableBlocksLong * stat.blockSizeLong
        val storageUsedPct = if (storageTotal > 0) (((storageTotal - storageFree) * 100) / storageTotal).toInt() else 0
        val storageFreeGb = storageFree / (1024.0 * 1024.0 * 1024.0)

        return mapOf(
            "battery" to batteryPct,
            "charging" to charging,
            "ramUsedPct" to ramUsedPct,
            "ramAvailMb" to ramAvailMb,
            "ramTotalMb" to ramTotalMb,
            "storageUsedPct" to storageUsedPct,
            "storageFreeGb" to (storageFreeGb * 10).toInt() / 10.0,
            "cpuCores" to Runtime.getRuntime().availableProcessors(),
            "model" to "${Build.MANUFACTURER} ${Build.MODEL}",
            "android" to Build.VERSION.RELEASE
        )
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "getStorageDir" -> result.success(filesDir.absolutePath)
                "getTelemetry" -> result.success(getTelemetry())
                "getTtsStatus" -> result.success(if (ttsReady) "ONLINE" else "OFFLINE")
                "requestMic" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M &&
                        checkSelfPermission(Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) {
                        requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), 1001)
                        result.success(false)
                    } else result.success(true)
                }
                "startRecord" -> {
                    try {
                        val file = File(cacheDir, "stark_rec_${System.currentTimeMillis()}.m4a")
                        val rec: MediaRecorder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) MediaRecorder(this) else {
                            @Suppress("DEPRECATION") MediaRecorder()
                        }
                        rec.setAudioSource(MediaRecorder.AudioSource.MIC)
                        rec.setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
                        rec.setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
                        rec.setAudioEncodingBitRate(64000)
                        rec.setAudioSamplingRate(16000)
                        rec.setOutputFile(file.absolutePath)
                        rec.prepare()
                        rec.start()
                        recorder = rec
                        recordFile = file
                        result.success(file.absolutePath)
                    } catch (e: Exception) {
                        result.error("REC_ERR", e.message, null)
                    }
                }
                "stopRecord" -> {
                    try {
                        recorder?.stop()
                        recorder?.release()
                        recorder = null
                        result.success(recordFile?.absolutePath)
                    } catch (e: Exception) {
                        recorder?.release()
                        recorder = null
                        result.error("STOP_ERR", e.message, null)
                    }
                }
                "startNativeStt" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M &&
                        checkSelfPermission(Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) {
                        requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), 1001)
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    try {
                        speechRecognizer?.destroy()
                        speechRecognizer = SpeechRecognizer.createSpeechRecognizer(this)
                        speechRecognizer?.setRecognitionListener(object : RecognitionListener {
                            override fun onReadyForSpeech(params: Bundle?) {}
                            override fun onBeginningOfSpeech() {}
                            override fun onRmsChanged(rmsdB: Float) {}
                            override fun onBufferReceived(buffer: ByteArray?) {}
                            override fun onEndOfSpeech() {}
                            override fun onError(error: Int) {
                                runOnUiThread {
                                    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
                                        .invokeMethod("onNativeSttError", error.toString())
                                }
                            }
                            override fun onResults(results: Bundle?) {
                                val list = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                                val text = list?.firstOrNull() ?: ""
                                runOnUiThread {
                                    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
                                        .invokeMethod("onNativeSttResult", text)
                                }
                            }
                            override fun onPartialResults(partialResults: Bundle?) {}
                            override fun onEvent(eventType: Int, params: Bundle?) {}
                        })
                        val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                            putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                            putExtra(RecognizerIntent.EXTRA_LANGUAGE, "pt-BR")
                            putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, false)
                        }
                        speechRecognizer?.startListening(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
                "stopNativeStt" -> {
                    try { speechRecognizer?.stopListening() } catch (_: Exception) {}
                    result.success(true)
                }
                "playAudioFile" -> {
                    val path = call.argument<String>("path") ?: ""
                    pendingSpeakResult = result
                    mediaPlayer?.stop()
                    mediaPlayer?.release()
                    mediaPlayer = null
                    tts?.stop()
                    try {
                        val f = File(path)
                        if (!f.exists()) {
                            pendingSpeakResult?.success(false)
                            pendingSpeakResult = null
                            return@setMethodCallHandler
                        }
                        mediaPlayer = MediaPlayer().apply {
                            setAudioAttributes(
                                AudioAttributes.Builder()
                                    .setUsage(AudioAttributes.USAGE_MEDIA)
                                    .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                                    .build()
                            )
                            setDataSource(f.absolutePath)
                            setOnCompletionListener {
                                pendingSpeakResult?.success(true)
                                pendingSpeakResult = null
                            }
                            setOnErrorListener { _, _, _ ->
                                pendingSpeakResult?.success(false)
                                pendingSpeakResult = null
                                true
                            }
                            prepare()
                            start()
                        }
                    } catch (e: Exception) {
                        pendingSpeakResult?.success(false)
                        pendingSpeakResult = null
                    }
                }
                "stopSpeak" -> {
                    mediaPlayer?.stop()
                    mediaPlayer?.release()
                    mediaPlayer = null
                    tts?.stop()
                    pendingSpeakResult?.success(true)
                    pendingSpeakResult = null
                    result.success(true)
                }
                "speakNative" -> {
                    val text = call.argument<String>("text") ?: ""
                    val pitch = (call.argument<Double>("pitch") ?: 0.95).toFloat()
                    val rate = (call.argument<Double>("rate") ?: 1.05).toFloat()
                    pendingSpeakResult = result
                    mediaPlayer?.stop()
                    mediaPlayer?.release()
                    mediaPlayer = null
                    try {
                        tts?.setPitch(pitch)
                        tts?.setSpeechRate(rate)
                        val id = UUID.randomUUID().toString()
                        tts?.speak(text, TextToSpeech.QUEUE_FLUSH, Bundle(), id)
                    } catch (_: Exception) {
                        pendingSpeakResult?.success(false)
                        pendingSpeakResult = null
                    }
                }
                "pickFile" -> {
                    pendingPickResult = result
                    val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = "*/*"
                        putExtra(Intent.EXTRA_MIME_TYPES, arrayOf("application/pdf", "text/plain", "*/*"))
                    }
                    startActivityForResult(intent, 2002)
                }
                else -> result.notImplemented()
            }
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == 2002) {
            if (resultCode == RESULT_OK && data?.data != null) {
                val uri = data.data!!
                try {
                    var name = "documento.txt"
                    contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { c ->
                        if (c.moveToFirst()) name = c.getString(0)
                    }
                    val ext = name.substringAfterLast('.', 'txt')
                    val outFile = File(cacheDir, "picked_${System.currentTimeMillis()}.$ext")
                    contentResolver.openInputStream(uri)?.use { input ->
                        FileOutputStream(outFile).use { input.copyTo(it) }
                    }
                    pendingPickResult?.success(mapOf("path" to outFile.absolutePath, "name" to name))
                } catch (e: Exception) {
                    pendingPickResult?.error("PICK_ERR", e.message, null)
                }
            } else {
                pendingPickResult?.success(null)
            }
            pendingPickResult = null
        }
    }

    override fun onDestroy() {
        recorder?.release()
        mediaPlayer?.release()
        speechRecognizer?.destroy()
        tts?.shutdown()
        super.onDestroy()
    }
}
