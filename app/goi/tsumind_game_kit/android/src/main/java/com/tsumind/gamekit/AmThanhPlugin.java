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
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.atomic.AtomicInteger;

// Phát âm thanh ngắn bằng SoundPool: trễ thấp, chồng được nhiều tiếng, không giành quyền phát nhạc của app khác.
public final class AmThanhPlugin implements FlutterPlugin, ActivityAware, MethodChannel.MethodCallHandler {
    private MethodChannel kenhCapNhat;
    private CapNhat capNhat;
    private MethodChannel kenh;
    private FlutterPluginBinding noi;
    // SoundPool.play chờ audioserver khoảng 50 ms trên một số máy (đo trên SM-M325FV), mà Flutter vẽ hình ngay trên luồng chính:
    // mọi việc với SoundPool chạy ở luồng riêng này, `pool` và `ma` chỉ được đụng tới từ đó.
    private static final int CHO_TOI_DA = 4;
    private ExecutorService luong;
    private final AtomicInteger dangCho = new AtomicInteger();
    private SoundPool pool;
    private final Map<String, Integer> ma = new HashMap<>();

    @Override
    public void onAttachedToEngine(@NonNull FlutterPluginBinding b) {
        noi = b;
        luong = Executors.newSingleThreadExecutor(v -> new Thread(v, "tsumind-am-thanh"));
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
        luong.execute(() -> {
            if (pool != null) pool.release();
            pool = null;
            ma.clear();
        });
        luong.shutdown();
        luong = null;
        noi = null;
    }

    @Override
    public void onMethodCall(@NonNull MethodCall c, @NonNull MethodChannel.Result r) {
        switch (c.method) {
            case "nap":
                List<String> ten = c.arguments();
                FlutterPluginBinding b = noi;
                luong.execute(() -> nap(b, ten));
                r.success(null);
                break;
            case "phat":
                String tieng = c.argument("ten");
                Double nhip = c.argument("nhip");
                phat(tieng, nhip == null ? 1f : nhip.floatValue());
                r.success(null);
                break;
            default:
                r.notImplemented();
        }
    }

    private void phat(String ten, float nhip) {
        // Chạm dồn dập hơn tốc độ máy phát được thì bỏ bớt, tiếng không bị trễ dần.
        if (dangCho.get() >= CHO_TOI_DA) return;
        dangCho.incrementAndGet();
        luong.execute(() -> {
            try {
                Integer id = ma.get(ten);
                // Chưa nạp xong hoặc máy không phát được thì bỏ qua: âm thanh chỉ là phản hồi phụ.
                if (pool != null && id != null) pool.play(id, 1f, 1f, 1, 0, nhip);
            } finally {
                dangCho.decrementAndGet();
            }
        });
    }

    private void nap(FlutterPluginBinding b, List<String> ten) {
        if (pool != null || ten == null) return;
        pool = new SoundPool.Builder()
                .setMaxStreams(5)
                .setAudioAttributes(new AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_GAME)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build())
                .build();
        AssetManager kho = b.getApplicationContext().getAssets();
        for (String t : ten) {
            String duong = b.getFlutterAssets().getAssetFilePathByName("assets/am/" + t + ".wav", "tsumind_game_kit");
            try (AssetFileDescriptor f = kho.openFd(duong)) {
                ma.put(t, pool.load(f, 1));
            } catch (IOException e) {
                android.util.Log.w("TsuMindAmThanh", "Không nạp được " + duong, e);
            }
        }
    }
}
