#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
out=build/CPU-004
mkdir -p "$out"
exec > >(tee "$out/regression.log") 2>&1
ulimit -c 0

blocked() { echo "BLOCKED CPU-004: $*"; exit 2; }
for tool in verilator make awk; do
    command -v "$tool" >/dev/null || blocked "missing $tool"
done
# The lab host has GCC 8 by default. Verilator --timing needs C++20 coroutines.
cxx=${CXX:-g++}
if [[ ( $cxx == g++ || $cxx == /usr/bin/g++ ) && -x /opt/rh/gcc-toolset-13/root/usr/bin/g++ ]]; then
    cxx=/opt/rh/gcc-toolset-13/root/usr/bin/g++
fi
command -v "$cxx" >/dev/null || blocked "missing $cxx"
verilator --version
"$cxx" --version | head -n 1
printf '#include <coroutine>\nint main() {}\n' | "$cxx" -x c++ -std=c++20 -fsyntax-only - || blocked 'C++20 coroutines unavailable'

image=software/CPU-004_smoke.hex
if ! awk 'length != 8 || /[^[:xdigit:]]/ {exit 1} END {if (NR != 5) exit 1}' "$image"; then
    echo "FAIL CPU-004: expected five 32-bit hex words in $image"
    exit 1
fi

args=(--timing --timescale 1ns/1ps -Wall --top-module tb_cpu_top
      rtl/core/cpu_top.sv rtl/core/pc.sv rtl/memory/itcm.sv
      rtl/core/decoder.sv rtl/core/alu.sv rtl/core/regfile.sv
      verification/tb/tb_base.sv verification/tb/tb_cpu_top.sv)
trap 'echo "FAIL CPU-004: $BASH_COMMAND"' ERR
verilator --lint-only "${args[@]}"
echo 'PASS: lint'
# Some GCC toolsets only provide the versioned libatomic runtime.
if [[ $("$cxx" -print-file-name=libatomic.so) == libatomic.so && -f /usr/lib64/libatomic.so.1 ]]; then
    ln -sf /usr/lib64/libatomic.so.1 "$out/libatomic.so"
    export LIBRARY_PATH="$PWD/$out${LIBRARY_PATH:+:$LIBRARY_PATH}"
fi
verilator --binary "${args[@]}" --Mdir "$out/obj" -CFLAGS -std=c++20 \
    -MAKEFLAGS "CXX=$cxx LINK=$cxx" -j 2
trap - ERR
"$out/obj/Vtb_cpu_top" 2>&1 | tee "$out/simulation.log"
if [[ $(grep -Fxc 'PASS CPU-004' "$out/simulation.log") != 1 ]]; then
    echo 'FAIL CPU-004: expected exactly one final pass marker'
    exit 1
fi
