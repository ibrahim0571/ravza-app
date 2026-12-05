package com.ibrahimaktas.ravza.wear

import android.content.Context
import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.core.doublePreferencesKey
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.intPreferencesKey
import androidx.datastore.preferences.core.longPreferencesKey
import androidx.datastore.preferences.core.stringPreferencesKey
import androidx.datastore.preferences.preferencesDataStore
import androidx.work.BackoffPolicy
import androidx.work.Constraints
import androidx.work.CoroutineWorker
import androidx.work.ExistingWorkPolicy
import androidx.work.NetworkType
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.withContext
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import org.json.JSONObject
import java.net.URLEncoder
import java.time.Duration
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.LocalTime
import java.util.TimeZone
import java.util.UUID
import java.util.concurrent.TimeUnit

val Context.ravzaDataStore: DataStore<Preferences> by preferencesDataStore(name = "ravza_saat")

object SaatDepo {
    val KEY_JETON = stringPreferencesKey("jeton")
    val KEY_DIL = stringPreferencesKey("dil")
    val KEY_LAT = doublePreferencesKey("lat")
    val KEY_LON = doublePreferencesKey("lon")
    val KEY_TESBIH_SAYAC = intPreferencesKey("tesbih_sayac")
    val KEY_TESBIH_KUYRUK = intPreferencesKey("tesbih_kuyruk")
    val KEY_TESBIH_TOPLAM = longPreferencesKey("tesbih_toplam")
    val KEY_BEKLEYEN_ADET = intPreferencesKey("bekleyen_adet")
    val KEY_BEKLEYEN_REQ_ID = stringPreferencesKey("bekleyen_req_id")
    val KEY_VAKIT_JSON = stringPreferencesKey("vakit_json")
    val KEY_VAKIT_TARIH = stringPreferencesKey("vakit_tarih")
}

data class VakitSatir(
    val anahtar: String,
    val ad: String,
    val saat: String
)

data class VakitBilgi(
    val imsak: String,
    val gunes: String,
    val ogle: String,
    val ikindi: String,
    val aksam: String,
    val yatsi: String,
    val yerAd: String
) {
    fun liste(dil: DilMetin): List<VakitSatir> = listOf(
        VakitSatir("Fajr", dil.imsak, imsak),
        VakitSatir("Sunrise", dil.gunes, gunes),
        VakitSatir("Dhuhr", dil.ogle, ogle),
        VakitSatir("Asr", dil.ikindi, ikindi),
        VakitSatir("Maghrib", dil.aksam, aksam),
        VakitSatir("Isha", dil.yatsi, yatsi)
    )
}

data class SonrakiVakit(
    val ad: String,
    val saat: String,
    val kalanSaniye: Long,
    val ilerleme: Float
)

sealed class TesbihSonuc {
    data class Basarili(val toplam: Long) : TesbihSonuc()
    data object Yetkisiz : TesbihSonuc()
    data object Hata : TesbihSonuc()
}

object Api {
    private const val SITE = "https://tesbihat.ibrahimaktas.com"
    private const val USER_AGENT = "RavzaSaat/1.0 WearOS"
    private val JSON_MEDIA = "application/json; charset=utf-8".toMediaType()

    private val client: OkHttpClient = OkHttpClient.Builder()
        .connectTimeout(12, TimeUnit.SECONDS)
        .readTimeout(15, TimeUnit.SECONDS)
        .writeTimeout(15, TimeUnit.SECONDS)
        .addInterceptor { chain ->
            val req = chain.request().newBuilder()
                .header("User-Agent", USER_AGENT)
                .build()
            chain.proceed(req)
        }
        .build()

    fun vakitParse(jsonStr: String): VakitBilgi? {
        return try {
            val root = JSONObject(jsonStr)
            val t = root.optJSONObject("timings") ?: return null
            fun temizSaat(k: String): String =
                t.optString(k, "--:--").trim().take(5)
            val yerAd = root.optJSONObject("yer")?.optString("ad", "") ?: ""
            VakitBilgi(
                imsak = temizSaat("Fajr"),
                gunes = temizSaat("Sunrise"),
                ogle = temizSaat("Dhuhr"),
                ikindi = temizSaat("Asr"),
                aksam = temizSaat("Maghrib"),
                yatsi = temizSaat("Isha"),
                yerAd = yerAd
            )
        } catch (_: Exception) {
            null
        }
    }

