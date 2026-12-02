package com.shadowrend.ads;

import android.app.Activity;
import android.content.Context;
import android.os.Build;
import android.os.PowerManager;
import android.view.Display;
import android.view.Window;
import android.view.WindowManager;

import androidx.annotation.NonNull;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

/**
 * Cihaz güç/ısı yardımcıları (oyuncu yorumu: telefon "alev alıyor").
 *  set_refresh_rate(hz)  · 90/120/144 Hz ekranlarda paneli oyunun kare hızına (60) indirir; oyun
 *                          zaten 60 kare çiziyor, panelin 144 Hz'de kalması yalnız pil ve ısı harcar.
 *  thermal_status()      · Android 10+ ısı durumu: 0 yok · 1 hafif · 2 orta · 3 ağır · 4+ kritik (−1: bilinmiyor)
 *  thermal_headroom()    · Android 11+ ~10 sn sonraki ısınma payı (1.0 = kısma eşiği; −1: bilinmiyor)
 */
public class ShadowDevice extends GodotPlugin {
    public ShadowDevice(Godot godot) {
        super(godot);
    }

    @NonNull
    @Override
    public String getPluginName() {
        return "ShadowDevice";
    }

    @UsedByGodot
    public void set_refresh_rate(final float hz) {
        final Activity a = getActivity();
        if (a == null) return;
        a.runOnUiThread(() -> {
            try {
                Window w = a.getWindow();
                WindowManager.LayoutParams lp = w.getAttributes();
                Display d = Build.VERSION.SDK_INT >= 30 ? a.getDisplay() : a.getWindowManager().getDefaultDisplay();
                if (d != null && Build.VERSION.SDK_INT >= 23) {
                    // aynı çözünürlükte, istenen hıza en yakın (ve altına inmeyen) mod
                    Display.Mode cur = d.getMode();
                    Display.Mode best = null;
                    for (Display.Mode m : d.getSupportedModes()) {
                        if (m.getPhysicalWidth() != cur.getPhysicalWidth() || m.getPhysicalHeight() != cur.getPhysicalHeight()) continue;
                        if (m.getRefreshRate() + 0.5f < hz) continue;
                        if (best == null || m.getRefreshRate() < best.getRefreshRate()) best = m;
                    }
                    if (best != null) lp.preferredDisplayModeId = best.getModeId();
                }
                lp.preferredRefreshRate = hz;
                w.setAttributes(lp);
            } catch (Throwable ignored) {
            }
        });
    }

    @UsedByGodot
    public int thermal_status() {
        Activity a = getActivity();
        if (a == null || Build.VERSION.SDK_INT < 29) return -1;
        PowerManager pm = (PowerManager) a.getSystemService(Context.POWER_SERVICE);
        return pm == null ? -1 : pm.getCurrentThermalStatus();
    }

    @UsedByGodot
    public float thermal_headroom() {
        Activity a = getActivity();
        if (a == null || Build.VERSION.SDK_INT < 30) return -1f;
        PowerManager pm = (PowerManager) a.getSystemService(Context.POWER_SERVICE);
        if (pm == null) return -1f;
        float h = pm.getThermalHeadroom(10);
        return Float.isNaN(h) ? -1f : h;
    }
}
