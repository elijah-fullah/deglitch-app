package com.pedramktb.flutter_wireguard

import android.app.Activity
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.os.SystemClock
import java.net.DatagramPacket
import java.net.DatagramSocket
import java.net.InetAddress
import java.net.InetSocketAddress
import java.security.SecureRandom
import android.content.ServiceConnection
import android.net.VpnService
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import com.wireguard.android.backend.Tunnel
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.PluginRegistry.ActivityResultListener
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel.Result as MethodChannelResult
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch
import org.json.JSONObject

private const val PERMISSION_REQUEST_CODE = 10014

/**
 * Lives in the MAIN process. Implements the Pigeon-generated [WireguardHostApi]
 * by delegating to the [IWireguard] AIDL binder exported by [WireguardService]
 * (which lives in the :wireguard process and owns libwg-go.so).
 *
 * Status events are forwarded to Dart via [WireguardFlutterApi].
 */
class FlutterWireguardPlugin :
    FlutterPlugin,
    ActivityAware,
    ActivityResultListener,
    WireguardHostApi {

    private var appContext: Context? = null
    private var activity: Activity? = null
    private var activityBinding: ActivityPluginBinding? = null
    private var flutterApi: WireguardFlutterApi? = null
    private var autoConnectChannel: MethodChannel? = null

    private val scope = CoroutineScope(Dispatchers.IO + SupervisorJob())
    private val mainHandler = Handler(Looper.getMainLooper())

    @Volatile private var wireguardService: IWireguard? = null
    @Volatile private var isEngineAttached = false

    private val callback = object : IWireguardCallback.Stub() {
        override fun onTunnelStatus(
            name: String, state: String, rx: Long, tx: Long, handshake: Long
        ) {
            mainHandler.post {
                flutterApi?.onTunnelStatus(
                    TunnelStatus(
                        name = name,
                        state = state.toPigeonState(),
                        rx = rx,
                        tx = tx,
                        handshake = handshake,
                    )
                ) { /* ignore reply */ }
            }
        }
    }

    private val serviceConnection = object : ServiceConnection {
        override fun onServiceConnected(name: ComponentName, binder: IBinder) {
            val svc = IWireguard.Stub.asInterface(binder)
            try {
                svc.registerCallback(callback)
                wireguardService = svc
            } catch (_: Exception) {
                wireguardService = null
                appContext?.let { rebind(it) }
            }
        }
        override fun onServiceDisconnected(name: ComponentName) {
            wireguardService = null
            if (isEngineAttached) appContext?.let { rebind(it) }
        }
    }

    private fun rebind(ctx: Context) {
        ctx.bindService(Intent(ctx, WireguardService::class.java), serviceConnection, Context.BIND_AUTO_CREATE)
    }

    // ---- FlutterPlugin -------------------------------------------------

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        isEngineAttached = true
        appContext = binding.applicationContext
        WireguardHostApi.setUp(binding.binaryMessenger, this)
        flutterApi = WireguardFlutterApi(binding.binaryMessenger)
        autoConnectChannel = MethodChannel(binding.binaryMessenger, "deglitch/autoconnect_native").also { channel ->
            channel.setMethodCallHandler { call, result -> handleAutoConnectCall(call, result) }
        }
        rebind(binding.applicationContext)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        isEngineAttached = false
        try { wireguardService?.unregisterCallback(callback) } catch (_: Exception) {}
        try { appContext?.unbindService(serviceConnection) } catch (_: Exception) {}
        wireguardService = null
        WireguardHostApi.setUp(binding.binaryMessenger, null)
        flutterApi = null
        autoConnectChannel?.setMethodCallHandler(null)
        autoConnectChannel = null
        appContext = null
        scope.cancel(CancellationException("Plugin detached"))
    }

    // ---- ActivityAware (VPN permission) -------------------------------

    override fun onAttachedToActivity(binding: ActivityPluginBinding) = bindActivity(binding)
    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) = bindActivity(binding)
    override fun onDetachedFromActivity() = unbindActivity()
    override fun onDetachedFromActivityForConfigChanges() = unbindActivity()

    private fun bindActivity(binding: ActivityPluginBinding) {
        activityBinding = binding
        activity = binding.activity
        binding.addActivityResultListener(this)
        requestVpnPermission()
    }

    private fun unbindActivity() {
        activityBinding?.removeActivityResultListener(this)
        activityBinding = null
        activity = null
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean =
        requestCode == PERMISSION_REQUEST_CODE

    private fun requestVpnPermission() {
        val act = activity ?: return
        val intent = VpnService.prepare(act)
        if (intent != null) act.startActivityForResult(intent, PERMISSION_REQUEST_CODE)
    }

    // ---- WireguardHostApi (Pigeon) ------------------------------------

    private inline fun <T> withService(
        errorCode: String,
        crossinline callback: (kotlin.Result<T>) -> Unit,
        crossinline block: (IWireguard) -> T,
    ) {
        val svc = wireguardService
        if (svc == null) {
            callback(kotlin.Result.failure(FlutterError("NOT_CONNECTED", "WireguardService not yet bound")))
            return
        }
        scope.launch {
            try {
                val r = block(svc)
                mainHandler.post { callback(kotlin.Result.success(r)) }
            } catch (e: Exception) {
                mainHandler.post { callback(kotlin.Result.failure(FlutterError(errorCode, e.message ?: e.javaClass.simpleName))) }
            }
        }
    }

    override fun start(name: String, config: String, callback: (kotlin.Result<Unit>) -> Unit) =
        withService("START_FAILED", callback) { it.start(name, config) }

    override fun stop(name: String, callback: (kotlin.Result<Unit>) -> Unit) =
        withService("STOP_FAILED", callback) { it.stop(name) }

    override fun status(name: String, callback: (kotlin.Result<TunnelStatus>) -> Unit) =
        withService("STATUS_FAILED", callback) {
            val o = JSONObject(it.statusJson(name))
            TunnelStatus(
                name = o.getString("name"),
                state = o.getString("state").toPigeonState(),
                rx = o.getLong("rx"),
                tx = o.getLong("tx"),
                handshake = o.getLong("handshake"),
            )
        }

    override fun tunnelNames(callback: (kotlin.Result<List<String>>) -> Unit) =
        withService("TUNNELS_FAILED", callback) { it.tunnelNames().toList() }

    override fun backend(callback: (kotlin.Result<BackendInfo>) -> Unit) =
        withService("BACKEND_FAILED", callback) {
            val o = JSONObject(it.backendJson())
            BackendInfo(kind = o.getString("kind").toPigeonBackend(), detail = o.getString("detail"))
        }

    private fun handleAutoConnectCall(call: MethodCall, result: MethodChannelResult) {
        when (call.method) {
            "capabilities" -> result.success(mapOf(
                "platform" to "android",
                "underlayProbe" to true,
                "nativeBackgroundSupervisor" to false,
                "routeMode" to "ConnectivityManager.Network.bindSocket",
            ))
            "probeUnderlay" -> {
                val host = call.argument<String>("host") ?: ""
                val port = call.argument<Int>("port") ?: 51821
                val samples = call.argument<Int>("samples") ?: 10
                val timeoutMs = call.argument<Int>("timeoutMs") ?: 900
                if (host !in setOf("143.198.198.246", "144.126.237.195", "167.71.92.239") ||
                    port != 51821 || samples !in 3..20 || timeoutMs !in 100..3000) {
                    result.error("invalid_probe_arguments", "Only published DēGlitch gateways on UDP 51821 are permitted.", null)
                    return
                }
                val ctx = appContext
                if (ctx == null) {
                    result.error("plugin_detached", "WireGuard plugin is not attached.", null)
                    return
                }
                scope.launch(Dispatchers.IO) {
                    val response = try {
                        probePhysicalNetwork(ctx, host, port, samples, timeoutMs)
                    } catch (e: Exception) {
                        mapOf(
                            "host" to host, "port" to port, "attempts" to samples,
                            "responses" to 0, "rttSamplesMs" to emptyList<Double>(),
                            "routeKind" to "unknown", "platform" to "android",
                            "error" to (e.message ?: e.javaClass.simpleName),
                        )
                    }
                    mainHandler.post { result.success(response) }
                }
            }
            else -> result.notImplemented()
        }
    }

    private fun probePhysicalNetwork(
        context: Context,
        host: String,
        port: Int,
        samples: Int,
        timeoutMs: Int,
    ): Map<String, Any?> {
        val manager = context.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        val candidates = manager.allNetworks.mapNotNull { network ->
            val caps = manager.getNetworkCapabilities(network) ?: return@mapNotNull null
            if (!caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)) return@mapNotNull null
            if (caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN)) return@mapNotNull null
            val transport = when {
                caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) -> "wifi"
                caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) -> "cellular"
                caps.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET) -> "ethernet"
                else -> return@mapNotNull null
            }
            val link = manager.getLinkProperties(network)
            Triple(network, transport, link?.interfaceName ?: transport)
        }
        if (candidates.isEmpty()) {
            return mapOf(
                "host" to host, "port" to port, "attempts" to samples,
                "responses" to 0, "rttSamplesMs" to emptyList<Double>(),
                "routeKind" to "unknown", "platform" to "android",
                "error" to "No non-VPN Internet network is currently available to bind the probe socket.",
            )
        }
        val address = InetAddress.getByName(host)
        val random = SecureRandom()
        val rtts = mutableListOf<Double>()
        var lastError: String? = null
        var selectedInterface: String? = null
        var selectedTransport: String? = null
        for (index in 0 until samples) {
            var completed = false
            for ((network, transport, iface) in candidates) {
                try {
                    DatagramSocket(null).use { socket ->
                        // Binding the socket to a concrete non-VPN Network keeps
                        // it on the underlay instead of routing it back through wg0.
                        network.bindSocket(socket)
                        socket.bind(InetSocketAddress(0))
                        // Binding succeeded before any packet was sent. Keep
                        // route provenance even if the gateway does not answer.
                        selectedInterface = iface
                        selectedTransport = transport
                        socket.soTimeout = timeoutMs
                        val packet = ByteArray(20)
                        packet[0] = 0x44; packet[1] = 0x47; packet[2] = 0x50; packet[3] = 0x31
                        val nonce = ByteArray(16).also(random::nextBytes)
                        System.arraycopy(nonce, 0, packet, 4, 16)
                        val outbound = DatagramPacket(packet, packet.size, address, port)
                        val start = SystemClock.elapsedRealtimeNanos()
                        socket.send(outbound)
                        val buffer = ByteArray(64)
                        val inbound = DatagramPacket(buffer, buffer.size)
                        socket.receive(inbound)
                        val elapsed = (SystemClock.elapsedRealtimeNanos() - start) / 1_000_000.0
                        val valid = inbound.length == packet.size &&
                            inbound.address == address && inbound.port == port &&
                            packet.indices.all { inbound.data[it] == packet[it] }
                        if (valid) {
                            rtts.add(elapsed)
                            selectedInterface = iface
                            selectedTransport = transport
                            completed = true
                        }
                    }
                } catch (e: Exception) {
                    lastError = e.message ?: e.javaClass.simpleName
                }
                if (completed) break
            }
            if (index < samples - 1) Thread.sleep(120)
        }
        return mapOf(
            "host" to host,
            "port" to port,
            "attempts" to samples,
            "responses" to rtts.size,
            "rttSamplesMs" to rtts,
            "routeKind" to if (selectedInterface != null) "underlay" else "unknown",
            "platform" to "android",
            "interfaceName" to selectedInterface,
            "transport" to selectedTransport,
            "error" to if (rtts.isEmpty()) (lastError ?: "No valid echo responses received on an underlying network.") else null,
        )
    }

}

internal fun String.toPigeonState(): TunnelState = when (Tunnel.State.valueOf(this)) {
    Tunnel.State.UP -> TunnelState.UP
    Tunnel.State.DOWN -> TunnelState.DOWN
    Tunnel.State.TOGGLE -> TunnelState.TOGGLE
}

internal fun String.toPigeonBackend(): BackendKind = when (this) {
    "kernel" -> BackendKind.KERNEL
    "userspace" -> BackendKind.USERSPACE
    else -> BackendKind.UNKNOWN
}