    suspend fun vakitleriGetir(context: Context, zorlaYenile: Boolean = false): VakitBilgi? =
        withContext(Dispatchers.IO) {
            val prefs = context.ravzaDataStore.data.first()
            val bugun = LocalDate.now().toString()
            val onbellekJson = prefs[SaatDepo.KEY_VAKIT_JSON]
            val onbellekTarih = prefs[SaatDepo.KEY_VAKIT_TARIH]

            if (!zorlaYenile && onbellekTarih == bugun && !onbellekJson.isNullOrBlank()) {
                val parsed = vakitParse(onbellekJson)
                if (parsed != null) return@withContext parsed
            }

            val jeton = prefs[SaatDepo.KEY_JETON]
            val dil = Dil.kodNormalize(prefs[SaatDepo.KEY_DIL])
            val lat = prefs[SaatDepo.KEY_LAT]
            val lon = prefs[SaatDepo.KEY_LON]
            val tz = URLEncoder.encode(TimeZone.getDefault().id, "UTF-8")

            val sb = StringBuilder("$SITE/api/namaz-vakitleri?yer=1&dil=$dil&tz=$tz")
            if (lat != null && lon != null) {
                sb.append("&lat=").append(lat).append("&lon=").append(lon)
            }

            val reqBuilder = Request.Builder().url(sb.toString()).get()
            if (!jeton.isNullOrBlank()) {
                reqBuilder.header("Authorization", "Bearer $jeton")
            }

            try {
                client.newCall(reqBuilder.build()).execute().use { resp ->
                    if (resp.isSuccessful) {
                        val govde = resp.body?.string()
                        if (!govde.isNullOrBlank()) {
                            val parsed = vakitParse(govde)
                            if (parsed != null) {
                                context.ravzaDataStore.edit { e ->
                                    e[SaatDepo.KEY_VAKIT_JSON] = govde
                                    e[SaatDepo.KEY_VAKIT_TARIH] = bugun
                                }
                                return@withContext parsed
                            }
                        }
                    }
                }
            } catch (_: Exception) {
                // Cevrimdisi durumda son onbellek kullanilir
            }

            if (!onbellekJson.isNullOrBlank()) vakitParse(onbellekJson) else null
        }

    suspend fun tesbihGonder(
        context: Context,
        adet: Int,
        requestId: String
    ): TesbihSonuc = withContext(Dispatchers.IO) {
        val prefs = context.ravzaDataStore.data.first()
        val jeton = prefs[SaatDepo.KEY_JETON]
        if (jeton.isNullOrBlank()) return@withContext TesbihSonuc.Yetkisiz

        val json = JSONObject().apply {
            put("adet", adet)
            put("request_id", requestId)
            put("cihaz", "wearos")
            put("zikir_id", "genel")
            put("zikir_ad", "Zikir")
        }

        val req = Request.Builder()
            .url("$SITE/api/user/saat-tesbih")
            .header("Authorization", "Bearer $jeton")
            .post(json.toString().toRequestBody(JSON_MEDIA))
            .build()

        try {
            client.newCall(req).execute().use { resp ->
                if (resp.code == 401) return@withContext TesbihSonuc.Yetkisiz
                val body = resp.body?.string().orEmpty()
                if (resp.isSuccessful && body.isNotBlank()) {
                    val obj = JSONObject(body)
                    if (obj.optBoolean("ok", false)) {
                        return@withContext TesbihSonuc.Basarili(obj.optLong("toplam", 0L))
                    }
                }
                TesbihSonuc.Hata
            }
        } catch (_: Exception) {
            TesbihSonuc.Hata
        }
    }

