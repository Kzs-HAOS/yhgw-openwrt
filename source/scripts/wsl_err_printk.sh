#!/usr/bin/env bash
grep -n -B6 -A12 "implicit declaration of function 'printk'" /tmp/rtl_build2.log | head -50
