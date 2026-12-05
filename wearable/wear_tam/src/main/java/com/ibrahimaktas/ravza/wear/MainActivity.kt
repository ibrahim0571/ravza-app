package com.ibrahimaktas.ravza.wear

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import android.os.Bundle
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.datastore.preferences.core.edit
import androidx.wear.compose.foundation.lazy.ScalingLazyColumn
import androidx.wear.compose.foundation.lazy.items
import androidx.wear.compose.foundation.lazy.rememberScalingLazyListState
import androidx.wear.compose.material.Button
import androidx.wear.compose.material.ButtonDefaults
import androidx.wear.compose.material.MaterialTheme
import androidx.wear.compose.material.PositionIndicator
import androidx.wear.compose.material.Scaffold
import androidx.wear.compose.material.Text
import androidx.wear.compose.material.TimeText
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.roundToInt
import kotlin.math.sin

private val KoyuYesil = Color(0xFF0E6B58)
private val Altin = Color(0xFFE9C46A)
private val Zemin = Color(0xFF061A15)
private val KartZemin = Color(0xFF0D2E26)

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent {
            MaterialTheme {
                RavzaSaatUygulama()
            }
        }
    }
}

@Composable
private fun RavzaSaatUygulama() {
    val ctx = LocalContext.current
    val prefs by ctx.ravzaDataStore.data.collectAsState(initial = null)
    val dil = remember(prefs?.get(SaatDepo.KEY_DIL)) { Dil.getir(prefs?.get(SaatDepo.KEY_DIL)) }
    val jeton = prefs?.get(SaatDepo.KEY_JETON)
    val sayac = prefs?.get(SaatDepo.KEY_TESBIH_SAYAC) ?: 0
    val kuyruk = (prefs?.get(SaatDepo.KEY_TESBIH_KUYRUK) ?: 0) + (prefs?.get(SaatDepo.KEY_BEKLEYEN_ADET) ?: 0)
    val toplam = prefs?.get(SaatDepo.KEY_TESBIH_TOPLAM) ?: 0L
    val lat = prefs?.get(SaatDepo.KEY_LAT)
    val lon = prefs?.get(SaatDepo.KEY_LON)

    var vakitBilgi by remember { mutableStateOf<VakitBilgi?>(null) }

    LaunchedEffect(jeton, lat, lon, prefs?.get(SaatDepo.KEY_DIL)) {
        val mevcut = prefs?.get(SaatDepo.KEY_VAKIT_JSON)?.let { Api.vakitParse(it) }
        if (mevcut != null) vakitBilgi = mevcut
        vakitBilgi = Api.vakitleriGetir(ctx, zorlaYenile = false) ?: vakitBilgi
        if (kuyruk > 0 && !jeton.isNullOrBlank()) {
            Api.kuyrukPlanla(ctx)
        }
    }

    val yon = if (dil.rtl) LayoutDirection.Rtl else LayoutDirection.Ltr
    CompositionLocalProvider(LocalLayoutDirection provides yon) {
        val pagerState = rememberPagerState(pageCount = { 3 })
        Scaffold(
            timeText = { TimeText() },
            modifier = Modifier
                .fillMaxSize()
                .background(Zemin)
        ) {
            Box(modifier = Modifier.fillMaxSize()) {
                HorizontalPager(
                    state = pagerState,
                    modifier = Modifier.fillMaxSize()
                ) { sayfa ->
                    when (sayfa) {
                        0 -> TesbihSayfasi(
                            dil = dil,
                            sayac = sayac,
                            kuyruk = kuyruk,
                            toplam = toplam,
                            jetonVar = !jeton.isNullOrBlank()
                        )
                        1 -> VakitlerSayfasi(
                            dil = dil,
                            vakit = vakitBilgi
                        )
                        else -> KibleSayfasi(
                            dil = dil,
                            lat = lat,
                            lon = lon
                        )
                    }
                }

                Row(
                    modifier = Modifier
                        .align(Alignment.BottomCenter)
                        .padding(bottom = 6.dp),
                    horizontalArrangement = Arrangement.spacedBy(5.dp)
                ) {
                    repeat(3) { i ->
                        Box(
                            modifier = Modifier
                                .size(if (pagerState.currentPage == i) 7.dp else 5.dp)
                                .clip(CircleShape)
                                .background(if (pagerState.currentPage == i) Altin else Color.White.copy(alpha = 0.35f))
                        )
                    }
                }
            }
        }
    }
}

