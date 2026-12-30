// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

package com.sovereigntagger

import android.content.Context
import android.media.AudioDeviceCallback
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.os.Handler
import android.os.Looper

/**
 * Watches wired/Bluetooth headset output routes (spec §4.4).
 * Emits "added" / "removed" to Dart; the resume decision (opt-in
 * setting + disconnect-paused gate) lives in SovereignAudioHandler.
 */
class HeadsetRouteBridge(context: Context) {

    private val audioManager =
        context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
    private val mainHandler = Handler(Looper.getMainLooper())

    var listener: ((String) -> Unit)? = null

    private val callback = object : AudioDeviceCallback() {
        override fun onAudioDevicesAdded(addedDevices: Array<out AudioDeviceInfo>) {
            if (addedDevices.any { it.type in HEADSET_TYPES }) emit("added")
        }

        override fun onAudioDevicesRemoved(removedDevices: Array<out AudioDeviceInfo>) {
            if (removedDevices.any { it.type in HEADSET_TYPES }) emit("removed")
        }
    }

    private fun emit(event: String) {
        mainHandler.post { listener?.invoke(event) }
    }

    fun register() {
        audioManager.registerAudioDeviceCallback(callback, mainHandler)
    }

    fun unregister() {
        audioManager.unregisterAudioDeviceCallback(callback)
    }

    companion object {
        private val HEADSET_TYPES = setOf(
            AudioDeviceInfo.TYPE_WIRED_HEADSET,
            AudioDeviceInfo.TYPE_WIRED_HEADPHONES,
            AudioDeviceInfo.TYPE_BLUETOOTH_A2DP,
            AudioDeviceInfo.TYPE_BLE_HEADSET,
            AudioDeviceInfo.TYPE_USB_HEADSET,
        )
    }
}
