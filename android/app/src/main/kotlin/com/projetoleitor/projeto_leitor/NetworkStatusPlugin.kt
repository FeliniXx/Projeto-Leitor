package com.projetoleitor.projeto_leitor

import android.content.Context
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Queries Android [ConnectivityManager] (`projeto_leitor/network`) to report
 * whether the active network is unmetered (Wi-Fi, Ethernet, or `NET_CAPABILITY_NOT_METERED`).
 */
class NetworkStatusPlugin(
    private val context: Context,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler {

    companion object {
        const val CHANNEL = "projeto_leitor/network"
    }

    private val appContext = context.applicationContext
    private val channel = MethodChannel(messenger, CHANNEL).also {
        it.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "isUnmetered" -> result.success(isCurrentNetworkUnmetered())
            else -> result.notImplemented()
        }
    }

    private fun isCurrentNetworkUnmetered(): Boolean {
        val cm = appContext.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
            ?: return false
        val activeNetwork = cm.activeNetwork ?: return false
        val caps = cm.getNetworkCapabilities(activeNetwork) ?: return false
        return caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_METERED) ||
            caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) ||
            caps.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET)
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
    }
}
