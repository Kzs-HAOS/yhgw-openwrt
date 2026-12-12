#!/bin/bash
set -e
S=/root/openwrt/package/kernel/rtl8192cd/src
sed -i 's/cfg80211_new_sta(priv->dev, mac, &sinfo, GFP_ATOMIC);/cfg80211_new_sta(\&priv->wdev, mac, \&sinfo, GFP_ATOMIC);/' "$S/8192cd_cfg80211.c"
sed -i 's/cfg80211_del_sta(priv->dev, mac, GFP_ATOMIC);/cfg80211_del_sta(\&priv->wdev, mac, GFP_ATOMIC);/' "$S/8192cd_cfg80211.c"
sed -i 's/cfg80211_new_sta(priv->dev, GetAddr2Ptr(pframe), &sinfo, GFP_ATOMIC);/cfg80211_new_sta(\&priv->wdev, GetAddr2Ptr(pframe), \&sinfo, GFP_ATOMIC);/' "$S/8192cd_sme.c"
grep -n "cfg80211_new_sta\|cfg80211_del_sta" "$S/8192cd_cfg80211.c" "$S/8192cd_sme.c" | grep -v "del_sta_sinfo\|del_station\|new_sta()" | head -n 20