@Composable
private fun TesbihSayfasi(
    dil: DilMetin,
    sayac: Int,
    kuyruk: Int,
    toplam: Long,
    jetonVar: Boolean
) {
    val ctx = LocalContext.current
    val scope = rememberCoroutineScope()

    Column(
        modifier = Modifier
            .fillMaxSize()
            .padding(horizontal = 16.dp, vertical = 22.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.SpaceBetween
    ) {
        Text(
            text = if (jetonVar && toplam > 0L) "${dil.tesbih} · $toplam" else dil.tesbih,
            color = Altin,
            fontSize = 12.sp,
            maxLines = 1,
            overflow = TextOverflow.Ellipsis
        )

        Box(
            modifier = Modifier
                .size(106.dp)
                .clip(CircleShape)
                .background(KoyuYesil)
                .border(2.dp, Altin, CircleShape)
                .clickable {
                    val yeni = sayac + 1
                    titret(ctx, guclu = (yeni % 33 == 0 || yeni % 99 == 0 || yeni % 100 == 0))
                    scope.launch {
                        ctx.ravzaDataStore.edit { e ->
                            e[SaatDepo.KEY_TESBIH_SAYAC] = (e[SaatDepo.KEY_TESBIH_SAYAC] ?: 0) + 1
                            e[SaatDepo.KEY_TESBIH_KUYRUK] = (e[SaatDepo.KEY_TESBIH_KUYRUK] ?: 0) + 1
                        }
                        if (jetonVar) Api.kuyrukPlanla(ctx)
                    }
                },
            contentAlignment = Alignment.Center
        ) {
            Text(
                text = sayac.toString(),
                color = Color.White,
                fontSize = 34.sp,
                fontWeight = FontWeight.Bold
            )
        }

        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            if (!jetonVar) {
                Text(
                    text = dil.girisYap,
                    color = Altin.copy(alpha = 0.9f),
                    fontSize = 10.sp,
                    textAlign = TextAlign.Center,
                    maxLines = 2,
                    overflow = TextOverflow.Ellipsis
                )
            } else if (kuyruk > 0) {
                Text(
                    text = "${dil.gonderiliyor} ($kuyruk)",
                    color = Altin.copy(alpha = 0.85f),
                    fontSize = 10.sp,
                    maxLines = 1
                )
            } else {
                Button(
                    onClick = {
                        scope.launch {
                            ctx.ravzaDataStore.edit { e -> e[SaatDepo.KEY_TESBIH_SAYAC] = 0 }
                        }
                    },
                    colors = ButtonDefaults.buttonColors(backgroundColor = KartZemin, contentColor = Altin),
                    modifier = Modifier.height(28.dp)
                ) {
                    Text(
                        text = dil.sifirla,
                        fontSize = 11.sp,
                        modifier = Modifier.padding(horizontal = 8.dp)
                    )
                }
            }
        }
    }
}

@Composable
private fun VakitlerSayfasi(
    dil: DilMetin,
    vakit: VakitBilgi?
) {
    val listeDurumu = rememberScalingLazyListState()
    var simdiTick by remember { mutableLongStateOf(System.currentTimeMillis()) }

    LaunchedEffect(Unit) {
        while (true) {
            delay(1000L)
            simdiTick = System.currentTimeMillis()
        }
    }

    val sonraki = remember(vakit, dil, simdiTick / 1000L) {
        vakit?.let { Api.sonrakiVakitHesapla(it, dil) }
    }
    val satirlar = remember(vakit, dil) { vakit?.liste(dil).orEmpty() }

    Box(modifier = Modifier.fillMaxSize()) {
        ScalingLazyColumn(
            state = listeDurumu,
            modifier = Modifier
                .fillMaxSize()
                .padding(horizontal = 10.dp),
            horizontalAlignment = Alignment.CenterHorizontally
        ) {
            item {
                Column(
                    horizontalAlignment = Alignment.CenterHorizontally,
                    modifier = Modifier.padding(top = 8.dp, bottom = 6.dp)
                ) {
                    Text(text = dil.sonrakiVakit, color = Altin, fontSize = 11.sp)
                    if (sonraki != null) {
                        Text(
                            text = "${sonraki.ad} ${sonraki.saat}",
                            color = Color.White,
                            fontSize = 15.sp,
                            fontWeight = FontWeight.Bold
                        )
                        val s = sonraki.kalanSaniye
                        val saat = s / 3600L
                        val dk = (s % 3600L) / 60L
                        val sn = s % 60L
                        Text(
                            text = String.format("%02d:%02d:%02d", saat, dk, sn),
                            color = Altin,
                            fontSize = 13.sp,
                            fontWeight = FontWeight.Medium
                        )
                    } else {
                        Text(text = "--:--", color = Color.White, fontSize = 15.sp)
                    }
                }
            }

            items(satirlar) { satir ->
                val aktif = sonraki?.ad == satir.ad
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(vertical = 2.dp)
                        .clip(RoundedCornerShape(10.dp))
                        .background(if (aktif) KoyuYesil else KartZemin)
                        .padding(horizontal = 12.dp, vertical = 7.dp),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        text = satir.ad,
                        color = if (aktif) Altin else Color.White,
                        fontSize = 13.sp,
                        fontWeight = if (aktif) FontWeight.Bold else FontWeight.Normal
                    )
                    Text(
                        text = satir.saat,
                        color = Color.White,
                        fontSize = 13.sp,
                        fontWeight = FontWeight.SemiBold
                    )
                }
            }

            item { Spacer(modifier = Modifier.height(14.dp)) }
        }

        PositionIndicator(scalingLazyListState = listeDurumu)
    }
}

