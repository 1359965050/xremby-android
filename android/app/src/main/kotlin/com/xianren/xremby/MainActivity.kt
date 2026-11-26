package com.xianren.xremby

import android.app.PictureInPictureParams
import android.content.Context
import android.content.res.Configuration
import android.net.ConnectivityManager
import android.net.LinkProperties
import android.net.Network
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.util.Rational
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity: AudioServiceActivity() {
    private val PIP_CHANNEL_NAME = "com.xianren.xremby/pip"
    private val NETWORK_CHANNEL_NAME = "com.xianren.xremby/network"
    private var pipChannel: MethodChannel? = null
    private var networkChannel: EventChannel? = null
    private var networkEventSink: EventChannel.EventSink? = null
    private var networkCallback: ConnectivityManager.NetworkCallback? = null
    private val mainHandler = Handler(Looper.getMainLooper())
    private val networkLock = Any()
    private var lastNetworkHandle: Long? = null
    private var lastLinkSignature: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        pipChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PIP_CHANNEL_NAME)
        pipChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "isPipSupported" -> {
                    result.success(Build.VERSION.SDK_INT >= Build.VERSION_CODES.N)
                }
                "enterPip" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        val aspectRatio = call.argument<Double>("aspectRatio") ?: (16.0 / 9.0)
                        
                        // 纵横比限制在 [0.41, 2.39] 之间以防崩溃
                        val safeRatio = aspectRatio.coerceIn(0.41, 2.39)
                        val rational = Rational((safeRatio * 1000).toInt(), 1000)
                        
                        val params = PictureInPictureParams.Builder()
                            .setAspectRatio(rational)
                            .build()
                        result.success(enterPictureInPictureMode(params))
                    } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                        @Suppress("DEPRECATION")
                        result.success(enterPictureInPictureMode())
                    } else {
                        result.success(false)
                    }
                }
                "isPipActive" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                        result.success(isInPictureInPictureMode)
                    } else {
                        result.success(false)
                    }
                }
                else -> {
                    result.notImplemented()
                }
            }
        }

        networkChannel = EventChannel(flutterEngine.dartExecutor.binaryMessenger, NETWORK_CHANNEL_NAME)
        networkChannel?.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                networkEventSink = events
                registerDefaultNetworkWatcher()
            }

            override fun onCancel(arguments: Any?) {
                unregisterDefaultNetworkWatcher()
                networkEventSink = null
            }
        })
    }

    private fun buildLinkSignature(linkProperties: LinkProperties?): String? {
        if (linkProperties == null) return null
        val addrs = linkProperties.linkAddresses.map { it.toString() }.sorted().joinToString(",")
        return "${linkProperties.interfaceName}:$addrs"
    }

    private fun registerDefaultNetworkWatcher() {
        unregisterDefaultNetworkWatcher()
        val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager ?: return

        synchronized(networkLock) {
            val active = cm.activeNetwork
            lastNetworkHandle = active?.networkHandle
            lastLinkSignature = active?.let { buildLinkSignature(cm.getLinkProperties(it)) }
        }

        val callback = object : ConnectivityManager.NetworkCallback() {
            override fun onAvailable(network: Network) {
                val handle = network.networkHandle
                val shouldEmit: Boolean
                synchronized(networkLock) {
                    shouldEmit = lastNetworkHandle != handle
                    if (shouldEmit) {
                        lastNetworkHandle = handle
                        lastLinkSignature = buildLinkSignature(cm.getLinkProperties(network))
                    }
                }
                if (shouldEmit) {
                    mainHandler.post {
                        networkEventSink?.success(
                            mapOf(
                                "type" to "available",
                                "networkHandle" to handle,
                                "connected" to true,
                            ),
                        )
                    }
                }
            }

            override fun onLinkPropertiesChanged(network: Network, linkProperties: LinkProperties) {
                val handle = network.networkHandle
                val newSig = buildLinkSignature(linkProperties)
                val shouldEmit: Boolean
                synchronized(networkLock) {
                    if (lastNetworkHandle != handle) {
                        shouldEmit = false
                    } else if (lastLinkSignature != null && newSig != null && newSig != lastLinkSignature) {
                        lastLinkSignature = newSig
                        shouldEmit = true
                    } else {
                        if (lastLinkSignature == null) {
                            lastLinkSignature = newSig
                        }
                        shouldEmit = false
                    }
                }
                if (shouldEmit) {
                    mainHandler.post {
                        networkEventSink?.success(
                            mapOf(
                                "type" to "link_changed",
                                "networkHandle" to handle,
                                "connected" to true,
                            ),
                        )
                    }
                }
            }

            override fun onLost(network: Network) {
                val handle = network.networkHandle
                val shouldEmit: Boolean
                synchronized(networkLock) {
                    val activeHandle = cm.activeNetwork?.networkHandle
                    // 仅当丢失的是当前默认网络且暂无替代默认网络时才上报断开
                    shouldEmit = lastNetworkHandle == handle && (activeHandle == null || activeHandle == handle)
                    if (shouldEmit) {
                        lastNetworkHandle = null
                        lastLinkSignature = null
                    }
                }
                if (shouldEmit) {
                    mainHandler.post {
                        networkEventSink?.success(
                            mapOf(
                                "type" to "lost",
                                "networkHandle" to handle,
                                "connected" to false,
                            ),
                        )
                    }
                }
            }
        }

        try {
            cm.registerDefaultNetworkCallback(callback)
            networkCallback = callback
        } catch (e: Exception) {
            Log.w("NetworkWatcher", "Failed to register default network callback: ${e.message}")
        }
    }

    private fun unregisterDefaultNetworkWatcher() {
        val callback = networkCallback ?: return
        networkCallback = null
        val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager ?: return
        try {
            cm.unregisterNetworkCallback(callback)
        } catch (_: Exception) {
        }
    }

    override fun onDestroy() {
        unregisterDefaultNetworkWatcher()
        networkEventSink = null
        super.onDestroy()
    }

    override fun onPictureInPictureModeChanged(isInPictureInPictureMode: Boolean, newConfig: Configuration) {
        super.onPictureInPictureModeChanged(isInPictureInPictureMode, newConfig)
        Log.d("PipService", "onPictureInPictureModeChanged: $isInPictureInPictureMode")
        pipChannel?.invokeMethod("onPipModeChanged", isInPictureInPictureMode)
    }
}
