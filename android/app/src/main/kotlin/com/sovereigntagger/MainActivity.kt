// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

package com.sovereigntagger

import android.app.Activity
import android.app.RecoverableSecurityException
import android.content.Context
import android.content.Intent
import android.media.audiofx.LoudnessEnhancer
import android.net.Uri
import kotlin.math.roundToInt
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicInteger
import android.os.Build
import android.os.Bundle
import android.os.CancellationSignal
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.util.Log
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.android.RenderMode
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import com.chaquo.python.Python

class MainActivity: AudioServiceActivity() {
    override fun getRenderMode(): RenderMode = RenderMode.texture

    private val YTDLP_CHANNEL = "com.sovereign.tagger/ytdlp"
    private val EVENT_CHANNEL = "com.sovereign.tagger/ytdlp_events"
    private val ID3_CHANNEL = "com.sovereign.tagger/id3"
    private val EXIF_CHANNEL = "com.sovereign.tagger/native_exif"
    private val ACRCLOUD_CHANNEL = "com.sovereign.tagger/acrcloud"
    private val STORAGE_CHANNEL = "com.sovereign.tagger/storage"
    private val SPIDER_CHANNEL = "com.sovereign.tagger/spider"
    private val SHARE_CHANNEL = "com.sovereign.tagger/share"
    private val WIDGET_CHANNEL = "com.sovereign.tagger/widget"
    private val SFX_CHANNEL = "com.sovereign.tagger/sfx"
    private val WHISTLE_CHANNEL = "com.sovereign.tagger/whistle"
    private val EMBEDDINGS_CHANNEL = "com.sovereign.tagger/embeddings"
    private val AUDIO_FX_CHANNEL = "com.sovereign.tagger/audio_fx"
    private val PCLOUD_AUTH_CHANNEL = "com.sovereign.tagger/pcloud_auth"
    private val HEADSET_ROUTE_CHANNEL = "com.sovereign.tagger/headset_route"
    private val SHORTCUT_CHANNEL = "com.sovereign.tagger/shortcut"

    private val independentEq = Sovereign15BandEq()
    private var hwLoudness: LoudnessEnhancer? = null
    private var hwAudioSessionId: Int = 0

    private val REQ_WRITE = 7301
    private val REQ_DELETE = 7302
    private val REQ_RECOVERABLE_WRITE = 7303
    private val REQ_RECOVERABLE_DELETE = 7304
    private val REQ_BIOMETRIC = 7305
    private var biometricResult: MethodChannel.Result? = null

    private val pcmRecorderBridge by lazy { PcmRecorderBridge(this) }
    private val pcmRecorderChannel = "com.sovereign.tagger/pcm_recorder"
    private val pcmEventChannel = "com.sovereign.tagger/pcm_events"

    private val whistleBridge by lazy { WhistleBridge(this) }
    private val embeddingBridge by lazy { EmbeddingGemmaBridge(this) }

    private var eventSink: EventChannel.EventSink? = null
    private var pcmEventSink: EventChannel.EventSink? = null
    private var shareSink: EventChannel.EventSink? = null
    private var pendingShare: String? = null
    private var shortcutSink: EventChannel.EventSink? = null
    private var pendingShortcut: String? = null
    private val headsetRouteBridge by lazy { HeadsetRouteBridge(this) }
    private var pendingAuthRedirect: String? = null
    private val storageBridge by lazy { StorageBridge(this) }
    private val nativeExifBridge = NativeExifBridge()
    private var sfxEngine: SfxEngine? = null

    private var pendingGrantResult: MethodChannel.Result? = null
    private val recoverableQueue = ArrayDeque<Uri>()
    private var recoverableDeleting = false

    private val pythonEngine: Python by lazy {
        PythonRuntime.ensureInitialized(this)
    }

    private val ytBridgeModule by lazy { pythonEngine.getModule("sovereign_yt.bridge") }
    private val ytUpdaterModule by lazy { pythonEngine.getModule("sovereign_yt.updater") }
    private val spiderPythonModule by lazy { pythonEngine.getModule("sovereign_yt.spider") }
    private val doctorPythonModule by lazy { pythonEngine.getModule("sovereign_yt.doctor") }

    private val mainHandler = Handler(Looper.getMainLooper())

    private val bridgeThreadCount = AtomicInteger(0)

    private val bridgeExecutor = Executors.newCachedThreadPool { r ->
        Thread(r, "MainActivityBridge-${bridgeThreadCount.incrementAndGet()}").apply { isDaemon = true }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            window.setHideOverlayWindows(true)
        }
        window.decorView.filterTouchesWhenObscured = true
        captureShare(intent)
        captureAuthRedirect(intent)
        captureShortcut(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        captureShare(intent)
        captureAuthRedirect(intent)
        captureShortcut(intent)
    }

