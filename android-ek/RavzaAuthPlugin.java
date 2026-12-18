package com.ibrahimaktas.ravza;

import android.app.Activity;
import android.content.Intent;
import android.net.Uri;
import android.os.Handler;
import android.os.Looper;
import androidx.browser.customtabs.CustomTabsIntent;
import com.getcapacitor.JSObject;
import com.getcapacitor.Plugin;
import com.getcapacitor.PluginCall;
import com.getcapacitor.PluginMethod;
import com.getcapacitor.annotation.CapacitorPlugin;

@CapacitorPlugin(name = "RavzaAuth")
public class RavzaAuthPlugin extends Plugin {
    private final Handler mainHandler = new Handler(Looper.getMainLooper());
    private String bekleyenCallId = null;
    private boolean customTabAcildi = false;
    private Runnable iptalGorevi = null;

    @PluginMethod
    public void ac(PluginCall call) {
        String url = call.getString("url");
        if (url == null || url.trim().isEmpty()) {
            call.reject("Gecersiz URL");
            return;
        }

        Activity activity = getActivity();
        if (activity == null) {
            call.reject("Etkinlik bulunamadi");
            return;
        }

        iptalZamanlayiciTemizle();
        if (bekleyenCallId != null) {
            PluginCall onceki = bridge.getSavedCall(bekleyenCallId);
            bekleyenCallId = null;
            customTabAcildi = false;
            if (onceki != null) {
                JSObject iptal = new JSObject();
                iptal.put("iptal", true);
                onceki.resolve(iptal);
                bridge.releaseCall(onceki);
            }
        }

        bridge.saveCall(call);
        bekleyenCallId = call.getCallbackId();
        customTabAcildi = true;

        try {
            CustomTabsIntent customTabsIntent = new CustomTabsIntent.Builder().build();
            customTabsIntent.launchUrl(activity, Uri.parse(url));
        } catch (Exception e) {
            bekleyenCallId = null;
            customTabAcildi = false;
            bridge.releaseCall(call);
            call.reject("Giris penceresi acilamadi: " + e.getMessage());
        }
    }

    @Override
    protected void handleOnNewIntent(Intent intent) {
        super.handleOnNewIntent(intent);
        if (intent == null) {
            return;
        }

        Uri data = intent.getData();
        if (data == null) {
            return;
        }

        if (!"ravza".equals(data.getScheme()) || !"auth-callback".equals(data.getHost())) {
            return;
        }

        iptalZamanlayiciTemizle();
        String callId = bekleyenCallId;
        bekleyenCallId = null;
        customTabAcildi = false;

        if (callId == null) {
            return;
        }

        PluginCall savedCall = bridge.getSavedCall(callId);
        if (savedCall != null) {
            JSObject ret = new JSObject();
            ret.put("url", data.toString());
            savedCall.resolve(ret);
            bridge.releaseCall(savedCall);
        }
    }

    @Override
    protected void handleOnResume() {
        super.handleOnResume();
        if (!customTabAcildi || bekleyenCallId == null) {
            return;
        }

        iptalZamanlayiciTemizle();
        final String hedefCallId = bekleyenCallId;
        iptalGorevi = () -> {
            iptalGorevi = null;
            if (hedefCallId.equals(bekleyenCallId)) {
                bekleyenCallId = null;
                customTabAcildi = false;
                PluginCall savedCall = bridge.getSavedCall(hedefCallId);
                if (savedCall != null) {
                    JSObject ret = new JSObject();
                    ret.put("iptal", true);
                    savedCall.resolve(ret);
                    bridge.releaseCall(savedCall);
                }
            }
        };
        mainHandler.postDelayed(iptalGorevi, 1000L);
    }

    @Override
    protected void handleOnDestroy() {
        iptalZamanlayiciTemizle();
        super.handleOnDestroy();
    }

    private void iptalZamanlayiciTemizle() {
        if (iptalGorevi != null) {
            mainHandler.removeCallbacks(iptalGorevi);
            iptalGorevi = null;
        }
    }
}
