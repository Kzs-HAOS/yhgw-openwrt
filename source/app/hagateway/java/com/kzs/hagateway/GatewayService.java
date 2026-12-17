package com.kzs.hagateway;

import android.app.Notification;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.app.Service;
import android.bluetooth.BluetoothAdapter;
import android.bluetooth.BluetoothDevice;
import android.bluetooth.le.BluetoothLeScanner;
import android.bluetooth.le.ScanCallback;
import android.bluetooth.le.ScanResult;
import android.bluetooth.le.ScanSettings;
import android.content.Context;
import android.content.Intent;
import android.os.Build;
import android.os.Handler;
import android.os.IBinder;
import android.os.Looper;
import android.os.PowerManager;
import android.util.Log;

import java.io.OutputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

/**
 * 多模网关后台服务:
 *  - 用 BLE 扫描收集周边蓝牙广播(智能家居 Beacon / 传感器)
 *  - 通过 HomeAssistant REST API 上报为一个 sensor 实体
 *  - 前台服务保活
 *
 * 关键: 本服务不触碰 WiFi —— 不 enable/disable、不改 supplicant、不切频段。
 * 因此从"智能手机模式"切到"多模网关模式"不会影响 kzs/kzs-5g 的 WiFi 关联。
 */
public class GatewayService extends Service {
    public static final String ACTION_START = "com.kzs.hagateway.START";
    public static final String ACTION_STOP = "com.kzs.hagateway.STOP";
    private static final String TAG = "HAGateway";
    private static final int NOTIF_ID = 1001;
    private static volatile boolean running = false;

    private BluetoothAdapter btAdapter;
    private BluetoothLeScanner bleScanner;
    private Handler handler;
    private PowerManager.WakeLock wakeLock;
    private final Map<String, Long> seen = new LinkedHashMap<String, Long>();
    private long lastReport = 0L;

    public static boolean isRunning() {
        return running;
    }

