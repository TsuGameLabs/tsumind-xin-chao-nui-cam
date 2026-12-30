package com.tsumind.gamekit;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.os.Build;

// Đường dự phòng mở lại app sau khi tự cập nhật (APP_INTEGRITY 2.7.2): Android 15+ chặn activity trung chuyển tự mở bản mới, nên hiện
// thông báo "Đã cập nhật - chạm để mở lại". Chỉ khi chính app gây ra cập nhật. KHÔNG startActivity từ bộ nhận (Android 10+ chặn im lặng).
public final class SauCapNhatReceiver extends BroadcastReceiver {
    static final int MA_THONG_BAO = 4711;

    @Override
    public void onReceive(Context c, Intent i) {
        if (!Intent.ACTION_MY_PACKAGE_REPLACED.equals(i.getAction())) return;
        SharedPreferences kho = c.getSharedPreferences(CapNhat.KHO, Context.MODE_PRIVATE);
        boolean co = kho.getBoolean(CapNhat.CO_TU_CAP_NHAT, false);
        kho.edit().remove(CapNhat.CO_TU_CAP_NHAT).apply();
        if (!co || !chinhMinhCai(c) || !vuaXong(c)) return;
        Intent mo = c.getPackageManager().getLaunchIntentForPackage(c.getPackageName());
        if (mo == null) return;
        PendingIntent p = PendingIntent.getActivity(c, 0, mo, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
        NotificationManager nm = c.getSystemService(NotificationManager.class);
        Notification.Builder b;
        if (Build.VERSION.SDK_INT >= 26) {
            nm.createNotificationChannel(new NotificationChannel("cap_nhat", "Cập nhật ứng dụng", NotificationManager.IMPORTANCE_DEFAULT));
            b = new Notification.Builder(c, "cap_nhat");
        } else {
            b = new Notification.Builder(c);
        }
        // Biểu tượng nhỏ chỉ lấy lớp trong suốt: icon app nền đặc sẽ thành ô vuông trắng, nên dùng hình có sẵn của hệ thống.
        b.setSmallIcon(android.R.drawable.stat_sys_download_done).setContentTitle("Đã cập nhật").setContentText("Chạm để mở lại").setContentIntent(p).setAutoCancel(true);
        nm.notify(MA_THONG_BAO, b.build());
    }

    private static boolean chinhMinhCai(Context c) {
        try {
            PackageManager pm = c.getPackageManager();
            String nguoiCai = Build.VERSION.SDK_INT >= 30
                    ? pm.getInstallSourceInfo(c.getPackageName()).getInstallingPackageName()
                    : pm.getInstallerPackageName(c.getPackageName());
            return c.getPackageName().equals(nguoiCai);
        } catch (Exception e) {
            return false;
        }
    }

    private static boolean vuaXong(Context c) {
        try {
            long luc = c.getPackageManager().getPackageInfo(c.getPackageName(), 0).lastUpdateTime;
            return System.currentTimeMillis() - luc < 2 * 60 * 1000;
        } catch (Exception e) {
            return false;
        }
    }
}
