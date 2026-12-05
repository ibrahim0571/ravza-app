package com.ibrahimaktas.ravza;

import com.getcapacitor.JSObject;
import com.getcapacitor.Plugin;
import com.getcapacitor.PluginCall;
import com.getcapacitor.PluginMethod;
import com.getcapacitor.annotation.CapacitorPlugin;
import com.google.android.gms.tasks.Tasks;
import com.google.android.gms.wearable.Node;
import com.google.android.gms.wearable.Wearable;
import java.nio.charset.StandardCharsets;
import java.util.List;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import org.json.JSONObject;

// Bagimlilik (android/app/build.gradle): implementation 'com.google.android.gms:play-services-wearable:19.0.0'
@CapacitorPlugin(name = "SaatKopru")
public class SaatKopruPlugin extends Plugin {
    private static final String PATH_JETON = "/ravza-jeton";
    private final ExecutorService executor = Executors.newSingleThreadExecutor();

    @PluginMethod
    public void jetonGonder(PluginCall call) {
        String jeton = call.getString("jeton", "");
        String dil = call.getString("dil", "tr");
        Double lat = call.getDouble("lat");
        Double lon = call.getDouble("lon");

        if (jeton == null || jeton.trim().isEmpty()) {
            call.reject("jeton gerekli");
            return;
        }

        executor.execute(() -> {
            try {
                JSONObject json = new JSONObject();
                json.put("jeton", jeton.trim());
                json.put("dil", dil != null && !dil.trim().isEmpty() ? dil.trim() : "tr");
                if (lat != null && lon != null) {
                    json.put("lat", lat);
                    json.put("lon", lon);
                }

                byte[] payload = json.toString().getBytes(StandardCharsets.UTF_8);
                List<Node> nodes = Tasks.await(Wearable.getNodeClient(getContext()).getConnectedNodes());
                int gonderilen = 0;
                for (Node node : nodes) {
                    Tasks.await(
                        Wearable.getMessageClient(getContext()).sendMessage(node.getId(), PATH_JETON, payload)
                    );
                    gonderilen++;
                }

                JSObject sonuc = new JSObject();
                sonuc.put("ok", true);
                sonuc.put("gonderilen", gonderilen);
                call.resolve(sonuc);
            } catch (Exception e) {
                call.reject("Wear mesaji gonderilemedi", e);
            }
        });
    }

    @PluginMethod
    public void durum(PluginCall call) {
        executor.execute(() -> {
            try {
                List<Node> nodes = Tasks.await(Wearable.getNodeClient(getContext()).getConnectedNodes());
                JSObject sonuc = new JSObject();
                sonuc.put("sayi", nodes.size());
                sonuc.put("bagli", !nodes.isEmpty());
                call.resolve(sonuc);
            } catch (Exception e) {
                call.reject("Wear dugumleri okunamadi", e);
            }
        });
    }
}