    @Override
    public void onCreate() {
        super.onCreate();
        handler = new Handler(Looper.getMainLooper());
        PowerManager pm = (PowerManager) getSystemService(Context.POWER_SERVICE);
        wakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "hagateway:scan");
    }

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        String action = intent == null ? ACTION_START : intent.getAction();
        if (ACTION_STOP.equals(action)) {
            stopScan();
            stopSelf();
            return START_NOT_STICKY;
        }
        startScan();
        return START_STICKY;
    }

    private void startScan() {
        if (running) return;
        running = true;
        try {
            btAdapter = BluetoothAdapter.getDefaultAdapter();
            if (btAdapter != null && !btAdapter.isEnabled()) {
                // 只开蓝牙, 不动 WiFi
                btAdapter.enable();
            }
            if (btAdapter != null) {
                bleScanner = btAdapter.getBluetoothLeScanner();
            }
        } catch (Throwable t) {
            Log.e(TAG, "bt init: " + t.getMessage());
        }
        if (wakeLock != null && !wakeLock.isHeld()) wakeLock.acquire(10 * 60 * 1000L);
        startForeground(NOTIF_ID, buildNotification("多模网关运行中 · 扫描 BLE…"));
        if (bleScanner != null) {
            try {
                ScanSettings settings = new ScanSettings.Builder()
                        .setScanMode(ScanSettings.SCAN_MODE_LOW_POWER)
                        .build();
                bleScanner.startScan(null, settings, scanCb);
                Log.i(TAG, "BLE scan started");
            } catch (Throwable t) {
                Log.e(TAG, "startScan: " + t.getMessage());
            }
        } else {
            Log.w(TAG, "BLE scanner unavailable (设备无 BLE 或未开启)");
        }
        // 周期汇总上报
        handler.postDelayed(reportRunnable, Prefs.scanPeriod(this));
    }

    private void stopScan() {
        running = false;
        handler.removeCallbacks(reportRunnable);
        if (bleScanner != null) {
            try { bleScanner.stopScan(scanCb); } catch (Throwable ignored) {}
        }
        if (wakeLock != null && wakeLock.isHeld()) wakeLock.release();
        Log.i(TAG, "gateway stopped (WiFi untouched)");
    }

    private final ScanCallback scanCb = new ScanCallback() {
        @Override
        public void onScanResult(int callbackType, ScanResult result) {
            try {
                BluetoothDevice dev = result.getDevice();
                if (dev == null || dev.getAddress() == null) return;
                String mac = dev.getAddress();
                String name = dev.getName() == null ? "" : dev.getName();
                int rssi = result.getRssi();
                String rec = String.format(Locale.US, "%s|%s|%d", mac, name, rssi);
                seen.put(rec, System.currentTimeMillis());
                // 只保留最近 10 分钟的观察
                long cutoff = System.currentTimeMillis() - 10 * 60 * 1000L;
                List<String> dead = new ArrayList<String>();
                for (Map.Entry<String, Long> e : seen.entrySet()) {
                    if (e.getValue() < cutoff) dead.add(e.getKey());
                }
                for (String k : dead) seen.remove(k);
            } catch (Throwable t) {
                Log.e(TAG, "onScanResult: " + t.getMessage());
            }
        }

        @Override
        public void onScanFailed(int errorCode) {
            Log.e(TAG, "scan failed code=" + errorCode);
        }
    };

    private final Runnable reportRunnable = new Runnable() {
        @Override
        public void run() {
            if (!running) return;
            // Android 禁止在主线程做网络请求(NetworkOnMainThreadException),放到后台线程
            final long period = Prefs.scanPeriod(GatewayService.this);
            new Thread(new Runnable() {
                @Override
                public void run() {
                    reportToHA();
                }
            }, "hagateway-report").start();
            lastReport = System.currentTimeMillis();
            handler.postDelayed(this, period);
        }
    };

    private void reportToHA() {
        String host = Prefs.haHost(this);
        String token = Prefs.haToken(this);
        if (host == null || host.length() == 0 || token == null || token.length() == 0) {
            updateNotification("多模网关 · 扫描中 · 未配置 HA(设置里填地址/令牌)");
            return;
        }
        StringBuilder devices = new StringBuilder();
        synchronized (seen) {
            for (String k : seen.keySet()) devices.append(k).append(";");
        }
        String state = String.valueOf(seen.size());
        String body = String.format(Locale.US,
                "{\"state\":\"%s\",\"attributes\":{\"friendly_name\":\"lephone 多模网关\",\"device_class\":\"\",\"observed\":%d,\"devices\":\"%s\"}}",
                state, seen.size(), esc(devices.toString()));

        HttpURLConnection conn = null;
        try {
            URL url = new URL(host + "/api/states/sensor.lephone_bt_gateway");
            conn = (HttpURLConnection) url.openConnection();
            conn.setRequestMethod("POST");
            conn.setConnectTimeout(8000);
            conn.setReadTimeout(8000);
            conn.setDoOutput(true);
            conn.setRequestProperty("Authorization", "Bearer " + token);
            conn.setRequestProperty("Content-Type", "application/json");
            OutputStream os = conn.getOutputStream();
            os.write(body.getBytes("UTF-8"));
            os.flush();
            os.close();
            int code = conn.getResponseCode();
            Log.i(TAG, "HA report code=" + code + " devices=" + seen.size() + " host=" + host);
            updateNotification("多模网关 · " + seen.size() + " 个 BLE 设备 · HA " + code);
        } catch (Throwable t) {
            Log.e(TAG, "report: " + t);
            updateNotification("多模网关 · " + seen.size() + " 设备 · HA 上报失败(检查地址/令牌)");
        } finally {
            if (conn != null) conn.disconnect();
        }
    }

    private static String esc(String s) {
        if (s == null) return "";
        return s.replace("\\", "\\\\").replace("\"", "\\\"")
                .replace("\n", " ").replace("\r", " ");
    }

    private Notification buildNotification(String text) {
        Intent i = new Intent(this, MainActivity.class);
        PendingIntent pi = PendingIntent.getActivity(this, 0, i,
                PendingIntent.FLAG_UPDATE_CURRENT);
        Notification.Builder b = new Notification.Builder(this);
        return b.setSmallIcon(android.R.drawable.stat_sys_data_bluetooth)
                .setContentTitle("多模网关")
                .setContentText(text)
                .setContentIntent(pi)
                .setOngoing(true)
                .build();
    }

    private void updateNotification(String text) {
        try {
            NotificationManager nm =
                    (NotificationManager) getSystemService(Context.NOTIFICATION_SERVICE);
            nm.notify(NOTIF_ID, buildNotification(text));
        } catch (Throwable ignored) {}
    }

    @Override
    public IBinder onBind(Intent intent) {
        return null;
    }

    @Override
    public void onDestroy() {
        stopScan();
        super.onDestroy();
    }
}
