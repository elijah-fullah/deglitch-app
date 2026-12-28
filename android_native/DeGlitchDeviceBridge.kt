package com.deglitch.device

import android.Manifest
import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.net.Uri
import android.net.VpnService
import android.os.Handler
import android.os.Looper
import android.os.ParcelFileDescriptor
import android.provider.Settings
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry
import java.io.ByteArrayOutputStream
import java.util.concurrent.Executors

/** Android features the DēGlitch Dart code needs: kill switch, split tunneling list, settings pages, export. */
class DeGlitchDeviceBridge : FlutterPlugin, ActivityAware, MethodChannel.MethodCallHandler,
    PluginRegistry.ActivityResultListener, PluginRegistry.RequestPermissionsResultListener {

    private lateinit var context: Context
    private lateinit var channel: MethodChannel
    private var binding: ActivityPluginBinding? = null
    private var pendingMic: MethodChannel.Result? = null
    private lateinit var voice: DeGlitchVoice
    private var pendingSave: Pair<String, MethodChannel.Result>? = null
    private val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())

    override fun onAttachedToEngine(b: FlutterPlugin.FlutterPluginBinding) {
        context = b.applicationContext
        channel = MethodChannel(b.binaryMessenger, "deglitch/device")
        channel.setMethodCallHandler(this)
        voice = DeGlitchVoice(context) { event -> channel.invokeMethod("voice", event) }
    }

    override fun onDetachedFromEngine(b: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
        voice.dispose()
        worker.shutdown()
    }

    override fun onAttachedToActivity(b: ActivityPluginBinding) {
        binding = b; b.addActivityResultListener(this); b.addRequestPermissionsResultListener(this)
    }
    override fun onDetachedFromActivity() {
        binding?.removeActivityResultListener(this); binding?.removeRequestPermissionsResultListener(this); binding = null
        voice.cancel()
        pendingMic?.success(false); pendingMic = null
    }
    override fun onReattachedToActivityForConfigChanges(b: ActivityPluginBinding) = onAttachedToActivity(b)
    override fun onDetachedFromActivityForConfigChanges() = onDetachedFromActivity()

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "startBlocking" -> DeGlitchBlockService.start(context, call.argument<List<String>>("excluded") ?: emptyList()) { ok ->
                main.post { result.success(ok) }
            }
            "stopBlocking" -> { DeGlitchBlockService.stop(); result.success(true) }
            "isBlocking" -> result.success(DeGlitchBlockService.active)
            "openVpnSettings" -> result.success(open(Intent(Settings.ACTION_VPN_SETTINGS)))
            "openAppSettings" -> result.success(
                open(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", context.packageName, null))))
            "permissions" -> result.success(permissions())
            "installedApps" -> worker.execute {
                try { val apps = installedApps(); main.post { result.success(apps) } }
                catch (e: Exception) { main.post { result.error("apps", e.message, null) } }
            }
            "voiceAvailable" -> result.success(voice.available())
            "micPermission" -> askMicrophone(result)
            "voiceStart" -> try {
                voice.start(call.argument<String>("language") ?: "en-US", call.argument<List<String>>("hints") ?: emptyList())
                result.success(true)
            } catch (e: Exception) { result.error("voice", e.message, null) }
            "voiceCancel" -> { voice.cancel(); result.success(true) }
            "speak" -> { voice.speak(call.argument<String>("text") ?: "", call.argument<String>("language") ?: "en-US"); result.success(true) }
            "stopSpeaking" -> { voice.stopSpeaking(); result.success(true) }
            "saveTextFile" -> save(call.argument<String>("name") ?: "deglitch.json", call.argument<String>("text") ?: "", result)
            else -> result.notImplemented()
        }
    }

    private fun askMicrophone(result: MethodChannel.Result) {
        if (context.checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED) return result.success(true)
        val a = binding?.activity
        if (a == null || pendingMic != null) return result.success(false)
        pendingMic = result
        a.requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), MIC_REQUEST)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<String>, grantResults: IntArray): Boolean {
        if (requestCode != MIC_REQUEST) return false
        pendingMic?.success(grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED)
        pendingMic = null
        return true
    }

    private fun open(intent: Intent): Boolean = try {
        val a = binding?.activity
        if (a != null) a.startActivity(intent) else context.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        true
    } catch (_: ActivityNotFoundException) { false }

    private fun permissions(): Map<String, Any> {
        val info = context.packageManager.getPackageInfo(context.packageName, PackageManager.GET_PERMISSIONS)
        val names = info.requestedPermissions ?: emptyArray()
        val flags = info.requestedPermissionsFlags ?: IntArray(names.size)
        val granted = HashMap<String, Boolean>()
        names.forEachIndexed { i, n -> granted[n] = flags[i] and PackageInfo.REQUESTED_PERMISSION_GRANTED != 0 }
        return mapOf("vpnAllowed" to (VpnService.prepare(context) == null), "permissions" to granted)
    }

    private fun installedApps(): List<Map<String, Any>> {
        val pm = context.packageManager
        val launch = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        return pm.queryIntentActivities(launch, 0).map { it.activityInfo.packageName to it }
            .filter { it.first != context.packageName }.distinctBy { it.first }
            .map { (name, r) -> mapOf("package" to name, "label" to r.loadLabel(pm).toString(), "icon" to icon(r.loadIcon(pm))) }
            .sortedBy { (it["label"] as String).lowercase() }
    }

    private fun icon(d: android.graphics.drawable.Drawable): ByteArray {
        val size = 72
        val bmp = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        d.setBounds(0, 0, size, size); d.draw(Canvas(bmp))
        return ByteArrayOutputStream().use { bmp.compress(Bitmap.CompressFormat.PNG, 100, it); bmp.recycle(); it.toByteArray() }
    }

    private fun save(name: String, text: String, result: MethodChannel.Result) {
        val a = binding?.activity ?: return result.success(false)
        if (pendingSave != null) return result.success(false)
        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE)
            .setType("application/json").putExtra(Intent.EXTRA_TITLE, name)
        try { pendingSave = text to result; a.startActivityForResult(intent, SAVE_REQUEST) }
        catch (_: ActivityNotFoundException) { pendingSave = null; result.success(false) }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != SAVE_REQUEST) return false
        val (text, result) = pendingSave ?: return true
        pendingSave = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) { result.success(false); return true }
        worker.execute {
            val ok = try {
                context.contentResolver.openOutputStream(uri)?.use { it.write(text.toByteArray()) } != null
            } catch (_: Exception) { false }
            main.post { result.success(ok) }
        }
        return true
    }

    private companion object { const val SAVE_REQUEST = 47113; const val MIC_REQUEST = 47114 }
}

