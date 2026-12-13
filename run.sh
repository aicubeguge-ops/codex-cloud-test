#!/usr/bin/env bash
set -eu
root=$(cd "$(dirname "$0")" && pwd)
out=$(mktemp -d "$root/results.XXXXXXXX")
echo "Logs: $out"
cd "$out"
{
  date -u
  uname -srmo
  cat /etc/os-release
  lscpu
  grep MHz /proc/cpuinfo
  free -b
  df -BT1 / /tmp .
  systemd-detect-virt || true
  for f in cpu.max cpuset.cpus.effective memory.max memory.current memory.swap.max cpu.stat; do
    echo "$f"
    cat "/sys/fs/cgroup/$f" || true
  done
  ls /dev/dri /dev/kfd /dev/nvidia* || true
  for tool in nvidia-smi rocminfo nvcc; do command -v "$tool" || true; done
  gcc --version || true
  python3 --version || true
} >hardware.log 2>&1
run() {
  local label=$1 i
  shift
  for i in 1 2 3; do
    echo "$label $i"
    if ! "$@" >"$label-$i.log" 2>&1; then
      echo "$label $i failed, see log" >&2
      failed=1
    fi
  done
}
failed=0
for n in 1 4 5; do
  run "cpu$n" sysbench cpu --cpu-max-prime=20000 --threads="$n" --time=8 run
  cat /sys/fs/cgroup/cpu.stat >"after$n.log" || true
done
if [[ -f "$root/stream.c" ]] && gcc -O3 -march=native -fopenmp -DSTREAM_ARRAY_SIZE=20000000 -DNTIMES=10 "$root/stream.c" -o stream; then
  run stream env OMP_NUM_THREADS=4 OMP_PROC_BIND=true ./stream
  rm -f ./stream
else
  echo 'Missing stream.c or compiler failure' >&2
  failed=1
fi
run rsa openssl speed -elapsed -seconds 3 rsa4096
run zip16 7z b 1 -mmt4 -md24
run video ffmpeg -nostdin -benchmark -nostats -f lavfi -i testsrc2=size=1920x1080:rate=30 -frames:v 300 -c:v libx264 -threads 4 -preset medium -crf 23 -pix_fmt yuv420p -f null -
run zip32multi 7z b 1 -mmt4 -md25
run zip32single 7z b 1 -mmt1 -md25
run blender blender -b --factory-startup -t 4 --python-exit-code 1 -P "$root/scene.py"
python3 "$root/disk.py" >disk.csv || failed=1
if [[ -n "${GEEKBENCH_BIN:-}" ]]; then
  run geekbench timeout 600 "$GEEKBENCH_BIN" --cpu
fi
exit "$failed"
