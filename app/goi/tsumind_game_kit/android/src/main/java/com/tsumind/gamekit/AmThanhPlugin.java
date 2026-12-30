package com.tsumind.gamekit;

import android.content.res.AssetFileDescriptor;
import android.content.res.AssetManager;
import android.media.AudioAttributes;
import android.media.SoundPool;
import android.app.NotificationManager;
import androidx.annotation.NonNull;
import io.flutter.embedding.engine.plugins.activity.ActivityAware;
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding;
import io.flutter.embedding.engine.plugins.FlutterPlugin;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;
import java.io.IOException;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

// Phát âm thanh ngắn bằng SoundPool: trễ thấp, chồng được nhiều tiếng, không giành quyền phát nhạc của app khác.
public final class AmThanhPlugin implements FlutterPlugin, ActivityAware, MethodChannel.MethodCallHandler {
    private MethodChannel kenhCapNhat;
    private CapNhat capNhat;
    private MethodChannel kenh;
    private FlutterPluginBinding noi;
    private SoundPool pool;
    private final Map<String, Integer> ma = new HashMap<>();

    @Override
    public void onAttachedToEngine(@NonNull FlutterPluginBinding b) {
        noi = b;
        kenh = new MethodChannel(b.getBinaryMessenger(), "tsumind_game_kit/am_thanh");
        kenh.setMethodCallHandler(this);
        // Cổng cập nhật (APP_INTEGRITY 2.7) dùng chung gói với âm thanh để app chỉ có một plugin Android.
        capNhat = new CapNhat(b.getApplicationContext());
        kenhCapNhat = new MethodChannel(b.getBinaryMessenger(), CapNhat.KENH);
        kenhCapNhat.setMethodCallHandler(capNhat);
    }

    @Override
    public void onAttachedToActivity(@NonNull ActivityPluginBinding b) {
        capNhat.datHoatDong(b.getActivity());
        // Đã mở lại sau cập nhật: gỡ thông báo "Đã cập nhật" (một lần).
        b.getActivity().getSystemService(NotificationManager.class).cancel(SauCapNhatReceiver.MA_THONG_BAO);
    }

    @Override
    public void onDetachedFromActivityForConfigChanges() {
        capNhat.datHoatDong(null);
    }

    @Override
    public void onReattachedToActivityForConfigChanges(@NonNull ActivityPluginBinding b) {
        capNhat.datHoatDong(b.getActivity());
    }

    @Override
    public void onDetachedFromActivity() {
        capNhat.datHoatDong(null);
    }

    @Override
    public void onDetachedFromEngine(@NonNull FlutterPluginBinding b) {
        kenh.setMethodCallHandler(null);
        kenhCapNhat.setMethodCallHandler(null);
        if (pool != null) pool.release();
        pool = null;
        ma.clear();
        noi = null;
    }

    @Override
    public void onMethodCall(@NonNull MethodCall c, @NonNull MethodChannel.Result r) {
        switch (c.method) {
            case "nap":
                List<String> ten = c.arguments();
                nap(ten);
                r.success(null);
                break;
            case "phat":
                Integer id = ma.get(c.<String>argument("ten"));
                Double nhip = c.argument("nhip");
                // Chưa nạp xong hoặc máy không phát được thì bỏ qua: âm thanh chỉ là phản hồi phụ.
                if (pool != null && id != null) pool.play(id, 1f, 1f, 1, 0, nhip == null ? 1f : nhip.floatValue());
                r.success(null);
                break;
            default:
                r.notImplemented();
        }
    }

    private void nap(List<String> ten) {
        if (pool != null || ten == null || noi == null) return;
        pool = new SoundPool.Builder()
                .setMaxStreams(5)
                .setAudioAttributes(new AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_GAME)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build())
                .build();
        AssetManager kho = noi.getApplicationContext().getAssets();
        for (String t : ten) {
            String duong = noi.getFlutterAssets().getAssetFilePathByName("assets/am/" + t + ".wav", "tsumind_game_kit");
            try (AssetFileDescriptor f = kho.openFd(duong)) {
                ma.put(t, pool.load(f, 1));
            } catch (IOException e) {
                android.util.Log.w("TsuMindAmThanh", "Không nạp được " + duong, e);
            }
        }
    }
}
