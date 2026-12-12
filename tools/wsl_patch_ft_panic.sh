#!/bin/bash
# YHGW RTL9607C / rtl8192cd 6.18: fix 802.11r/FT-triggered panic
#
# Root cause (confirmed from serial Oops 2026-12-09):
#   UpdateBBRFVal88XX_AC() -> config_phydm_switch_band_8822b(&Adapter->pshare->_dmODM)
#   -> config_phydm_read_rf_reg_8822b() -> odm_get_bb_reg()
#   -> phy_query_bb_reg(dm->priv, ...)
#   With dm->priv == NULL this dereferences address 0xd5c (BadVA 00000d5c).
#
# Fix (two layers):
#   1. Before any PHY API call in UpdateBBRFVal88XX_AC(), restore dm->priv
#      from the live adapter if it is NULL.
#   2. Guard odm_get_bb_reg()/odm_set_bb_reg() against a NULL dm/priv so
#      other call sites cannot panic either.
#
# Idempotent: safe to run repeatedly. Original files are backed up once.

set -e
SRC="$HOME/openwrt/package/kernel/rtl8192cd/src"
F1="$SRC/WlanHAL/RTL88XX/Hal88XXPhyCfg.c"
F2="$SRC/phydm/phydm_interface.c"

[ -f "$F1" ] || { echo "MISSING $F1"; exit 1; }
[ -f "$F2" ] || { echo "MISSING $F2"; exit 1; }

# ---- patch 1: self-heal dm->priv before switch band/channel ----
if grep -q 'YHGW_FT_PANIC_FIX' "$F1"; then
    echo "[1/2] Hal88XXPhyCfg.c already patched"
else
    cp -f "$F1" "$F1.bak.ftpanic"
    python3 - "$F1" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8', errors='surrogateescape').read()
old = """		//eric-8822 ?? what shall MAC do during swchnl??
		config_phydm_switch_band_8822b((&(Adapter->pshare->_dmODM)), val);
		config_phydm_switch_channel_8822b((&(Adapter->pshare->_dmODM)), val);
		return;"""
new = """		//eric-8822 ?? what shall MAC do during swchnl??
		/* YHGW_FT_PANIC_FIX: on the secondary wlan interface _dmODM.priv can
		 * be NULL.  odm_get_bb_reg() (ODM_AP) calls phy_query_bb_reg(dm->priv)
		 * and dereferences a NULL pointer, causing BadVA 0xd5c on 802.11r FT
		 * channel switch.  Restore it from the live adapter first. */
		{
			struct dm_struct *dm = &(Adapter->pshare->_dmODM);
			if (!dm->priv)
				dm->priv = Adapter;
			config_phydm_switch_band_8822b(dm, val);
			config_phydm_switch_channel_8822b(dm, val);
		}
		return;"""
if old not in s:
    raise SystemExit("PATTERN NOT FOUND in Hal88XXPhyCfg.c")
open(p, 'w', encoding='utf-8', errors='surrogateescape').write(s.replace(old, new, 1))
PYEOF
    echo "[1/2] Hal88XXPhyCfg.c patched"
fi

# ---- patch 2: defensive NULL checks in phydm BB accessors ----
if grep -q 'YHGW_FT_PANIC_FIX' "$F2"; then
    echo "[2/2] phydm_interface.c already patched"
else
    cp -f "$F2" "$F2.bak.ftpanic"
    python3 - "$F2" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8', errors='surrogateescape').read()
old = """u32 odm_get_bb_reg(struct dm_struct *dm, u32 reg_addr, u32 bit_mask)
{
#if (DM_ODM_SUPPORT_TYPE & (ODM_AP))
	return phy_query_bb_reg(dm->priv, reg_addr, bit_mask);"""
new = """u32 odm_get_bb_reg(struct dm_struct *dm, u32 reg_addr, u32 bit_mask)
{
	/* YHGW_FT_PANIC_FIX: never dereference a NULL dm/priv. */
	if (!dm || !dm->priv)
		return 0;
#if (DM_ODM_SUPPORT_TYPE & (ODM_AP))
	return phy_query_bb_reg(dm->priv, reg_addr, bit_mask);"""
if old not in s:
    raise SystemExit("PATTERN NOT FOUND in phydm_interface.c")
s = s.replace(old, new, 1)
# guard odm_set_bb_reg as well (its body starts with phy_set_bb_reg in AP mode)
old2 = """void odm_set_bb_reg(struct dm_struct *dm, u32 reg_addr, u32 bit_mask, u32 data)
{
#if (DM_ODM_SUPPORT_TYPE & (ODM_AP))"""
new2 = """void odm_set_bb_reg(struct dm_struct *dm, u32 reg_addr, u32 bit_mask, u32 data)
{
	/* YHGW_FT_PANIC_FIX: never dereference a NULL dm/priv. */
	if (!dm || !dm->priv)
		return;
#if (DM_ODM_SUPPORT_TYPE & (ODM_AP))"""
if old2 not in s:
    raise SystemExit("PATTERN NOT FOUND for odm_set_bb_reg")
s = s.replace(old2, new2, 1)
open(p, 'w', encoding='utf-8', errors='surrogateescape').write(s)
PYEOF
    echo "[2/2] phydm_interface.c patched"
fi

echo "=== verify ==="
grep -n 'YHGW_FT_PANIC_FIX' "$F1" "$F2"
echo "DONE"
