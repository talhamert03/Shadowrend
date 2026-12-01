package com.shadowrend.ads;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.os.Build;

import java.util.HashSet;
import java.util.Set;

/** ShadowNotify'ın kurduğu alarm çalınca bildirimi gösterir; dokununca oyunu açar. */
public class ShadowNotifyReceiver extends BroadcastReceiver {
    private static final String CHANNEL = "shadowrend_main";

    @Override
    public void onReceive(Context c, Intent in) {
        int id = in.getIntExtra("id", 0);
        String title = in.getStringExtra("title");
        String body = in.getStringExtra("body");
        if (title == null || body == null) return;

        SharedPreferences p = c.getSharedPreferences(ShadowNotify.PREFS, Context.MODE_PRIVATE);
        Set<String> ids = new HashSet<>(p.getStringSet("ids", new HashSet<>()));
        ids.remove(String.valueOf(id));
        p.edit().putStringSet("ids", ids).apply();

        NotificationManager nm = (NotificationManager) c.getSystemService(Context.NOTIFICATION_SERVICE);
        if (nm == null) return;
        if (Build.VERSION.SDK_INT >= 26 && nm.getNotificationChannel(CHANNEL) == null) {
            NotificationChannel ch = new NotificationChannel(CHANNEL, "Shadowrend", NotificationManager.IMPORTANCE_DEFAULT);
            ch.setDescription("Sandıklar ve hatırlatmalar");
            nm.createNotificationChannel(ch);
        }

        Intent open = c.getPackageManager().getLaunchIntentForPackage(c.getPackageName());
        PendingIntent tap = null;
        if (open != null) {
            open.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_SINGLE_TOP);
            tap = PendingIntent.getActivity(c, 0, open, PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT);
        }

        // durum çubuğu simgesi tek renkli olmalı: Godot'un uyarlanabilir simgesinin tek renkli katmanı
        int icon = c.getResources().getIdentifier("icon_monochrome", "mipmap", c.getPackageName());
        if (icon == 0) icon = c.getApplicationInfo().icon;

        Notification.Builder b = Build.VERSION.SDK_INT >= 26 ? new Notification.Builder(c, CHANNEL) : new Notification.Builder(c);
        b.setSmallIcon(icon)
                .setContentTitle(title)
                .setContentText(body)
                .setStyle(new Notification.BigTextStyle().bigText(body))
                .setAutoCancel(true)
                .setColor(0xFFE0364A);
        if (tap != null) b.setContentIntent(tap);
        try {
            nm.notify(id, b.build());
        } catch (SecurityException ignored) {
            // bildirim izni yok (Android 13+): sessizce geç
        }
    }
}
