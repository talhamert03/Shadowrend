package com.shadowrend.ads;

import android.Manifest;
import android.app.Activity;
import android.app.AlarmManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.os.Build;
import android.os.SystemClock;

import androidx.annotation.NonNull;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

import java.util.HashSet;
import java.util.Set;

/**
 * Yerel bildirimler (sunucu yok): oyun, belirli bir süre sonra gösterilecek bildirimi kurar.
 * schedule(id, sn, başlık, metin) · cancel(id) · cancel_all() · request_permission() · has_permission().
 * Zamanlama AlarmManager ile yapılır (tam zaman izni gerekmez; birkaç dakikalık kayma olabilir).
 * Bildirimi ShadowNotifyReceiver gösterir; dokununca oyun açılır.
 */
public class ShadowNotify extends GodotPlugin {
    static final String PREFS = "shadow_notify";

    public ShadowNotify(Godot godot) {
        super(godot);
    }

    @NonNull
    @Override
    public String getPluginName() {
        return "ShadowNotify";
    }

    private Context ctx() {
        Activity a = getActivity();
        return a != null ? a.getApplicationContext() : null;
    }

    private static PendingIntent pending(Context c, int id, String title, String body, boolean create) {
        Intent i = new Intent(c, ShadowNotifyReceiver.class);
        i.setAction("com.shadowrend.NOTIFY_" + id);
        i.putExtra("id", id);
        if (title != null) i.putExtra("title", title);
        if (body != null) i.putExtra("body", body);
        int flags = PendingIntent.FLAG_IMMUTABLE | (create ? PendingIntent.FLAG_UPDATE_CURRENT : PendingIntent.FLAG_NO_CREATE);
        return PendingIntent.getBroadcast(c, id, i, flags);
    }

    @UsedByGodot
    public void schedule(int id, int seconds, String title, String body) {
        Context c = ctx();
        if (c == null || seconds <= 0) return;
        AlarmManager am = (AlarmManager) c.getSystemService(Context.ALARM_SERVICE);
        if (am == null) return;
        PendingIntent pi = pending(c, id, title, body, true);
        long at = SystemClock.elapsedRealtime() + seconds * 1000L;
        am.setAndAllowWhileIdle(AlarmManager.ELAPSED_REALTIME_WAKEUP, at, pi);
        SharedPreferences p = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
        Set<String> ids = new HashSet<>(p.getStringSet("ids", new HashSet<>()));
        ids.add(String.valueOf(id));
        p.edit().putStringSet("ids", ids).apply();
    }

    @UsedByGodot
    public void cancel(int id) {
        Context c = ctx();
        if (c == null) return;
        AlarmManager am = (AlarmManager) c.getSystemService(Context.ALARM_SERVICE);
        PendingIntent pi = pending(c, id, null, null, false);
        if (pi != null) {
            if (am != null) am.cancel(pi);
            pi.cancel();
        }
    }

    @UsedByGodot
    public void cancel_all() {
        Context c = ctx();
        if (c == null) return;
        SharedPreferences p = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
        for (String s : p.getStringSet("ids", new HashSet<>())) {
            try { cancel(Integer.parseInt(s)); } catch (NumberFormatException ignored) { }
        }
        p.edit().remove("ids").apply();
        android.app.NotificationManager nm = (android.app.NotificationManager) c.getSystemService(Context.NOTIFICATION_SERVICE);
        if (nm != null) nm.cancelAll();
    }

    @UsedByGodot
    public boolean has_permission() {
        Context c = ctx();
        if (c == null) return false;
        if (Build.VERSION.SDK_INT < 33) return true;
        return c.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED;
    }

    @UsedByGodot
    public void request_permission() {
        final Activity a = getActivity();
        if (a == null || Build.VERSION.SDK_INT < 33 || has_permission()) return;
        a.runOnUiThread(() -> a.requestPermissions(new String[]{Manifest.permission.POST_NOTIFICATIONS}, 7311));
    }
}
