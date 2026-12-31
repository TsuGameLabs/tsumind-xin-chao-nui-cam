package com.tsumind.gamekit;

import android.app.Activity;
import android.app.ActivityOptions;
import android.app.Application;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.content.IntentSender;
import android.content.pm.PackageInfo;
import android.content.pm.PackageInstaller;
import android.content.pm.PackageManager;
import android.content.pm.Signature;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.provider.Settings;
import androidx.annotation.NonNull;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.InputStream;
import java.io.OutputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.security.MessageDigest;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

// Phần Android của cổng cập nhật (APP_INTEGRITY 2.3, 2.7): đọc chứng thư ký gói, tải APK có đối chiếu SHA-256, cài bằng PackageInstaller.
// Chỉ đi mạng tới game.tsumind.com; mọi kiểm chữ ký mô tả gói làm ở Dart trước khi gọi vào đây.
//
// Quy tắc cài (2.7): kết quả phiên về activity trung chuyển; API 34+ truyền ActivityOptions cho BAL; chỉ commit khi app RESUMED;
// phiên đã commit mà sau 60 giây app ở trước mặt vẫn chưa có kết quả thì abandon, về modal; khởi động abandon phiên rác.
final class CapNhat implements MethodChannel.MethodCallHandler {
    static final String KENH = "tsumind_game_kit/cap_nhat";
    static final String HANH_DONG = "com.tsumind.gamekit.KET_QUA_CAI";
    static final String KHO = "tsumind_cap_nhat";
    static final String CO_TU_CAP_NHAT = "dang_tu_cap_nhat";
    private static final String MAY_CHU = "game.tsumind.com";
    private static final int GIAY_CHO = 60;

    // Trạng thái dùng chung với activity trung chuyển. Đụng trên luồng chính, trừ tiến độ tải (volatile).
    private static String pha = "roi";
    private static String ma = null;
    private static volatile long daTai = 0, tongTai = 0;
    private static int dangMo = 0; // số activity đang RESUMED
    private static int giayDaCho = 0;
    private static int phien = -1;
    private static boolean daDangKy = false;

    private final Context ctx;
    private final Handler chinh = new Handler(Looper.getMainLooper());
    private final ExecutorService luong = Executors.newSingleThreadExecutor();
    private Activity hoatDong;

    CapNhat(Context c) {
        ctx = c.getApplicationContext();
        if (!daDangKy) {
            daDangKy = true;
            ((Application) ctx).registerActivityLifecycleCallbacks(new TheoDoi());
            // Tiến trình mới thì mọi phiên cũ là rác (chiếm dung lượng): bỏ.
            try {
                PackageInstaller pi = ctx.getPackageManager().getPackageInstaller();
                for (PackageInstaller.SessionInfo s : pi.getMySessions()) pi.abandonSession(s.getSessionId());
            } catch (Exception ignored) {
            }
        }
    }

    void datHoatDong(Activity a) {
        hoatDong = a;
    }

    // Ghi kết quả cuối của một phiên (gọi từ activity trung chuyển hoặc khi lỗi).
    static void ketQua(String p, String m) {
        pha = p;
        ma = m;
        phien = -1;
    }

    private static final class TheoDoi implements Application.ActivityLifecycleCallbacks {
        @Override public void onActivityResumed(@NonNull Activity a) {
            dangMo++;
        }
        @Override public void onActivityPaused(@NonNull Activity a) {
            dangMo = Math.max(0, dangMo - 1);
        }
        @Override public void onActivityCreated(@NonNull Activity a, Bundle b) {}
        @Override public void onActivityStarted(@NonNull Activity a) {}
        @Override public void onActivityStopped(@NonNull Activity a) {}
        @Override public void onActivitySaveInstanceState(@NonNull Activity a, @NonNull Bundle b) {}
        @Override public void onActivityDestroyed(@NonNull Activity a) {}
    }

    @Override
    public void onMethodCall(@NonNull MethodCall c, @NonNull MethodChannel.Result r) {
        try {
            switch (c.method) {
                case "chuKy": r.success(chuKy()); break;
                case "abi": r.success(abi()); break;
                case "duocCai": r.success(Build.VERSION.SDK_INT < 26 || ctx.getPackageManager().canRequestPackageInstalls()); break;
                case "moCaiDatNguon": moCaiDatNguon(); r.success(null); break;
                case "xinThongBao": xinThongBao(); r.success(null); break;
                case "tai": tai(c.<String>argument("url"), ((Number) c.argument("byte")).longValue(), c.<String>argument("sha256"), r); break;
                case "tienDo": r.success(Arrays.asList(daTai, tongTai)); break;
                case "cai": cai(); r.success(null); break;
                case "trangThai": {
                    Map<String, Object> m = new HashMap<>();
                    m.put("pha", pha);
                    m.put("ma", ma);
                    r.success(m);
                    break;
                }
                case "huy": huy(); r.success(null); break;
                case "moTrang": moTrang(c.<String>argument("url")); r.success(null); break;
                case "chiaSe": chiaSe(c.<String>argument("van_ban")); r.success(null); break;
                default: r.notImplemented();
            }
        } catch (Exception e) {
            r.error(c.method, e.getClass().getSimpleName(), null);
        }
    }

