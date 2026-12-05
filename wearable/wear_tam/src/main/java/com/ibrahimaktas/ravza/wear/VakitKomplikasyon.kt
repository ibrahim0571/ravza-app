package com.ibrahimaktas.ravza.wear

import android.app.PendingIntent
import android.content.Intent
import androidx.wear.watchface.complications.data.ComplicationData
import androidx.wear.watchface.complications.data.ComplicationType
import androidx.wear.watchface.complications.data.PlainComplicationText
import androidx.wear.watchface.complications.data.RangedValueComplicationData
import androidx.wear.watchface.complications.data.ShortTextComplicationData
import androidx.wear.watchface.complications.datasource.ComplicationRequest
import androidx.wear.watchface.complications.datasource.SuspendingComplicationDataSourceService
import kotlinx.coroutines.flow.first

class VakitKomplikasyon : SuspendingComplicationDataSourceService() {
    override fun getPreviewData(type: ComplicationType): ComplicationData? {
        val dil = Dil.getir()
        val ornek = "${dil.ogle} 12:41"
        val yazi = PlainComplicationText.Builder(ornek).build()
        val aciklama = PlainComplicationText.Builder(dil.sonrakiVakit).build()

        return when (type) {
            ComplicationType.SHORT_TEXT ->
                ShortTextComplicationData.Builder(yazi, aciklama).build()
            ComplicationType.RANGED_VALUE ->
                RangedValueComplicationData.Builder(0.55f, 0f, 1f, aciklama)
                    .setText(yazi)
                    .build()
            else -> null
        }
    }

    override suspend fun onComplicationRequest(request: ComplicationRequest): ComplicationData? {
        val prefs = applicationContext.ravzaDataStore.data.first()
        val dil = Dil.getir(prefs[SaatDepo.KEY_DIL])
        val vakit = Api.vakitleriGetir(applicationContext, zorlaYenile = false)
        val sonraki = vakit?.let { Api.sonrakiVakitHesapla(it, dil) }

        val etiket = if (sonraki != null) "${sonraki.ad} ${sonraki.saat}" else "--:--"
        val ilerleme = sonraki?.ilerleme ?: 0f

        val acIntent = Intent(applicationContext, MainActivity::class.java)
        val tapAction = PendingIntent.getActivity(
            applicationContext,
            0,
            acIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val yazi = PlainComplicationText.Builder(etiket).build()
        val aciklama = PlainComplicationText.Builder(dil.sonrakiVakit).build()

        return when (request.complicationType) {
            ComplicationType.SHORT_TEXT ->
                ShortTextComplicationData.Builder(yazi, aciklama)
                    .setTapAction(tapAction)
                    .build()
            ComplicationType.RANGED_VALUE ->
                RangedValueComplicationData.Builder(ilerleme, 0f, 1f, aciklama)
                    .setText(yazi)
                    .setTapAction(tapAction)
                    .build()
            else -> null
        }
    }
}
