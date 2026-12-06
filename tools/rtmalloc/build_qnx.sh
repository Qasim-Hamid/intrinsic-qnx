#!/usr/bin/env bash
# Cross-builds librtmalloc.so and rtmalloc_test for QNX x86_64 into build/rtmalloc.
set -euo pipefail
ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)
# shellcheck disable=SC1090
source "${QNX_SDP_ENV:-$HOME/qnx800_2/qnxsdp-env.sh}" >/dev/null
OUT="$ROOT/build/rtmalloc"; mkdir -p "$OUT"
qcc -Vgcc_ntox86_64 -O1 -g -Wall -Werror -shared -fPIC -o "$OUT/librtmalloc.so" "$ROOT/tools/rtmalloc/rtmalloc_preload.c" -lunwind -lbacktrace
qcc -Vgcc_ntox86_64 -O0 -g -Wall -o "$OUT/rtmalloc_test" "$ROOT/tools/rtmalloc/rtmalloc_test.c"
ntox86_64-readelf -d "$OUT/librtmalloc.so" | grep NEEDED