    private fun captureAuthRedirect(intent: Intent?) {
        if (intent == null || intent.action != Intent.ACTION_VIEW) return
        val data = intent.data ?: return
        if (data.scheme != "sovereigntagger" || data.host != "pcloud") return
        pendingAuthRedirect = data.toString()
    }

    private fun captureShortcut(intent: Intent?) {
        if (intent == null || intent.action != "com.sovereigntagger.action.SHORTCUT") return
        val action = intent.getStringExtra("shortcut") ?: return
        intent.removeExtra("shortcut")
        val sink = shortcutSink
        if (sink != null) sink.success(action) else pendingShortcut = action
    }

    private fun captureShare(intent: Intent?) {
        if (intent == null || intent.action != Intent.ACTION_SEND) return
        if (intent.type?.startsWith("text/") != true) return
        val text = intent.getStringExtra(Intent.EXTRA_TEXT) ?: return
        val url = Regex("https?://\\S+").find(text)?.value ?: text.trim()
        if (url.isEmpty()) return
        intent.removeExtra(Intent.EXTRA_TEXT)
        val sink = shareSink
        if (sink != null) sink.success(url) else pendingShare = url
    }

    private fun runAsync(result: MethodChannel.Result, code: String, block: () -> Any?) {
        bridgeExecutor.execute {
            try {
                val value = block()
                mainHandler.post { result.success(value) }
            } catch (e: Throwable) {
                Log.e("MainActivity", "$code failed", e)
                mainHandler.post { result.error(code, e.toString(), null) }
            }
        }
    }

    override fun onTrimMemory(level: Int) {
        super.onTrimMemory(level)
        embeddingBridge.onTrimMemory(level)
        storageBridge.trimThumbnailCache(level)
    }