/**
 * In-app kill switch. Opens an empty VPN interface that accepts all traffic and sends none of it anywhere,
 * so nothing leaves the phone unprotected while the real tunnel is down. DēGlitch itself is exempt so it can
 * reconnect. Starting the real tunnel replaces this interface.
 */
class DeGlitchBlockService : VpnService() {
    private var tun: ParcelFileDescriptor? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val excluded = intent?.getStringArrayListExtra("excluded")
        if (excluded == null) { stopSelf(); return START_NOT_STICKY }
        current = this
        val ok = try {
            val b = Builder().setSession("DēGlitch kill switch")
                .addAddress("10.255.254.1", 32).addAddress("fd66:666:fffe::1", 128)
                .addRoute("0.0.0.0", 0).addRoute("::", 0)
                .addDisallowedApplication(packageName)
            for (p in excluded) try { b.addDisallowedApplication(p) } catch (_: PackageManager.NameNotFoundException) {}
            val next = b.establish()
            tun?.close(); tun = next
            next != null
        } catch (_: Exception) { false }
        active = ok
        val waiting = synchronized(callbacks) { callbacks.toList().also { callbacks.clear() } }
        waiting.forEach { it(ok) }
        if (!ok) stopSelf()
        return START_NOT_STICKY
    }

    override fun onRevoke() { close() }
    override fun onDestroy() { release(); super.onDestroy() }

    private fun release() {
        try { tun?.close() } catch (_: Exception) {}
        tun = null; active = false
        if (current === this) current = null
    }
    private fun close() { release(); stopSelf() }

    companion object {
        @Volatile var active = false; private set
        @Volatile private var current: DeGlitchBlockService? = null
        private val callbacks = ArrayList<(Boolean) -> Unit>()

        fun start(context: Context, excluded: List<String>, done: (Boolean) -> Unit) {
            // prepare() is null only when the user has already allowed DēGlitch to run a VPN.
            if (prepare(context) != null) return done(false)
            synchronized(callbacks) { callbacks.add(done) }
            try {
                context.startService(Intent(context, DeGlitchBlockService::class.java)
                    .putStringArrayListExtra("excluded", ArrayList(excluded)))
            } catch (_: Exception) {
                val removed = synchronized(callbacks) { callbacks.remove(done) }
                if (removed) done(false)
            }
        }
        fun stop() { current?.close() }
    }
}
