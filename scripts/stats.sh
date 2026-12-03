#!/bin/sh
# Prints one line: "<cpu_total> <cpu_idle> <mem_total_kb> <mem_avail_kb> <temp_c> <gpu_pct>"
# Called every couple of seconds by services/SystemStats.qml. Needs only /proc and /sys
# (+ nvidia-smi if an NVIDIA GPU is present).

read -r _ user nice system idle iowait irq softirq steal _ < /proc/stat
total=$((user + nice + system + idle + iowait + irq + softirq + steal))
idle_all=$((idle + iowait))

mem_total=$(awk '/^MemTotal:/ {print $2}' /proc/meminfo)
mem_avail=$(awk '/^MemAvailable:/ {print $2}' /proc/meminfo)

# CPU temperature: prefer k10temp/coretemp/zenpower hwmon, fall back to thermal_zone0
temp=0
for h in /sys/class/hwmon/hwmon*; do
    case "$(cat "$h/name" 2>/dev/null)" in
        k10temp|coretemp|zenpower|cpu_thermal)
            t=$(cat "$h/temp1_input" 2>/dev/null) && [ -n "$t" ] && temp=$((t / 1000)) && break ;;
    esac
done
if [ "$temp" -eq 0 ] && [ -r /sys/class/thermal/thermal_zone0/temp ]; then
    temp=$(( $(cat /sys/class/thermal/thermal_zone0/temp) / 1000 ))
fi

# GPU busy %: AMD/Intel expose gpu_busy_percent; NVIDIA needs nvidia-smi
gpu=0
for f in /sys/class/drm/card*/device/gpu_busy_percent; do
    [ -r "$f" ] && gpu=$(cat "$f") && break
done
if [ "$gpu" -eq 0 ] && command -v nvidia-smi >/dev/null 2>&1; then
    gpu=$(nvidia-smi --query-gpu=utilization.gpu --format=csv,noheader,nounits 2>/dev/null | head -n1 | tr -d ' ')
    [ -z "$gpu" ] && gpu=0
fi

echo "$total $idle_all $mem_total $mem_avail $temp $gpu"