    override fun onDestroy() {
        bridgeExecutor.shutdown()
        independentEq.release()
        try { hwLoudness?.release() } catch (_: Throwable) {}
        hwLoudness = null
        hwAudioSessionId = 0
        sfxEngine?.release()
        sfxEngine = null
        embeddingBridge.release()
        super.onDestroy()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        val credentialVault = CredentialVault(applicationContext)
        MethodChannel(messenger, "com.sovereign.tagger/secrets").setMethodCallHandler { call, result ->
            val name = call.argument<String>("name") ?: ""
            when (call.method) {
                "get" -> runAsync(result, "CREDENTIAL_VAULT") { credentialVault.read(name) }
                "put" -> {
                    val value = call.argument<String>("value") ?: ""
                    runAsync(result, "CREDENTIAL_VAULT") {
                        credentialVault.write(name, value)
                        true
                    }
                }
                "delete" -> runAsync(result, "CREDENTIAL_VAULT") {
                    credentialVault.delete(name)
                    true
                }
                else -> result.notImplemented()
            }
        }

        EventChannel(messenger, EVENT_CHANNEL).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) { eventSink = events }
                override fun onCancel(arguments: Any?) { eventSink = null }
            }
        )

        EventChannel(messenger, SHARE_CHANNEL).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    shareSink = events
                    val pending = pendingShare
                    if (pending != null && events != null) {
                        pendingShare = null
                        events.success(pending)
                    }
                }
                override fun onCancel(arguments: Any?) { shareSink = null }
            }
        )

        EventChannel(messenger, HEADSET_ROUTE_CHANNEL).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    headsetRouteBridge.listener = { event -> events?.success(event) }
                    headsetRouteBridge.register()
                }
                override fun onCancel(arguments: Any?) {
                    headsetRouteBridge.listener = null
                    headsetRouteBridge.unregister()
                }
            }
        )

        EventChannel(messenger, SHORTCUT_CHANNEL).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    shortcutSink = events
                    val pending = pendingShortcut
                    if (pending != null && events != null) {
                        pendingShortcut = null
                        events.success(pending)
                    }
                }
                override fun onCancel(arguments: Any?) { shortcutSink = null }
            }
        )

        EventChannel(messenger, pcmEventChannel).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    pcmEventSink = events
                    pcmRecorderBridge.amplitudeListener = { amp ->
                        mainHandler.post { pcmEventSink?.success(amp) }
                    }
                }
                override fun onCancel(arguments: Any?) {
                    pcmRecorderBridge.amplitudeListener = null
                    pcmEventSink = null
                }
            }
        )

        MethodChannel(messenger, "com.sovereign.tagger/biometric").setMethodCallHandler { call, result ->
            when (call.method) {
                "canAuthenticate" -> result.success(canAuthenticateVault())
                "authenticate" -> authenticateVault(call.argument<String>("reason") ?: "UNLOCK SOVEREIGN VAULT", result)
                else -> result.notImplemented()
            }
        }
        MethodChannel(messenger, PCLOUD_AUTH_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "takePendingRedirect" -> {
                    val redirect = pendingAuthRedirect
                    pendingAuthRedirect = null
                    result.success(redirect)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(messenger, YTDLP_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "searchMedia" -> {
                    val query = call.argument<String>("query") ?: ""
                    val source = call.argument<String>("source") ?: "youtube"
                    val cookiefile = call.argument<String>("cookiefile")
                    val jobId = call.argument<String>("jobId") ?: java.util.UUID.randomUUID().toString()
                    runAsync(result, "PYTHON_ERROR") { ytBridgeModule.callAttr("search_media", query, source, 15, cookiefile, jobId).toString() }
                }
                "getFormats" -> {
                    val url = call.argument<String>("url")
                    val cookiefile = call.argument<String>("cookiefile")
                    val jobId = call.argument<String>("jobId") ?: java.util.UUID.randomUUID().toString()
                    runAsync(result, "PYTHON_ERROR") { ytBridgeModule.callAttr("get_available_formats", url, cookiefile, jobId).toString() }
                }
                "identifyUrl" -> {
                    val url = call.argument<String>("url") ?: ""
                    runAsync(result, "PYTHON_ERROR") { ytBridgeModule.callAttr("identify_url", url).toString() }
                }
                "getCapabilities" -> {
                    runAsync(result, "PYTHON_ERROR") { ytBridgeModule.callAttr("capabilities").toString() }
                }
                "cancelDownload" -> {
                    val jobId = call.argument<String>("jobId") ?: "default"
                    runAsync(result, "CANCEL_ERROR") { ytBridgeModule.callAttr("cancel", jobId).toString() }
                }
                "cancelJob" -> {
                    val jobId = call.argument<String>("jobId") ?: "default"
                    runAsync(result, "CANCEL_ERROR") { ytBridgeModule.callAttr("cancel", jobId).toString() }
                }
                "fetchThumbnail" -> {
                    val url = call.argument<String>("url") ?: ""
                    val outPath = call.argument<String>("outPath") ?: ""
                    runAsync(result, "THUMB_ERROR") { ytBridgeModule.callAttr("fetch_thumbnail", url, outPath).toString() }
                }
                "updateCore" -> runAsync(result, "UPDATE_ERROR") { CoreUpdaterBridge.execute(this, ytUpdaterModule, false) }
                "getUpdaterStatus" -> runAsync(result, "UPDATE_ERROR") { CoreUpdaterBridge.status(this, ytUpdaterModule) }
                "runDoctor" -> {
                    val errorLog = call.argument<String>("errorLog") ?: ""
                    runAsync(result, "DOCTOR_ERROR") { doctorPythonModule.callAttr("diagnose", errorLog).toString() }
                }
                "downloadMedia" -> {
                    val url = call.argument<String>("url")
                    val jobId = call.argument<String>("jobId") ?: "default"
                    val optionsJson = call.argument<String>("optionsJson") ?: "{}"
                    val outDir = context.getExternalFilesDir(null)?.absolutePath ?: context.cacheDir.absolutePath
                    val progressCallback = object {
                        fun invoke(jsonStr: String) {
                            mainHandler.post { eventSink?.success(jsonStr) }
                        }
                    }
                    runAsync(result, "DOWNLOAD_ERROR") { ytBridgeModule.callAttr("download", url, optionsJson, jobId, outDir, progressCallback).toString() }
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(messenger, ID3_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "writeTags" -> {
                    val filePath = call.argument<String>("filePath") ?: ""
                    val metadata = call.argument<Map<String, String>>("metadata") ?: emptyMap()
                    runAsync(result, "TAG_ERROR") { Id3Tagger.writeTags(filePath, metadata) }
                }
                "readTags" -> {
                    val filePath = call.argument<String>("filePath") ?: ""
                    val skipArtwork = call.argument<Boolean>("skipArtwork") ?: false
                    runAsync(result, "TAG_ERROR") { Id3Tagger.readTags(filePath, skipArtwork) }
                }
                "setDefaultId3v2Version" -> {
                    val version = call.argument<Int>("version") ?: 3
                    Id3Tagger.setDefaultId3v2Version(version)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

        // EXIF read/write bridge (native_exif port, MIT) — the handler owns
        // its session map, so MainActivity only routes the channel to it.
        // Runs on the platform thread, as upstream does.
        MethodChannel(messenger, EXIF_CHANNEL).setMethodCallHandler { call, result ->
            nativeExifBridge.onMethodCall(call, result)
        }

        MethodChannel(messenger, ACRCLOUD_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "initialize" -> {
                    val host = call.argument<String>("host") ?: ""
                    val accessKey = call.argument<String>("accessKey") ?: ""
                    val accessSecret = call.argument<String>("accessSecret") ?: ""
                    AcrCloudBridge.initialize(host, accessKey, accessSecret)
                    result.success(true)
                }
                "identify" -> {
                    val filePath = call.argument<String>("filePath") ?: ""
                    runAsync(result, "ACR_ERROR") { AcrCloudBridge.identify(filePath) }
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(messenger, SPIDER_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "scrape" -> {
                    val artist = call.argument<String>("artist") ?: ""
                    val title = call.argument<String>("title") ?: ""
                    val geniusKey = call.argument<String>("geniusKey") ?: ""
                    val album = call.argument<String>("album") ?: ""
                    val durationMs = call.argument<Number>("durationMs")?.toInt() ?: 0
                    runAsync(result, "SPIDER_ERROR") { spiderPythonModule.callAttr("scrape_metadata", artist, title, geniusKey, durationMs, album).toString() }
                }
                "fetchLyrics" -> {
                    val artist = call.argument<String>("artist") ?: ""
                    val title = call.argument<String>("title") ?: ""
                    val album = call.argument<String>("album") ?: ""
                    val durationMs = call.argument<Number>("durationMs")?.toInt() ?: 0
                    runAsync(result, "SPIDER_ERROR") { spiderPythonModule.callAttr("fetch_lyrics", artist, title, album, durationMs).toString() }
                }
                "fetchArtwork" -> {
                    val url = call.argument<String>("url") ?: ""
                    runAsync(result, "SPIDER_ERROR") { spiderPythonModule.callAttr("fetch_artwork", url).toString() }
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(messenger, STORAGE_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "addToMediaStore" -> {
                    val filePath = call.argument<String>("filePath") ?: ""
                    val title = call.argument<String>("title") ?: "Sovereign_Audio"
                    runAsync(result, "STORAGE_ERROR") { storageBridge.addToMediaStore(filePath, title)["uri"] }
                }
                "exportToLibrary" -> {
                    val filePath = call.argument<String>("filePath") ?: ""
                    val title = call.argument<String>("title") ?: "Sovereign_Audio"
                    runAsync(result, "STORAGE_ERROR") { storageBridge.addToMediaStore(filePath, title) }
                }
                "queryAudio" -> runAsync(result, "STORAGE_ERROR") { storageBridge.queryAudio() }
                "loadArtwork" -> {
                    val uri = call.argument<String>("uri") ?: ""
                    val size = call.argument<Int>("size") ?: 256
                    runAsync(result, "STORAGE_ERROR") { storageBridge.loadArtwork(uri, size) }
                }
                "queryPhotos" -> runAsync(result, "STORAGE_ERROR") { storageBridge.queryPhotos(call.argument<Int>("limit"), call.argument<Int>("offset") ?: 0) }
                "loadPhotoThumbnail" -> {
                    val uri = call.argument<String>("uri") ?: ""
                    val size = call.argument<Int>("size") ?: 256
                    runAsync(result, "STORAGE_ERROR") { storageBridge.loadPhotoThumbnail(uri, size) }
                }
                "loadPhoto" -> {
                    val uri = call.argument<String>("uri") ?: ""
                    val maxSize = call.argument<Int>("maxSize") ?: 2048
                    runAsync(result, "STORAGE_ERROR") { storageBridge.loadPhoto(uri, maxSize) }
                }
                "exportPhotoToPictures" -> {
                    val uri = call.argument<String>("uri") ?: ""
                    val displayName = call.argument<String>("displayName")
                    runAsync(result, "STORAGE_ERROR") { storageBridge.exportPhotoToPictures(uri, displayName) }
                }
                "exportPhotoFileToPictures" -> {
                    val filePath = call.argument<String>("filePath") ?: ""
                    val displayName = call.argument<String>("displayName")
                    runAsync(result, "STORAGE_ERROR") { storageBridge.exportPhotoFileToPictures(filePath, displayName) }
                }
                "photoOrientation" -> {
                    val uri = call.argument<String>("uri") ?: ""
                    runAsync(result, "STORAGE_ERROR") { storageBridge.photoOrientation(uri) }
                }
                "sharePhoto" -> {
                    val uri = call.argument<String>("uri") ?: ""
                    val mime = call.argument<String>("mimeType") ?: "image/jpeg"
                    try {
                        val intent = Intent(Intent.ACTION_SEND).apply {
                            type = mime
                            putExtra(Intent.EXTRA_STREAM, Uri.parse(uri))
                            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                        }
                        startActivity(Intent.createChooser(intent, "Share photo"))
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("SHARE_ERROR", e.message, null)
                    }
                }
                "resolveMediaUri" -> {
                    val identifier = call.argument<String>("identifier")
                    val path = call.argument<String>("path")
                    runAsync(result, "STORAGE_ERROR") { storageBridge.resolveMediaUri(identifier, path) }
                }
                "requestWriteAccess" -> {
                    val uris = call.argument<List<String>>("uris") ?: emptyList()
                    requestWriteAccess(uris, result)
                }
                "requestDelete" -> {
                    val uris = call.argument<List<String>>("uris") ?: emptyList()
                    requestDelete(uris, result)
                }
                "overwriteMedia" -> {
                    val uri = call.argument<String>("uri") ?: ""
                    val srcPath = call.argument<String>("srcPath") ?: ""
                    val newName = call.argument<String>("displayName")
                    runAsync(result, "STORAGE_ERROR") { storageBridge.overwriteMedia(uri, srcPath, newName) }
                }
                "sdkInt" -> result.success(Build.VERSION.SDK_INT)
                "encryptConfig" -> {
                    val data = call.argument<String>("data") ?: ""
                    val passphrase = call.argument<String>("passphrase")
                    runAsync(result, "STORAGE_ERROR") { storageBridge.encryptConfig(data, passphrase) }
                }
                "decryptConfig" -> {
                    val data = call.argument<String>("data") ?: ""
                    val passphrase = call.argument<String>("passphrase")
                    runAsync(result, "STORAGE_ERROR") { storageBridge.decryptConfig(data, passphrase) }
                }
                "recoverPendingOverwrites" -> {
                    runAsync(result, "STORAGE_ERROR") { storageBridge.recoverPendingOverwrites() }
                }
                "restorePendingOverwrite" -> {
                    val backupPath = call.argument<String>("backupPath") ?: ""
                    runAsync(result, "STORAGE_ERROR") { storageBridge.restorePendingOverwrite(backupPath) }
                }
                "discardPendingOverwrite" -> {
                    val backupPath = call.argument<String>("backupPath") ?: ""
                    runAsync(result, "STORAGE_ERROR") { storageBridge.discardPendingOverwrite(backupPath) }
                }
                "runNativeSecuritySelfTest" -> {
                    runAsync(result, "STORAGE_ERROR") { storageBridge.runNativeSecuritySelfTest() }
                }
                "exportConfig" -> {
                    val data = call.argument<String>("data") ?: ""
                    runAsync(result, "STORAGE_ERROR") { storageBridge.exportConfig(data) }
                }
                "getFreeSpaceBytes" -> {
                    val path = call.argument<String>("path") ?: "external"
                    runAsync(result, "STORAGE_ERROR") { storageBridge.getFreeSpaceBytes(path) }
                }
                "autoImportConfig" -> runAsync(result, "STORAGE_ERROR") { storageBridge.autoImportConfig() }
                "exportTextToDownloads" -> {
                    val fileName = call.argument<String>("fileName") ?: "sovereign_report.txt"
                    val mimeType = call.argument<String>("mimeType") ?: "text/plain"
                    val data = call.argument<String>("data") ?: ""
                    runAsync(result, "STORAGE_ERROR") { storageBridge.exportTextToDownloads(fileName, mimeType, data) }
                }
                "getTempDirectory" -> { result.success(storageBridge.getTempDirectory()) }
                "getAppDocDir" -> { result.success(context.filesDir.absolutePath) }
                "getDocumentsDir" -> { result.success(context.getDir("flutter", Context.MODE_PRIVATE).absolutePath) }
                "getBuildProvenance" -> {
                    result.success(
                        mapOf(
                            "sourceSha" to BuildConfig.SOURCE_SHA,
                            "sourceDirty" to BuildConfig.SOURCE_DIRTY,
                            "versionCode" to BuildConfig.VERSION_CODE,
                            "versionName" to BuildConfig.VERSION_NAME,
                            "buildAbis" to BuildConfig.BUILD_ABIS,
                            "builtAtUtc" to BuildConfig.BUILD_TIME_UTC,
                        )
                    )
                }
                "openUrl" -> {
                    val url = call.argument<String>("url") ?: ""
                    try {
                        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url))
                        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("URL_ERROR", e.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(messenger, WIDGET_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "update" -> {
                    val title = call.argument<String>("title") ?: ""
                    val artist = call.argument<String>("artist") ?: ""
                    val playing = call.argument<Boolean>("playing") ?: false
                    SovereignWidgetProvider.pushState(this, title, artist, playing)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(messenger, SFX_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "load" -> {
                    val sounds = call.argument<Map<String, String>>("sounds") ?: emptyMap()
                    val engine = sfxEngine ?: SfxEngine().also { sfxEngine = it }
                    sounds.forEach { (name, path) -> engine.load(name, path) }
                    result.success(true)
                }
                "play" -> {
                    val name = call.argument<String>("name") ?: ""
                    val volume = (call.argument<Double>("volume") ?: 1.0).toFloat()
                    val rate = (call.argument<Double>("rate") ?: 1.0).toFloat()
                    result.success(sfxEngine?.play(name, volume, rate) ?: false)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(messenger, pcmRecorderChannel).setMethodCallHandler { call, result ->
            when (call.method) {
                "hasPermission" -> result.success(pcmRecorderBridge.hasPermission())
                "isRecording" -> result.success(pcmRecorderBridge.isRecordingNow())
                "startRecording" -> {
                    val path = call.argument<String>("path") ?: ""
                    val sampleRate = call.argument<Int>("sampleRate") ?: 16000
                    val channels = call.argument<Int>("channels") ?: 1
                    runAsync(result, "PCM_ERROR") { pcmRecorderBridge.startRecording(path, sampleRate, channels) }
                }
                "stopRecording" -> {
                    runAsync(result, "PCM_ERROR") { pcmRecorderBridge.stopRecording() }
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(messenger, WHISTLE_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "isSupported" -> result.success(whistleBridge.isSupported())
                "isReady" -> result.success(whistleBridge.isReady())
                "loadModel" -> {
                    val path = call.argument<String>("path") ?: ""
                    whistleBridge.loadModel(path) { ok, err ->
                        mainHandler.post {
                            if (ok) result.success(true)
                            else result.error("WHISTLE_LOAD_ERROR", err ?: "Failed to load model", null)
                        }
                    }
                }
                "transcribe" -> {
                    val wavPath = call.argument<String>("wavPath") ?: ""
                    val language = call.argument<String>("language")
                    val keywords = call.argument<String>("keywords")
                    val wordTimestamps = call.argument<Boolean>("wordTimestamps") ?: false
                    whistleBridge.transcribeWav(wavPath, language, keywords, wordTimestamps) { text, err ->
                        mainHandler.post {
                            if (text != null) result.success(text)
                            else result.error("WHISTLE_TRANSCRIBE_ERROR", err ?: "Transcription failed", null)
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(messenger, EMBEDDINGS_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "isAvailable" -> result.success(embeddingBridge.isAvailable())
                "status" -> result.success(embeddingBridge.getStatus())
                "loadModel" -> {
                    val modelPath = call.argument<String>("modelPath")
                    val tokenizerPath = call.argument<String>("tokenizerPath")
                    embeddingBridge.loadModel(modelPath, tokenizerPath) { status, err ->
                        mainHandler.post {
                            if (status != null) result.success(status)
                            else result.error("EMBEDDING_LOAD_ERROR", err ?: "Failed to load EmbeddingGemma", null)
                        }
                    }
                }
                "unloadModel" -> {
                    embeddingBridge.unloadModel { ok ->
                        mainHandler.post { result.success(ok) }
                    }
                }
                "selfTest" -> {
                    embeddingBridge.runSelfTest { report, err ->
                        mainHandler.post {
                            if (report != null) result.success(report)
                            else result.error("EMBEDDING_SELFTEST_ERROR", err ?: "EmbeddingGemma self-test failed", null)
                        }
                    }
                }
                "embedText" -> {
                    val text = call.argument<String>("text") ?: ""
                    val dims = call.argument<Int>("dims") ?: 256
                    val task = call.argument<String>("task") ?: "query"
                    val title = call.argument<String>("title")
                    embeddingBridge.embedText(text, dims, task, title) { vec, err ->
                        mainHandler.post {
                            if (vec != null) result.success(vec)
                            else result.error("EMBEDDING_INFER_ERROR", err ?: "Embedding inference failed", null)
                        }
                    }
                }
                "embedBatch" -> {
                    val texts = call.argument<List<String>>("texts") ?: emptyList()
                    val titles = call.argument<List<String>>("titles")
                    val dims = call.argument<Int>("dims") ?: 256
                    val task = call.argument<String>("task") ?: "document"
                    embeddingBridge.embedBatch(texts, titles, dims, task) { vecs, err ->
                        mainHandler.post {
                            if (vecs != null) result.success(vecs)
                            else result.error("EMBEDDING_BATCH_ERROR", err ?: "Batch embedding failed", null)
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(messenger, AUDIO_FX_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "attachSession" -> {
                    val sessionId = call.argument<Int>("sessionId") ?: 0
                    if (sessionId <= 0) {
                        result.success(independentEq.describe())
                        return@setMethodCallHandler
                    }
                    if (hwAudioSessionId != sessionId) {
                        try { hwLoudness?.release() } catch (_: Throwable) {}
                        hwLoudness = try { LoudnessEnhancer(sessionId) } catch (error: Throwable) {
                            Log.w("MainActivity", "ReplayGain loudness enhancer unavailable", error)
                            null
                        }
                        hwAudioSessionId = sessionId
                    }
                    try {
                        val response = independentEq.attach(sessionId)
                        Log.i("MainActivity", "SOVEREIGN EQ BACKEND: " + response["engine"] +
                                " bands=" + (response["bands"] as? List<*>)?.size)
                        result.success(response)
                    } catch (error: Throwable) {
                        Log.w("MainActivity", "AudioFX attachSession failed", error)
                        result.success(independentEq.describe())
                    }
                }
                "applyEq" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    val gainsDb = call.argument<List<Double>>("gainsDb") ?: emptyList()
                    val applied = independentEq.apply(enabled, gainsDb)
                    if (!applied) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    val readback = independentEq.readEq()
                    val channelsMatch = readback["channelsMatch"] == true
                    Log.i(
                        "SovereignEq15",
                        "EQ readback engine=" + readback["engine"] +
                            " enabled=" + readback["enabled"] +
                            " channelsMatch=" + channelsMatch +
                            " ch0=" + (readback["channel0GainsDb"] as? List<*>) +
                            " ch1=" + (readback["channel1GainsDb"] as? List<*>),
                    )
                    result.success(channelsMatch)
                }
                "readEq" -> result.success(independentEq.readEq())
                "saveEqPreset" -> {
                    val gains = call.argument<List<Double>>("gainsDb") ?: emptyList()
                    if (gains.size != 15) {
                        result.error("EQ_PRESET", "Expected 15 gains", null)
                        return@setMethodCallHandler
                    }
                    val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                    val editor = prefs.edit()
                    for (i in gains.indices) {
                        editor.putFloat("flutter.eq15_band_$i", gains[i].toFloat())
                    }
                    editor.apply()
                    result.success(true)
                }
                "applyLoudness" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    val boostDb = call.argument<Double>("boostDb") ?: 0.0
                    try {
                        val le = hwLoudness
                        if (le != null) {
                            if (enabled && boostDb > 0.05) {
                                le.setTargetGain((boostDb * 100.0).roundToInt())
                                le.enabled = true
                            } else {
                                le.enabled = false
                            }
                        }
                        result.success(true)
                    } catch (t: Throwable) {
                        Log.w("MainActivity", "AudioFX applyLoudness failed: $t")
                        result.success(false)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun finishGrant(granted: Boolean) {
        val r = pendingGrantResult
        pendingGrantResult = null
        recoverableQueue.clear()
        r?.success(granted)
    }

    private fun requestWriteAccess(uris: List<String>, result: MethodChannel.Result) {
        if (pendingGrantResult != null) {
            result.error("BUSY", "Another permission request is active", null)
            return
        }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            result.success(true)
            return
        }
        val needed = storageBridge.urisNeedingWriteGrant(uris)
        if (needed.isEmpty()) {
            result.success(true)
            return
        }
        pendingGrantResult = result
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                val pending = MediaStore.createWriteRequest(contentResolver, needed)
                startIntentSenderForResult(pending.intentSender, REQ_WRITE, null, 0, 0, 0)
            } else {
                recoverableDeleting = false
                recoverableQueue.clear()
                recoverableQueue.addAll(needed)
                advanceRecoverable()
            }
        } catch (e: Exception) {
            pendingGrantResult = null
            result.error("GRANT_ERROR", e.message, null)
        }
    }

    private fun requestDelete(uris: List<String>, result: MethodChannel.Result) {
        if (pendingGrantResult != null) {
            result.error("BUSY", "Another permission request is active", null)
            return
        }
        val parsed = uris.map { Uri.parse(it) }
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                pendingGrantResult = result
                val pending = MediaStore.createDeleteRequest(contentResolver, parsed)
                startIntentSenderForResult(pending.intentSender, REQ_DELETE, null, 0, 0, 0)
            } else if (Build.VERSION.SDK_INT == Build.VERSION_CODES.Q) {
                pendingGrantResult = result
                recoverableDeleting = true
                recoverableQueue.clear()
                recoverableQueue.addAll(parsed)
                advanceRecoverable()
            } else {
                result.success(uris.all { storageBridge.deleteDirect(it) })
            }
        } catch (e: Exception) {
            pendingGrantResult = null
            result.error("DELETE_ERROR", e.message, null)
        }
    }

    private fun advanceRecoverable() {
        while (recoverableQueue.isNotEmpty()) {
            val uri = recoverableQueue.first()
            try {
                if (recoverableDeleting) {
                    contentResolver.delete(uri, null, null)
                } else {
                    contentResolver.openFileDescriptor(uri, "rw")?.close()
                }
                recoverableQueue.removeFirst()
            } catch (e: Exception) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q && e is RecoverableSecurityException) {
                    try {
                        startIntentSenderForResult(e.userAction.actionIntent.intentSender, if (recoverableDeleting) REQ_RECOVERABLE_DELETE else REQ_RECOVERABLE_WRITE, null, 0, 0, 0)
                    } catch (_: Exception) {
                        finishGrant(false)
                    }
                    return
                }
                finishGrant(false)
                return
            }
        }
        finishGrant(true)
    }

    private fun canAuthenticateVault(): Boolean {
        val keyguard = getSystemService(android.app.KeyguardManager::class.java)
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            getSystemService(android.hardware.biometrics.BiometricManager::class.java)
                ?.canAuthenticate(
                    android.hardware.biometrics.BiometricManager.Authenticators.BIOMETRIC_STRONG or
                        android.hardware.biometrics.BiometricManager.Authenticators.DEVICE_CREDENTIAL
                ) == android.hardware.biometrics.BiometricManager.BIOMETRIC_SUCCESS
        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            getSystemService(android.hardware.biometrics.BiometricManager::class.java)
                ?.canAuthenticate() == android.hardware.biometrics.BiometricManager.BIOMETRIC_SUCCESS ||
                keyguard?.isDeviceSecure == true
        } else {
            keyguard?.isDeviceSecure == true
        }
    }

    private fun authenticateVault(reason: String, result: MethodChannel.Result) {
        if (biometricResult != null) {
            result.error("BUSY", "A vault prompt is already showing", null)
            return
        }
        biometricResult = result
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val builder = android.hardware.biometrics.BiometricPrompt.Builder(this).setTitle(reason)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                builder.setAllowedAuthenticators(
                    android.hardware.biometrics.BiometricManager.Authenticators.BIOMETRIC_STRONG or
                        android.hardware.biometrics.BiometricManager.Authenticators.DEVICE_CREDENTIAL
                )
            } else {
                builder.setNegativeButton("CANCEL", mainExecutor) { _, _ -> finishBiometric(false) }
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) builder.setDeviceCredentialAllowed(true)
            }
            try {
                builder.build().authenticate(
                    CancellationSignal(),
                    mainExecutor,
                    object : android.hardware.biometrics.BiometricPrompt.AuthenticationCallback() {
                        override fun onAuthenticationSucceeded(authResult: android.hardware.biometrics.BiometricPrompt.AuthenticationResult?) {
                            finishBiometric(true)
                        }

                        override fun onAuthenticationError(errorCode: Int, errString: CharSequence?) {
                            finishBiometric(false)
                        }
                    },
                )
            } catch (_: Exception) {
                finishBiometric(false)
            }
        } else {
            val intent = getSystemService(android.app.KeyguardManager::class.java)?.createConfirmDeviceCredentialIntent(reason, null)
            if (intent == null) finishBiometric(false) else startActivityForResult(intent, REQ_BIOMETRIC)
        }
    }

    private fun finishBiometric(authenticated: Boolean) {
        biometricResult?.success(authenticated)
        biometricResult = null
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        when (requestCode) {
            REQ_BIOMETRIC -> finishBiometric(resultCode == Activity.RESULT_OK)
            REQ_WRITE, REQ_DELETE -> finishGrant(resultCode == Activity.RESULT_OK)
            REQ_RECOVERABLE_WRITE, REQ_RECOVERABLE_DELETE -> {
                if (resultCode == Activity.RESULT_OK) advanceRecoverable() else finishGrant(false)
            }
            else -> super.onActivityResult(requestCode, resultCode, data)
        }
    }
}
