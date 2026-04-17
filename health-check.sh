#!/bin/bash

OUT="$HOME/health-report.txt"

echo "System Health Report - $(date)" > "$OUT"
echo "=====================================" >> "$OUT"

{
echo "===== FAILED SERVICES ====="
systemctl --failed

echo -e "\n===== CRITICAL LOGS ====="
journalctl -p 3 -xb --no-pager | head -n 50

echo -e "\n===== BROKEN PACKAGES ====="
pacman -Qk 2>/dev/null | grep -Ev "0 missing files|0 altered files" || echo "No package file issues found."

echo -e "\n===== DEEP PACKAGE INTEGRITY ====="
if command -v sudo >/dev/null 2>&1; then
	sudo -n pacman -Qkk 2>&1 | grep -E "warning|error|altered" || echo "No warnings/errors/altered files found (or no output)."
else
	echo "sudo not found; skipping deep package integrity check."
fi

echo -e "\n===== ORPHANS ====="
pacman -Qtdq

echo -e "\n===== DISK USAGE ====="
df -h

echo -e "\n===== DMESG ERRORS ====="
dmesg -l err,warn | tail -n 50

echo -e "\n===== BATTERY HEALTH ====="
if command -v upower >/dev/null 2>&1; then
	BAT_PATH=$(upower -e | grep 'BAT' | head -n 1)
	if [ -n "$BAT_PATH" ]; then
		upower -i "$BAT_PATH" | grep -E "state|percentage|capacity"
	else
		echo "No battery detected."
	fi
else
	echo "upower not found; skipping battery health."
fi

echo -e "\n===== SECURITY STATUS ====="
if command -v bootctl >/dev/null 2>&1; then
	bootctl status | grep -E "Secure Boot|Setup Mode" || echo "No Secure Boot lines found."
else
	echo "bootctl not found; skipping security status."
fi

echo -e "\n===== DISK SMART STATUS ====="
if command -v smartctl >/dev/null 2>&1; then
	smartctl -H /dev/nvme0n1 | grep "test result" || echo "SMART check returned no test result line."
else
	echo "smartctl not found; skipping SMART status."
fi

echo -e "\n===== MEMORY USAGE ====="
free -h
echo "Zswap Status:"
if [ -r /sys/kernel/debug/zswap/stored_pages ]; then
	cat /sys/kernel/debug/zswap/stored_pages
else
	echo "zswap debug data not accessible (mount debugfs or run with elevated privileges)."
fi

} >> "$OUT" 2>&1

echo "Report saved to $OUT"