    fun sonrakiVakitHesapla(vakit: VakitBilgi, dil: DilMetin, simdi: LocalDateTime = LocalDateTime.now()): SonrakiVakit? {
        val bugun = simdi.toLocalDate()
        val satirlar = vakit.liste(dil)
        val zamanlar = satirlar.mapNotNull { s ->
            saatParse(s.saat)?.let { lt -> Triple(s.ad, s.saat, LocalDateTime.of(bugun, lt)) }
        }
        if (zamanlar.isEmpty()) return null

        val index = zamanlar.indexOfFirst { it.third.isAfter(simdi) }
        val oncekiDt: LocalDateTime
        val hedefAd: String
        val hedefSaat: String
        val hedefDt: LocalDateTime

        if (index >= 0) {
            val hedef = zamanlar[index]
            hedefAd = hedef.first
            hedefSaat = hedef.second
            hedefDt = hedef.third
            oncekiDt = if (index > 0) zamanlar[index - 1].third else zamanlar.last().third.minusDays(1)
        } else {
            val ilk = zamanlar.first()
            hedefAd = ilk.first
            hedefSaat = ilk.second
            hedefDt = ilk.third.plusDays(1)
            oncekiDt = zamanlar.last().third
        }

        val kalan = Duration.between(simdi, hedefDt).seconds.coerceAtLeast(0L)
        val toplam = Duration.between(oncekiDt, hedefDt).seconds.coerceAtLeast(1L)
        val gecen = Duration.between(oncekiDt, simdi).seconds.coerceIn(0L, toplam)
        val ilerleme = (gecen.toFloat() / toplam.toFloat()).coerceIn(0f, 1f)

        return SonrakiVakit(hedefAd, hedefSaat, kalan, ilerleme)
    }

    private fun saatParse(saat: String): LocalTime? {
        return try {
            val parcalar = saat.trim().take(5).split(":")
            if (parcalar.size != 2) return null
            LocalTime.of(parcalar[0].toInt(), parcalar[1].toInt())
        } catch (_: Exception) {
            null
        }
    }

    fun kuyrukPlanla(context: Context) {
        val kisit = Constraints.Builder()
            .setRequiredNetworkType(NetworkType.CONNECTED)
            .build()
        val istek = OneTimeWorkRequestBuilder<TesbihGonderWorker>()
            .setConstraints(kisit)
            .setBackoffCriteria(BackoffPolicy.EXPONENTIAL, 15, TimeUnit.SECONDS)
            .build()
        WorkManager.getInstance(context).enqueueUniqueWork(
            "ravza_saat_tesbih_sync",
            ExistingWorkPolicy.KEEP,
            istek
        )
    }
}

class TesbihGonderWorker(
    appContext: Context,
    params: WorkerParameters
) : CoroutineWorker(appContext, params) {
    override suspend fun doWork(): Result {
        val ctx = applicationContext
        while (true) {
            val prefs = ctx.ravzaDataStore.data.first()
            val jeton = prefs[SaatDepo.KEY_JETON]
            if (jeton.isNullOrBlank()) return Result.success()

            var bekleyenAdet = prefs[SaatDepo.KEY_BEKLEYEN_ADET] ?: 0
            var bekleyenReqId = prefs[SaatDepo.KEY_BEKLEYEN_REQ_ID].orEmpty()

            if (bekleyenAdet <= 0 || bekleyenReqId.isBlank()) {
                val kuyruk = prefs[SaatDepo.KEY_TESBIH_KUYRUK] ?: 0
                if (kuyruk <= 0) return Result.success()

                val paket = minOf(kuyruk, 100)
                val yeniReqId = UUID.randomUUID().toString()
                ctx.ravzaDataStore.edit { e ->
                    val mevcutKuyruk = e[SaatDepo.KEY_TESBIH_KUYRUK] ?: 0
                    val alinacak = minOf(mevcutKuyruk, 100)
                    if (alinacak > 0) {
                        e[SaatDepo.KEY_TESBIH_KUYRUK] = mevcutKuyruk - alinacak
                        e[SaatDepo.KEY_BEKLEYEN_ADET] = alinacak
                        e[SaatDepo.KEY_BEKLEYEN_REQ_ID] = yeniReqId
                        bekleyenAdet = alinacak
                        bekleyenReqId = yeniReqId
                    } else {
                        bekleyenAdet = 0
                    }
                }
                if (bekleyenAdet <= 0) return Result.success()
                if (bekleyenAdet != paket) bekleyenReqId = ctx.ravzaDataStore.data.first()[SaatDepo.KEY_BEKLEYEN_REQ_ID].orEmpty()
            }

            when (val sonuc = Api.tesbihGonder(ctx, bekleyenAdet, bekleyenReqId)) {
                is TesbihSonuc.Basarili -> {
                    ctx.ravzaDataStore.edit { e ->
                        e[SaatDepo.KEY_BEKLEYEN_ADET] = 0
                        e[SaatDepo.KEY_BEKLEYEN_REQ_ID] = ""
                        e[SaatDepo.KEY_TESBIH_TOPLAM] = sonuc.toplam
                    }
                }
                TesbihSonuc.Yetkisiz -> return Result.success()
                TesbihSonuc.Hata -> return Result.retry()
            }
        }
    }
}
