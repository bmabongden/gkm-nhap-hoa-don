#!/usr/bin/env bash
# Tao thu muc update/ (latest.json + GKM_NhapHoaDon.exe) tu app/GKM_NhapHoaDon.exe de dua len GitHub.
# App tren may nguoi dung doc update/latest.json de biet co ban moi, tai exe, kiem tra SHA-256 roi moi cai.
# Cach dung: bash build/publish_update.sh "ghi chu ban nay"   (chay sau build/build.sh), roi commit + push thu muc update/.
# Tu 1.9.3 app khong kiem tra chu ky so nua (Khiem chon bo 29/11/2026). Neu dat bien GKM_SIGN_KEY (file khoa bi mat,
# KHONG dua len GitHub) thi van ky them truong "sig" de may con chay 1.9.0-1.9.2 nhan duoc ban moi; khong co thi bo qua.
set -euo pipefail
cd "$(dirname "$0")/.."
EXE=app/GKM_NhapHoaDon.exe
[ -f "$EXE" ] || { echo "Chua co $EXE, hay chay build/build.sh truoc"; exit 1; }
VER=$(grep -oE 'const version = "[0-9]+\.[0-9]+\.[0-9]+"' source/cmd/gkm/main.go | grep -oE '[0-9]+\.[0-9]+\.[0-9]+')
mkdir -p update
cp "$EXE" update/GKM_NhapHoaDon.exe
SHA=$(sha256sum update/GKM_NhapHoaDon.exe | cut -d' ' -f1)
SIZE=$(stat -c %s update/GKM_NhapHoaDon.exe)
NOTES=${1:-}
SIG=""
if [ -n "${GKM_SIGN_KEY:-}" ]; then
  [ -f "$GKM_SIGN_KEY" ] || { echo "Khong thay file khoa ky $GKM_SIGN_KEY"; exit 1; }
  SIG=$(cd source && GOFLAGS=-mod=vendor GOTOOLCHAIN=local CGO_ENABLED=0 go run ./cmd/gkmsign -key "$GKM_SIGN_KEY" -version "$VER" -sha "$SHA" -size "$SIZE")
fi
python3 - "$VER" "$SHA" "$SIZE" "$NOTES" "$SIG" <<'PY'
import json,sys
v,sha,size,notes,sig=sys.argv[1:6]
d={"version":v,"sha256":sha,"size":int(size),"notes":notes}
if sig: d["sig"]=sig
json.dump(d,open("update/latest.json","w",encoding="utf-8"),ensure_ascii=False,indent=2)
open("update/latest.json","a").write("\n")
PY
echo "Da tao update/latest.json (ban $VER, sha256 $SHA, $SIZE byte)"
