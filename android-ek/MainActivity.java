package com.ibrahimaktas.ravza;

import android.os.Bundle;
import com.getcapacitor.BridgeActivity;

public class MainActivity extends BridgeActivity {
    @Override
    public void onCreate(Bundle savedInstanceState) {
        registerPlugin(RavzaAuthPlugin.class);
        super.onCreate(savedInstanceState);
    }
}
