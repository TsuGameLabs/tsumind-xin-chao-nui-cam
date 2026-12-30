package com.tsumind.gamekit;

import android.app.Activity;
import android.content.Intent;
import android.content.pm.PackageInstaller;
import android.os.Build;
import android.os.Bundle;

// Nhận kết quả phiên PackageInstaller (APP_INTEGRITY 2.7): mở màn xác nhận cài của hệ thống, hoặc ghi kết quả. Không giao diện.
public final class TrungChuyenActivity extends Activity {
    @Override
    protected void onCreate(Bundle b) {
        super.onCreate(b);
        xuLy(getIntent());
    }

    @Override
    protected void onNewIntent(Intent i) {
        super.onNewIntent(i);
        xuLy(i);
    }

    @SuppressWarnings("deprecation")
    private void xuLy(Intent i) {
        int tt = i.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE);
        if (tt == PackageInstaller.STATUS_PENDING_USER_ACTION) {
            Intent xacNhan = Build.VERSION.SDK_INT >= 33
                    ? i.getParcelableExtra(Intent.EXTRA_INTENT, Intent.class)
                    : (Intent) i.getParcelableExtra(Intent.EXTRA_INTENT);
            if (xacNhan != null) startActivity(xacNhan);
        } else if (tt == PackageInstaller.STATUS_SUCCESS) {
            CapNhat.ketQua("xong", null);
            // Mở lại app ở bản mới (2.7.2). Android 15+ có thể chặn: khi đó còn thông báo của SauCapNhatReceiver.
            Intent mo = getPackageManager().getLaunchIntentForPackage(getPackageName());
            if (mo != null) {
                try {
                    startActivity(mo.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));
                } catch (RuntimeException ignored) {
                    // Bị chặn thì người chơi mở lại từ thông báo.
                }
            }
        } else {
            CapNhat.ketQua("loi", tt == PackageInstaller.STATUS_FAILURE_ABORTED ? "huy" : "cai_" + tt);
        }
        finish();
    }
}
