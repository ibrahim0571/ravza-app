package com.ibrahimaktas.ravza.wear

import androidx.wear.protolayout.ActionBuilders
import androidx.wear.protolayout.ColorBuilders.argb
import androidx.wear.protolayout.DimensionBuilders.dp
import androidx.wear.protolayout.DimensionBuilders.expand
import androidx.wear.protolayout.DimensionBuilders.sp
import androidx.wear.protolayout.LayoutElementBuilders
import androidx.wear.protolayout.ModifiersBuilders
import androidx.wear.protolayout.ResourceBuilders
import androidx.wear.protolayout.TimelineBuilders
import androidx.wear.tiles.RequestBuilders
import androidx.wear.tiles.TileBuilders
import androidx.wear.tiles.TileService
import com.google.common.util.concurrent.ListenableFuture
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.guava.future

class VakitTile : TileService() {
    private val kapsam = CoroutineScope(SupervisorJob() + Dispatchers.IO)

    override fun onTileRequest(requestParams: RequestBuilders.TileRequest): ListenableFuture<TileBuilders.Tile> =
        kapsam.future {
            val prefs = applicationContext.ravzaDataStore.data.first()
            val dil = Dil.getir(prefs[SaatDepo.KEY_DIL])
            val vakit = Api.vakitleriGetir(applicationContext, zorlaYenile = false)
            val sonraki = vakit?.let { Api.sonrakiVakitHesapla(it, dil) }

            val tiklama = ModifiersBuilders.Clickable.Builder()
                .setId("ravza_ac")
                .setOnClick(
                    ActionBuilders.LaunchAction.Builder()
                        .setAndroidActivity(
                            ActionBuilders.AndroidActivity.Builder()
                                .setPackageName(packageName)
                                .setClassName(MainActivity::class.java.name)
                                .build()
                        )
                        .build()
                )
                .build()

            val baslikMetni = dil.sonrakiVakit
            val anaMetin = if (sonraki != null) "${sonraki.ad} ${sonraki.saat}" else "--:--"
            val altMetin = if (sonraki != null) {
                val dk = (sonraki.kalanSaniye / 60L).coerceAtLeast(0L)
                val saat = dk / 60L
                val kalanDk = dk % 60L
                if (saat > 0) "${saat}h ${kalanDk}m" else "${kalanDk}m"
            } else {
                dil.girisYap
            }

            val sutun = LayoutElementBuilders.Column.Builder()
                .setHorizontalAlignment(LayoutElementBuilders.HORIZONTAL_ALIGN_CENTER)
                .addContent(
                    LayoutElementBuilders.Text.Builder()
                        .setText(baslikMetni)
                        .setFontStyle(
                            LayoutElementBuilders.FontStyle.Builder()
                                .setSize(sp(13f))
                                .setColor(argb(0xFFE9C46A.toInt()))
                                .build()
                        )
                        .build()
                )
                .addContent(
                    LayoutElementBuilders.Spacer.Builder()
                        .setHeight(dp(6f))
                        .build()
                )
                .addContent(
                    LayoutElementBuilders.Text.Builder()
                        .setText(anaMetin)
                        .setFontStyle(
                            LayoutElementBuilders.FontStyle.Builder()
                                .setSize(sp(22f))
                                .setWeight(LayoutElementBuilders.FONT_WEIGHT_BOLD)
                                .setColor(argb(0xFFFFFFFF.toInt()))
                                .build()
                        )
                        .build()
                )
                .addContent(
                    LayoutElementBuilders.Spacer.Builder()
                        .setHeight(dp(4f))
                        .build()
                )
                .addContent(
                    LayoutElementBuilders.Text.Builder()
                        .setText(altMetin)
                        .setMaxLines(2)
                        .setFontStyle(
                            LayoutElementBuilders.FontStyle.Builder()
                                .setSize(sp(14f))
                                .setColor(argb(0xFFB7DDD3.toInt()))
                                .build()
                        )
                        .build()
                )
                .build()

            val kok = LayoutElementBuilders.Box.Builder()
                .setWidth(expand())
                .setHeight(expand())
                .setHorizontalAlignment(LayoutElementBuilders.HORIZONTAL_ALIGN_CENTER)
                .setVerticalAlignment(LayoutElementBuilders.VERTICAL_ALIGN_CENTER)
                .setModifiers(
                    ModifiersBuilders.Modifiers.Builder()
                        .setBackground(
                            ModifiersBuilders.Background.Builder()
                                .setColor(argb(0xFF061A15.toInt()))
                                .build()
                        )
                        .setPadding(
                            ModifiersBuilders.Padding.Builder()
                                .setAll(dp(16f))
                                .build()
                        )
                        .setClickable(tiklama)
                        .build()
                )
                .addContent(sutun)
                .build()

            val zamanCizelgesi = TimelineBuilders.Timeline.Builder()
                .addTimelineEntry(
                    TimelineBuilders.TimelineEntry.Builder()
                        .setLayout(
                            LayoutElementBuilders.Layout.Builder()
                                .setRoot(kok)
                                .build()
                        )
                        .build()
                )
                .build()

            TileBuilders.Tile.Builder()
                .setResourcesVersion("1")
                .setFreshnessIntervalMillis(15 * 60 * 1000L)
                .setTileTimeline(zamanCizelgesi)
                .build()
        }

    override fun onTileResourcesRequest(requestParams: RequestBuilders.ResourcesRequest): ListenableFuture<ResourceBuilders.Resources> =
        kapsam.future {
            ResourceBuilders.Resources.Builder()
                .setVersion("1")
                .build()
        }

    override fun onDestroy() {
        super.onDestroy()
        kapsam.cancel()
    }
}
