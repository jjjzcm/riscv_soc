#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
out=build/DV-001
mkdir -p "$out"
exec > >(tee "$out/regression.log") 2>&1
ulimit -c 0

blocked() { echo "BLOCKED DV-001: $*"; exit 2; }
for tool in verilator make; do
    command -v "$tool" >/dev/null || blocked "missing $tool"
done
# Match the C++20 toolchain used by the CPU-001 regression on the lab host.
cxx=${CXX:-g++}
if [[ ( $cxx == g++ || $cxx == /usr/bin/g++ ) && -x /opt/rh/gcc-toolset-13/root/usr/bin/g++ ]]; then
    cxx=/opt/rh/gcc-toolset-13/root/usr/bin/g++
fi
command -v "$cxx" >/dev/null || blocked "missing $cxx"
verilator --version
"$cxx" --version | head -n 1
printf '#include <coroutine>\nint main() {}\n' | "$cxx" -x c++ -std=c++20 -fsyntax-only - || blocked 'C++20 coroutines unavailable'
if [[ $("$cxx" -print-file-name=libatomic.so) == libatomic.so && -f /usr/lib64/libatomic.so.1 ]]; then
    ln -sf /usr/lib64/libatomic.so.1 "$out/libatomic.so"
    export LIBRARY_PATH="$PWD/$out${LIBRARY_PATH:+:$LIBRARY_PATH}"
fi

args=(--timing --timescale 1ns/1ps -Wall --top-module tb_base_smoke
      verification/tb/tb_base.sv verification/tb/tb_base_smoke.sv)
trap 'echo "FAIL DV-001: $BASH_COMMAND"' ERR
verilator --lint-only "${args[@]}"
echo 'PASS: lint'
verilator --binary "${args[@]}" --Mdir "$out/obj" -CFLAGS -std=c++20 \
    -MAKEFLAGS "CXX=$cxx LINK=$cxx" -j 2
sim="$out/obj/Vtb_base_smoke"
"$sim" 2>&1 | tee "$out/smoke.log"
[[ $(grep -Fxc 'PASS DV-001' "$out/smoke.log") == 1 ]]

# Only a failure of this simulation with the expected diagnostic counts.
rc=0
"$sim" +expect_timeout > "$out/timeout.log" 2>&1 || rc=$?
cat "$out/timeout.log"
echo "Timeout simulation exit=$rc"
if (( rc == 0 )) || ! grep -Fq 'FAIL DV-001: timeout after 25 ns' "$out/timeout.log" ||
    grep -Fq 'PASS DV-001' "$out/timeout.log"; then
    echo 'FAIL DV-001: unexpected timeout test result'
    exit 1
fi
echo 'PASS: expected timeout confirmed'
