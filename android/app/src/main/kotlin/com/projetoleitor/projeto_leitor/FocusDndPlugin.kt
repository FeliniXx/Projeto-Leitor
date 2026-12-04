package com.projetoleitor.projeto_leitor

import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.provider.Settings
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Do-Not-Disturb bridge (channel `projeto_leitor/focus`).
 *
 * Requires `ACCESS_NOTIFICATION_POLICY` in the manifest AND the user granting
 * "Do Not Disturb access" in system settings (see [openPermissionSettings]).
 *
 * The previous interruption filter is persisted in SharedPreferences so it can
 * be restored even if the app process dies mid-focus. If the user changed DND
 * manually while focusing, we leave their choice untouched on restore.
 */
class FocusDndPlugin(
    private val context: Context,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler {

    companion object {
        const val CHANNEL = "projeto_leitor/focus"
        private const val PREFS = "focus_dnd_prefs"
        private const val KEY_PREVIOUS = "previous_filter"
        private const val KEY_APPLIED = "applied_filter"
    }

    private val channel = MethodChannel(messenger, CHANNEL).also {
        it.setMethodCallHandler(this)
    }

    private val notificationManager: NotificationManager
        get() = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

    private val prefs get() = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    private fun hasPolicyAccess(): Boolean = notificationManager.isNotificationPolicyAccessGranted

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getStatus" -> result.success(
                mapOf(
                    "platform" to "android",
                    "supportsSystemDnd" to true,
                    "permissionGranted" to hasPolicyAccess(),
                    "pendingRestore" to prefs.contains(KEY_PREVIOUS),
                    "focusFilterActive" to false,
                ),
            )

            "openPermissionSettings" -> {
                val intent = Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS)
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                try {
                    context.startActivity(intent)
                    result.success(null)
                } catch (e: Exception) {
                    result.error("settings_unavailable", e.message, null)
                }
            }

            "enableDnd" -> result.success(enableDnd())
            "restoreDnd" -> result.success(restoreDnd())
            else -> result.notImplemented()
        }
    }

    private fun enableDnd(): Map<String, Any?> {
        if (!hasPolicyAccess()) {
            return mapOf("applied" to false, "reason" to "permission_denied")
        }
        return try {
            // Keep the ORIGINAL filter if a previous enable was never restored.
            if (!prefs.contains(KEY_PREVIOUS)) {
                prefs.edit()
                    .putInt(KEY_PREVIOUS, notificationManager.currentInterruptionFilter)
                    .apply()
            }
            val target = NotificationManager.INTERRUPTION_FILTER_PRIORITY
            notificationManager.setInterruptionFilter(target)
            prefs.edit().putInt(KEY_APPLIED, target).apply()
            mapOf("applied" to true)
        } catch (e: SecurityException) {
            mapOf("applied" to false, "reason" to "permission_denied")
        } catch (e: Exception) {
            mapOf("applied" to false, "reason" to "error")
        }
    }

    private fun restoreDnd(): Map<String, Any?> {
        if (!prefs.contains(KEY_PREVIOUS)) {
            return mapOf("restored" to false, "reason" to "nothing_to_restore")
        }
        if (!hasPolicyAccess()) {
            // Keep the saved state: restore later once access is available again.
            return mapOf("restored" to false, "reason" to "permission_denied")
        }
        val previous = prefs.getInt(KEY_PREVIOUS, NotificationManager.INTERRUPTION_FILTER_ALL)
        val applied = prefs.getInt(KEY_APPLIED, NotificationManager.INTERRUPTION_FILTER_PRIORITY)
        return try {
            val current = notificationManager.currentInterruptionFilter
            val response = if (current == applied) {
                val target =
                    if (previous == NotificationManager.INTERRUPTION_FILTER_UNKNOWN)
                        NotificationManager.INTERRUPTION_FILTER_ALL
                    else previous
                notificationManager.setInterruptionFilter(target)
                mapOf("restored" to true)
            } else {
                // User changed DND during focus: respect their choice.
                mapOf("restored" to false, "userChanged" to true)
            }
            prefs.edit().remove(KEY_PREVIOUS).remove(KEY_APPLIED).apply()
            response
        } catch (e: Exception) {
            mapOf("restored" to false, "reason" to "error")
        }
    }
}
