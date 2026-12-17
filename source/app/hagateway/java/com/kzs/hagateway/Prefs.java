package com.kzs.hagateway;

import android.content.Context;
import android.content.SharedPreferences;

/** 模式状态持久化。Gateway=多模网关模式, Phone=智能手机模式。 */
public final class Prefs {
    private static final String P = "hagateway";
    public static final String KEY_MODE = "mode";           // "gateway" | "phone"
    public static final String KEY_HA_HOST = "ha_host";     // HomeAssistant 地址, 如 http://10.0.0.254:8123
    public static final String KEY_HA_TOKEN = "ha_token";   // HA 长期访问令牌
    public static final String KEY_SCAN_PERIOD = "scan_ms"; // 扫描上报周期(ms)

    public static SharedPreferences get(Context c) {
        return c.getSharedPreferences(P, Context.MODE_PRIVATE);
    }

    public static boolean isGateway(Context c) {
        return "gateway".equals(get(c).getString(KEY_MODE, "phone"));
    }

    public static void setMode(Context c, boolean gateway) {
        get(c).edit().putString(KEY_MODE, gateway ? "gateway" : "phone").commit();
    }

    public static String haHost(Context c) {
        return get(c).getString(KEY_HA_HOST, "http://10.0.0.254:8123");
    }

    public static String haToken(Context c) {
        return get(c).getString(KEY_HA_TOKEN, "");
    }

    public static long scanPeriod(Context c) {
        return get(c).getLong(KEY_SCAN_PERIOD, 60000L);
    }
}