@Composable
private fun KibleSayfasi(
    dil: DilMetin,
    lat: Double?,
    lon: Double?
) {
    val ctx = LocalContext.current
    var pusulaAcisi by remember { mutableFloatStateOf(0f) }

    DisposableEffect(ctx) {
        val sm = ctx.getSystemService(Context.SENSOR_SERVICE) as SensorManager
        val sensor = sm.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
        val listener = object : SensorEventListener {
            private val rot = FloatArray(9)
            private val ori = FloatArray(3)
            override fun onSensorChanged(event: SensorEvent) {
                SensorManager.getRotationMatrixFromVector(rot, event.values)
                SensorManager.getOrientation(rot, ori)
                val deg = ((Math.toDegrees(ori[0].toDouble()) + 360.0) % 360.0).toFloat()
                pusulaAcisi = deg
            }
            override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
        }
        if (sensor != null) {
            sm.registerListener(listener, sensor, SensorManager.SENSOR_DELAY_UI)
        }
        onDispose {
            sm.unregisterListener(listener)
        }
    }

    val kibleAcisi = remember(lat, lon) {
        if (lat != null && lon != null) kibleYonuHesapla(lat, lon) else null
    }

    Column(
        modifier = Modifier
            .fillMaxSize()
            .padding(horizontal = 16.dp, vertical = 22.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center
    ) {
        Text(text = dil.kible, color = Altin, fontSize = 12.sp, fontWeight = FontWeight.SemiBold)
        Spacer(modifier = Modifier.height(6.dp))

        if (kibleAcisi == null) {
            Text(
                text = dil.girisYap,
                color = Color.White.copy(alpha = 0.85f),
                fontSize = 11.sp,
                textAlign = TextAlign.Center,
                maxLines = 3
            )
        } else {
            val fark = ((kibleAcisi - pusulaAcisi + 540f) % 360f) - 180f
            val hizali = abs(fark) <= 5f

            Box(
                modifier = Modifier.size(104.dp),
                contentAlignment = Alignment.Center
            ) {
                Canvas(modifier = Modifier.fillMaxSize()) {
                    val c = center
                    val r = size.minDimension / 2f - 6f
                    drawCircle(
                        color = if (hizali) Altin else KoyuYesil,
                        radius = r,
                        style = Stroke(width = if (hizali) 6f else 4f)
                    )
                    rotate(degrees = fark, pivot = c) {
                        val okYolu = Path().apply {
                            moveTo(c.x, c.y - r + 10f)
                            lineTo(c.x - 12f, c.y + 12f)
                            lineTo(c.x, c.y + 4f)
                            lineTo(c.x + 12f, c.y + 12f)
                            close()
                        }
                        drawPath(path = okYolu, color = if (hizali) Altin else Color(0xFFF3CF7A))
                        drawLine(
                            color = Altin.copy(alpha = 0.4f),
                            start = Offset(c.x, c.y + 4f),
                            end = Offset(c.x, c.y + r - 14f),
                            strokeWidth = 3f,
                            cap = StrokeCap.Round
                        )
                    }
                }
            }
            Spacer(modifier = Modifier.height(4.dp))
            Text(
                text = "${kibleAcisi.roundToInt()}°",
                color = if (hizali) Altin else Color.White,
                fontSize = 14.sp,
                fontWeight = FontWeight.Bold
            )
        }
    }
}

private fun kibleYonuHesapla(lat: Double, lon: Double): Float {
    val lat1 = Math.toRadians(lat)
    val lon1 = Math.toRadians(lon)
    val lat2 = Math.toRadians(21.4225)
    val lon2 = Math.toRadians(39.8262)
    val dLon = lon2 - lon1
    val y = sin(dLon) * cos(lat2)
    val x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon)
    return ((Math.toDegrees(atan2(y, x)) + 360.0) % 360.0).toFloat()
}

private fun titret(context: Context, guclu: Boolean) {
    val vibrator: Vibrator? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
        val vm = context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
        vm?.defaultVibrator
    } else {
        @Suppress("DEPRECATION")
        context.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
    }
    vibrator ?: return
    val sure = if (guclu) 85L else 22L
    val guc = if (guclu) 230 else 110
    vibrator.vibrate(VibrationEffect.createOneShot(sure, guc))
}
