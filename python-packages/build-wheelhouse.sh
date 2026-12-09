#!/bin/bash
# Builds the "wheelhouse": every Python package the RCB runtime needs, as ready-made files (wheels) for the robot
# box (Python 3.11, arm64, Ubuntu 24.04). The image build installs the runtime's .venv from this folder alone, so
# a robot never downloads or compiles a package.
#
# Run it on arm64 Ubuntu 24.04 with python3.11, python3.11-venv, python3.11-dev and build-essential installed
# (GitHub's ubuntu-24.04-arm runner does it: the first job of .github/workflows/build.yml):
#
#   python-packages/build-wheelhouse.sh [OUT_DIR]        # default: out/wheelhouse
#
# Three packages are why this exists (measured on the first card, 2026-12-09: the runtime's scripts/install.sh
# does not finish on a fresh system):
#   pinokin   not on PyPI. Its wheel comes from the author's GitHub release, checked against extra-wheels.txt.
#   ruckig    source only on PyPI, and its build needs an older scikit-build-core (build-constraints.txt).
#   toppra    source only on PyPI.
#
# The runtime and its commit come from the par6 profile (image_builder/data/par6/config.ini), so the image and its
# packages are always made for the same requirements.txt.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="$(dirname "$HERE")"
OUT="${1:-$REPO/out/wheelhouse}"
WORK="${WORK_DIR:-$REPO/cache/wheelhouse-work}"
PY="${PYTHON:-python3.11}"

if [ "$(uname -m)" != "aarch64" ]; then
    echo "this builds arm64 packages: run it on an arm64 machine (found $(uname -m))" >&2
    exit 1
fi
case "$OUT" in ""|"/") echo "bad output folder: '$OUT'" >&2; exit 1 ;; esac

cfg() {     # one value of the [env] section of the par6 profile
    "$PY" -I -c '
import configparser, sys
c = configparser.ConfigParser()
c.optionxform = str
c.read(sys.argv[1])
print(c["env"][sys.argv[2]])
' "$REPO/image_builder/data/par6/config.ini" "$1"
}
URL="$(cfg RCB_RUNTIME_URL)"
REF="$(cfg RCB_RUNTIME_REF)"

rm -rf "$WORK" "$OUT"
mkdir -p "$WORK/extra" "$OUT"
OUT="$(cd "$OUT" && pwd)"

echo "== 1. the runtime's requirements.txt at $REF"
git init -q "$WORK/runtime"
git -C "$WORK/runtime" fetch -q --depth 1 "$URL" "$REF"
git -C "$WORK/runtime" checkout -q FETCH_HEAD
REQ="$WORK/runtime/requirements.txt"
echo "   $(grep -c -E '^[A-Za-z0-9]' "$REQ") pinned packages"

echo "== 2. the wheels that are not on PyPI"
while read -r sha url; do
    case "$sha" in ""|"#"*) continue ;; esac
    f="$WORK/extra/$(basename "$url")"
    wget -q -O "$f" "$url"
    echo "$sha  $f" | sha256sum --check -
done < "$HERE/extra-wheels.txt"

echo "== 3. download or build every wheel"
"$PY" -m venv "$WORK/venv"
"$WORK/venv/bin/python" -m pip install -q --upgrade pip wheel
"$WORK/venv/bin/python" -m pip --version
# pip and wheel themselves too: the runtime's install.sh upgrades both before it installs anything
"$WORK/venv/bin/python" -m pip wheel -q -w "$OUT" pip wheel
"$WORK/venv/bin/python" -m pip wheel \
    --build-constraint "$HERE/build-constraints.txt" \
    --find-links "$WORK/extra" \
    -r "$REQ" -w "$OUT"

echo "== 4. prove it: a fresh .venv from this folder alone (--no-index: nothing may come from the network)"
"$PY" -m venv "$WORK/verify"
"$WORK/verify/bin/python" -m pip install -q --no-index --find-links "$OUT" --upgrade pip wheel
"$WORK/verify/bin/python" -m pip install -q --no-index --find-links "$OUT" -r "$REQ"
"$WORK/verify/bin/python" -c '
import importlib
for name in ("numpy", "scipy", "ruckig", "toppra", "pinocchio", "coal", "pinokin", "roboticstoolbox",
             "spatialmath", "zmq", "can", "nicegui", "psutil", "serial", "PIL"):
    importlib.import_module(name)
    print("   import ok:", name)
'
echo "   $("$WORK/verify/bin/python" -m pip list 2>/dev/null | tail -n +3 | wc -l) packages installed"

echo "== 5. the list"
( cd "$OUT" && sha256sum -- *.whl > SHA256SUMS )
cat > "$OUT/MANIFEST.txt" <<EOF
RCB wheelhouse: the Python packages of the RCB runtime, ready to install without a network
runtime:           $URL @ $REF
requirements.txt:  sha256 $(sha256sum "$REQ" | cut -d' ' -f1)
python:            $("$PY" --version 2>&1), $(uname -m), $(ldd --version | head -1)
pip:               $("$WORK/venv/bin/python" -m pip --version | cut -d' ' -f2)
built:             $(date -u +%Y-%m-%dT%H:%M:%SZ)
wheels:            $(find "$OUT" -maxdepth 1 -name '*.whl' | wc -l)
compiled here:     $(cd "$OUT" && ls | grep -E -- '-linux_aarch64\.whl$' | tr '\n' ' ')
not from PyPI:     $(cd "$WORK/extra" && ls | tr '\n' ' ')
install with:      python3.11 -m venv .venv && .venv/bin/python -m pip install --no-index --find-links <this folder> -r requirements.txt
EOF
cat "$OUT/MANIFEST.txt"
du -sh "$OUT"
