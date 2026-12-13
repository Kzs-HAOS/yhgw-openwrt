#!/usr/bin/env bash
grep -n -B12 -A6 "expected identifier before numeric constant" /tmp/rtl_build2.log | head -60