    // ---- Chứng thư ký (2.3) ----

    @SuppressWarnings("deprecation") // GET_SIGNATURES: cách duy nhất trước API 28
    private List<String> chuKy() throws Exception {
        PackageManager pm = ctx.getPackageManager();
        String ten = ctx.getPackageName();
        Signature[] ds;
        if (Build.VERSION.SDK_INT >= 28) {
            PackageInfo p = pm.getPackageInfo(ten, PackageManager.GET_SIGNING_CERTIFICATES);
            ds = p.signingInfo == null ? null : p.signingInfo.getApkContentsSigners();
        } else {
            ds = pm.getPackageInfo(ten, PackageManager.GET_SIGNATURES).signatures;
        }
        List<String> ra = new ArrayList<>();
        if (ds == null) return ra;
        for (Signature s : ds) ra.add(hex(MessageDigest.getInstance("SHA-256").digest(s.toByteArray())));
        return ra;
    }

    private static String hex(byte[] b) {
        StringBuilder h = new StringBuilder();
        for (byte x : b) h.append(String.format(Locale.ROOT, "%02x", x));
        return h.toString();
    }

    private String abi() {
        for (String a : Build.SUPPORTED_ABIS) if (a.equals("arm64-v8a") || a.equals("armeabi-v7a")) return a;
        return null;
    }

    // ---- Quyền ----

    private void moCaiDatNguon() {
        if (Build.VERSION.SDK_INT < 26) return;
        Intent i = new Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:" + ctx.getPackageName()));
        i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
        ctx.startActivity(i);
    }

    private void xinThongBao() {
        if (Build.VERSION.SDK_INT < 33 || hoatDong == null) return;
        String q = "android.permission.POST_NOTIFICATIONS";
        if (ctx.checkSelfPermission(q) != PackageManager.PERMISSION_GRANTED) hoatDong.requestPermissions(new String[] {q}, 4711);
    }

    // ---- Tải (2.7): https tới game.tsumind.com, không theo chuyển hướng, dừng khi vượt dung lượng, đối chiếu SHA-256 ----

    private File tepGoi() {
        File d = new File(ctx.getCacheDir(), "cap-nhat");
        d.mkdirs();
        return new File(d, "ban-moi.apk");
    }

    private volatile boolean huyTai;

    private void tai(String url, long byt, String sha, MethodChannel.Result r) {
        huyTai = false;
        daTai = 0;
        tongTai = byt;
        luong.execute(() -> {
            File tam = new File(tepGoi().getPath() + ".tam");
            String loi = null;
            try {
                URL u = new URL(url);
                if (!u.getProtocol().equals("https") || !u.getHost().equals(MAY_CHU) || u.getPort() != -1) throw new SecurityException("url");
                HttpURLConnection k = (HttpURLConnection) u.openConnection();
                k.setInstanceFollowRedirects(false);
                k.setConnectTimeout(15000);
                k.setReadTimeout(20000);
                if (k.getResponseCode() != 200) throw new java.io.IOException("ma " + k.getResponseCode());
                long dai = k.getContentLengthLong();
                if (dai >= 0 && dai != byt) throw new java.io.IOException("dung luong");
                MessageDigest md = MessageDigest.getInstance("SHA-256");
                try (InputStream in = k.getInputStream(); OutputStream ra = new FileOutputStream(tam)) {
                    byte[] b = new byte[32768];
                    int n;
                    while ((n = in.read(b)) > 0) {
                        daTai += n;
                        if (huyTai) throw new java.io.InterruptedIOException("huy");
                        if (daTai > byt) throw new java.io.IOException("qua lon");
                        md.update(b, 0, n);
                        ra.write(b, 0, n);
                    }
                }
                if (daTai != byt || !hex(md.digest()).equals(sha)) {
                    loi = "sha256";
                } else if (!tam.renameTo(tepGoi())) {
                    throw new java.io.IOException("doi ten");
                }
            } catch (Exception e) {
                loi = "mang";
            }
            if (loi != null) tam.delete();
            final String ketLuan = loi;
            chinh.post(() -> {
                if (ketLuan == null) r.success(null);
                else r.error(ketLuan, ketLuan, null);
            });
        });
    }

