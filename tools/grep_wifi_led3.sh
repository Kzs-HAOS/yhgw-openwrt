#!/bin/bash
D=/root/gpl_src/rtl8192cd
grep -rn 'BSP_GPIO_PIN_E1\|BSP_GPIO_PIN_E' "$D" | head -20
echo '=== context 170-210 ==='
sed -n '150,215p' "$D/linux-5.10.x/drivers/net/wireless/realtek/rtl8192cd/8192cd_led.c"
