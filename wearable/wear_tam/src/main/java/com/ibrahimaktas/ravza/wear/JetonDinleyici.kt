package com.ibrahimaktas.ravza.wear

import android.content.ComponentName
import androidx.datastore.preferences.core.edit
import androidx.wear.tiles.TileService
import androidx.wear.watchface.complications.datasource.ComplicationDataSourceUpdateRequester
import com.google.android.gms.wearable.MessageEvent
import com.google.android.gms.wearable.WearableListenerService
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.runBlocking
import org.json.JSONObject

class JetonDinleyici : WearableListenerService() {
    override fun onMessageReceived(messageEvent: MessageEvent) {
        if (messageEvent.path != "/ravza-jeton") {
            super.onMessageReceived(messageEvent)
            return
        }

        val ham = String(messageEvent.data, Charsets.UTF_8)
        try {
            val json = JSONObject(ham)
            val jeton = json.optString("jeton", "").trim()
            val dil = json.optString("dil", "").trim()
            val lat = if (json.has("lat") && !json.isNull("lat")) json.optDouble("lat", Double.NaN) else Double.NaN
            val lon = if (json.has("lon") && !json.isNull("lon")) json.optDouble("lon", Double.NaN) else Double.NaN

            runBlocking(Dispatchers.IO) {
                ravzaDataStore.edit { e ->
                    if (jeton.isNotEmpty()) e[SaatDepo.KEY_JETON] = jeton
                    if (dil.isNotEmpty()) e[SaatDepo.KEY_DIL] = dil
                    if (!lat.isNaN() && !lon.isNaN()) {
                        e[SaatDepo.KEY_LAT] = lat
                        e[SaatDepo.KEY_LON] = lon
                    }
                }
                Api.vakitleriGetir(applicationContext, zorlaYenile = true)
            }

            Api.kuyrukPlanla(applicationContext)
            TileService.getUpdater(applicationContext).requestUpdate(VakitTile::class.java)
            ComplicationDataSourceUpdateRequester.create(
                applicationContext,
                ComponentName(applicationContext, VakitKomplikasyon::class.java)
            ).requestUpdateAll()
        } catch (_: Exception) {
            // Gecersiz payload sessizce yok sayilir
        }
    }
}