    // ---- Cài (2.7) ----

    private void cai() throws Exception {
        File f = tepGoi();
        if (!f.isFile()) throw new java.io.FileNotFoundException();
        PackageInstaller pi = ctx.getPackageManager().getPackageInstaller();
        PackageInstaller.SessionParams sp = new PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL);
        sp.setSize(f.length());
        if (Build.VERSION.SDK_INT >= 31) sp.setRequireUserAction(PackageInstaller.SessionParams.USER_ACTION_NOT_REQUIRED);
        int id = pi.createSession(sp);
        try (PackageInstaller.Session s = pi.openSession(id);
             InputStream in = new FileInputStream(f);
             OutputStream ra = s.openWrite("base.apk", 0, f.length())) {
            byte[] b = new byte[65536];
            int n;
            while ((n = in.read(b)) > 0) ra.write(b, 0, n);
            s.fsync(ra);
        } catch (Exception e) {
            try { pi.abandonSession(id); } catch (Exception ignored) {}
            throw e;
        }
        phien = id;
        pha = "dangCho";
        ma = null;
        giayDaCho = 0;
        ctx.getSharedPreferences(KHO, Context.MODE_PRIVATE).edit().putBoolean(CO_TU_CAP_NHAT, true).apply();
        nhip();
    }

    // Mỗi giây: commit khi app RESUMED; đếm giây app ở trước mặt sau commit, quá GIAY_CHO thì bỏ phiên.
    private void nhip() {
        chinh.postDelayed(() -> {
            if (phien < 0 || !(pha.equals("dangCho") || pha.equals("daGui"))) return;
            if (pha.equals("dangCho") && dangMo > 0) {
                commit();
            } else if (pha.equals("daGui") && dangMo > 0 && ++giayDaCho >= GIAY_CHO) {
                abandon();
                ketQua("loi", "het_gio");
                return;
            }
            nhip();
        }, 1000);
    }

    private void commit() {
        try {
            // Task riêng cho mỗi kết quả: chung task thì kết quả "đã huỷ" (hết 60 giây) kéo màn xác nhận cũ, đã vô hiệu, lên trước mặt.
            Intent i = new Intent(ctx, TrungChuyenActivity.class).setAction(HANH_DONG)
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_MULTIPLE_TASK);
            int co = PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= 31 ? PendingIntent.FLAG_MUTABLE : 0);
            PendingIntent p;
            if (Build.VERSION.SDK_INT >= 34) {
                // Thiếu tham số thứ năm này thì app targetSdk >= 35 không hiện màn xác nhận cài (LO-0041).
                Bundle opt = ActivityOptions.makeBasic()
                        .setPendingIntentCreatorBackgroundActivityStartMode(ActivityOptions.MODE_BACKGROUND_ACTIVITY_START_ALLOWED)
                        .toBundle();
                p = PendingIntent.getActivity(ctx, 0, i, co, opt);
            } else {
                p = PendingIntent.getActivity(ctx, 0, i, co);
            }
            IntentSender gui = p.getIntentSender();
            PackageInstaller pi = ctx.getPackageManager().getPackageInstaller();
            try (PackageInstaller.Session s = pi.openSession(phien)) {
                s.commit(gui);
            }
            pha = "daGui";
            giayDaCho = 0;
        } catch (Exception e) {
            abandon();
            ketQua("loi", "commit");
        }
    }

    private void abandon() {
        try {
            if (phien >= 0) ctx.getPackageManager().getPackageInstaller().abandonSession(phien);
        } catch (Exception ignored) {
            // Một số bản Android ném lỗi khi bỏ phiên đã commit.
        }
    }

    private void huy() {
        huyTai = true;
        abandon();
        ketQua("roi", null);
        new File(ctx.getCacheDir(), "cap-nhat/ban-moi.apk").delete();
        ctx.getSharedPreferences(KHO, Context.MODE_PRIVATE).edit().remove(CO_TU_CAP_NHAT).apply();
    }

    // ---- Mở trang, chia sẻ ----

    private void moTrang(String url) {
        Uri u = Uri.parse(url);
        String h = u.getHost();
        if (!"https".equals(u.getScheme()) || h == null || !(h.equals("tsumind.com") || h.equals(MAY_CHU))) return;
        ctx.startActivity(new Intent(Intent.ACTION_VIEW, u).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));
    }

    private void chiaSe(String van) {
        Intent g = new Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, van);
        ctx.startActivity(Intent.createChooser(g, "Xuất dữ liệu").addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));
    }
}
