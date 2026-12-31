#!/usr/bin/env bash
# Nâng `latest` của game trên bản kê phiên bản tsumind.com (APP_INTEGRITY.md mục 2.1.3) bằng token OIDC ngắn hạn của GitHub Actions,
# không có bí mật dài hạn. Tệp khung: sửa ở tsumind-game-kit/khung/, không sửa ở repo game.
#
# Mỗi nền tảng trong `platforms` của app-integrity.json một kênh riêng: Android ở `github`, Windows ở `windows` (ADR-0005 game-kit).
# Nền tảng nào đủ tệp thì nâng nền tảng đó, không chờ nhau.
#
# Bất biến: chỉ nâng khi MỌI tệp của bản đó tải được ở game.tsumind.com (tệp cài và mô tả gói đã ký). Nâng sớm hơn là
# khoá người chơi trong khi chưa có gì để tải. Chưa đủ tệp thì bỏ qua, mã 0. Chạy lại bao nhiêu lần cũng an toàn.
#
#   bash tools/nang-latest.sh [phiên bản] [--thu]     # bỏ trống = version ở app/pubspec.yaml; --thu = chỉ kiểm tệp, không nâng
set -euo pipefail
thu=0; V=""
for a in "$@"; do case "$a" in --thu) thu=1 ;; "") ;; *) V="$a" ;; esac; done
SP=$(python3 -I -c 'import json; print(json.load(open("app-integrity.json"))["product"])')
[ -n "$V" ] || V=$(awk '/^version:/{sub(/\+.*/, "", $2); print $2; exit}' app/pubspec.yaml)
[[ "$SP" =~ ^[a-z0-9-]+$ && "$V" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "Mã sản phẩm hoặc phiên bản sai khuôn: '$SP' '$V'" >&2; exit 2; }

NEN=$(python3 -I -c 'import json; print(" ".join(sorted(json.load(open("app-integrity.json"))["platforms"])))')
TAI=https://game.tsumind.com/tai
ra=$(mktemp); trap 'rm -f "$ra"' EXIT

nang() { # <android|windows>; mã 0 = đã nâng hoặc chưa phát hành đủ, 1 = lỗi
  local KENH GOI abi t ma jwt than lan
  local tep=()
  case "$1" in
    windows)
      KENH=windows; GOI="tsumind-${SP}_${V}_windows-x64-setup.exe"
      tep=("$GOI" "tsumind-${SP}_${V}_update-windows-x64.json" "tsumind-${SP}_${V}_update-windows-x64.json.sig") ;;
    android)
      KENH=github; GOI="tsumind-$SP-$V-arm64-v8a.apk"
      for abi in arm64-v8a armeabi-v7a; do
        tep+=("tsumind-$SP-$V-$abi.apk" "tsumind-${SP}_${V}_update-android-$abi.json" "tsumind-${SP}_${V}_update-android-$abi.json.sig")
      done ;;
    *) echo "Nền tảng chưa hỗ trợ: '$1'" >&2; return 1 ;;
  esac
  for t in "${tep[@]}"; do
    ma=$(curl -sS -o /dev/null -w '%{http_code}' --retry 3 --max-time 60 -I "$TAI/$t") || ma=000
    case "$ma" in
      200) echo "có $t" ;;
      404) echo "BỎ QUA $1: $SP $V chưa phát hành đủ, thiếu $t"; return 0 ;;
      *) echo "Không kiểm được $t (HTTP $ma)" >&2; return 1 ;;
    esac
  done
  if [ "$thu" = 1 ]; then echo "THỬ: $SP $V $1 đủ tệp, không nâng."; return 0; fi

  [ -n "${ACTIONS_ID_TOKEN_REQUEST_URL:-}" ] || { echo "Chỉ nâng được trong GitHub Actions (id-token: write)." >&2; return 1; }
  [ "${DIEM_NANG:-}" = https://tsumind.com/api/versions/raise-oidc/ ] || { echo "DIEM_NANG thiếu hoặc khác địa chỉ đã định." >&2; return 1; }
  # Token và header đi qua stdin của curl (-H @-), không nằm trong tham số tiến trình. Mỗi kênh xin token riêng: token chỉ dùng một lần.
  jwt=$(printf 'Authorization: bearer %s\n' "$ACTIONS_ID_TOKEN_REQUEST_TOKEN" \
    | curl -sSf --retry 3 --max-time 30 -H @- "$ACTIONS_ID_TOKEN_REQUEST_URL&audience=https%3A%2F%2Ftsumind.com%2Fapi%2Fversions%2Fraise-oidc" \
    | python3 -I -c 'import json, sys; print(json.load(sys.stdin)["value"])') || { echo "Không lấy được token OIDC." >&2; return 1; }
  echo "::add-mask::$jwt"
  than="{\"latest\":\"$V\",\"url\":\"$TAI/$GOI\"}"
  # Không theo chuyển hướng (APP_INTEGRITY.md 2.1.2): token không được đi sang địa chỉ khác.
  ma=$(printf 'x-versions-oidc: %s\n' "$jwt" \
    | curl -sS -o "$ra" -w '%{http_code}' --max-time 120 -X POST -H @- -H 'content-type: application/json' --data "$than" \
        "${DIEM_NANG}$SP/$KENH") || ma=000
  case "$ma" in
    2??) echo "ĐÃ NÂNG $SP $KENH -> $V" ;;
    409) grep -q '"version_not_newer"' "$ra" || { echo "Máy chủ từ chối (409): $(head -c 300 "$ra")" >&2; return 1; }
         echo "Bản kê đã ở $V hoặc cao hơn." ;;
    *) echo "Nâng lỗi (HTTP $ma): $(head -c 300 "$ra")" >&2; return 1 ;;
  esac
  # Đọc lại bản kê công khai: máy chủ nhận chưa đủ, người chơi phải thấy được. Không dùng nang-ban-ke.py --kiem-sau vì script đó
  # chỉ nhận số bản YY.M.DDNN, game dùng a.b.c.
  for lan in 1 2 3 4 5 6; do
    if curl -sSf --max-time 30 "$BAN_KE" | python3 -I -c '
import json, sys
sp, v, kenh = sys.argv[1:]
c = json.load(sys.stdin).get("products", {}).get(sp, {}).get("channels", {}).get(kenh, {}).get("latest")
print(f"bản kê công khai: {sp} {kenh} latest = {c}")
so = lambda x: [int(n) for n in x.split(".")]
sys.exit(0 if c and so(c) >= so(v) else 1)' "$SP" "$V" "$KENH"; then return 0; fi
    [ "$lan" = 6 ] || sleep 60
  done
  echo "Đã gửi nhưng bản kê công khai chưa thấy $V ở kênh $KENH sau 5 phút." >&2
  return 1
}

BAN_KE=https://tsumind.com/.well-known/tsudev/versions.json # TMNC-EXCEPTION: XD-0062, đường dẫn cố định
hong=0
for n in $NEN; do nang "$n" || hong=1; done
exit "$hong"
