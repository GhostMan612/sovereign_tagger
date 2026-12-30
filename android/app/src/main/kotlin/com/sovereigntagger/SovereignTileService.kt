// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

package com.sovereigntagger

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.drawable.Icon
import android.os.Build
import android.service.quicksettings.Tile
import android.service.quicksettings.TileService
import android.view.KeyEvent

/**
 * Quick-settings tile (spec §4.7): tap toggles play/pause through the
 * audio_service media-button receiver (same pattern as the home-screen
 * widget), long-press opens the app via QS_TILE_PREFERENCES on
 * MainActivity. State comes from the widget state prefs Dart pushes.
 */
class SovereignTileService : TileService() {

    override fun onTileAdded() {
        super.onTileAdded()
        refreshTile()
    }

    override fun onStartListening() {
        super.onStartListening()
        refreshTile()
    }

    override fun onClick() {
        super.onClick()
        val intent = Intent(Intent.ACTION_MEDIA_BUTTON).apply {
            component = ComponentName(this@SovereignTileService, "com.ryanheise.audioservice.MediaButtonReceiver")
            putExtra(Intent.EXTRA_KEY_EVENT, KeyEvent(KeyEvent.ACTION_DOWN, KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE))
        }
        sendBroadcast(intent)
        // Dart pushes fresh state after toggling; re-read shortly after.
        qsTile?.let { tile ->
            tile.state = if (tile.state == Tile.STATE_ACTIVE) Tile.STATE_INACTIVE else Tile.STATE_ACTIVE
            tile.updateTile()
        }
    }

    private fun refreshTile() {
        val tile = qsTile ?: return
        val prefs = getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val playing = prefs.getBoolean("playing", false)
        val title = prefs.getString("title", null)?.takeIf { it.isNotEmpty() }
        tile.label = "Sovereign Tagger"
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            tile.subtitle = title ?: if (playing) "Playing" else "Paused"
        }
        tile.icon = Icon.createWithResource(this, R.drawable.ic_tile)
        tile.state = if (playing) Tile.STATE_ACTIVE else Tile.STATE_INACTIVE
        tile.updateTile()
    }

    companion object {
        private const val PREFS = "sovereign_widget_state"

        fun requestRefresh(context: Context) {
            try {
                requestListeningState(
                    context,
                    ComponentName(context, SovereignTileService::class.java),
                )
            } catch (_: Throwable) {
                // Tile not added to the panel; nothing to refresh.
            }
        }
    }
}
