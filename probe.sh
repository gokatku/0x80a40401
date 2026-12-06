#!/usr/bin/env bash
# gokatku/0x80a40401 - диагностика домашней сети для Xbox (0x80a40401)
# Лицензия: MIT. Права root не нужны. Ваш домашний IP никуда не отправляется.
# Методика: https://github.com/gokatku/0x80a40401/blob/main/METHODOLOGY.md

set -u

TARGET_HOST="xsts.auth.xboxlive.com"
API_URL="https://gokatku.com/api/dns-board"

has_cmd() { command -v "$1" >/dev/null 2>&1; }

if ! has_cmd dig && ! has_cmd nslookup; then
  echo "Ошибка: нужны dig или nslookup." >&2
  exit 1
fi

is_ms_asn() {
  case "$1" in
    8075|8068|8069|12076|20940|16625|16509|13335) return 0 ;;
    *) return 1 ;;
  esac
}

resolve_ipv4() {
  local name="$1" server="$2" timeout="${3:-3}"
  if has_cmd dig; then
    dig +short +time="$timeout" +tries=1 "@$server" "$name" A 2>/dev/null \
      | grep -E '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$' || true
  else
    nslookup -type=A -timeout="$timeout" -retry=1 "$name" "$server" 2>/dev/null \
      | awk '/^Address: / && NR>2 {print $2}' \
      | grep -E '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$' || true
  fi
}

lookup_asn() {
  local ip="$1" rev ns out asn
  rev=$(echo "$ip" | awk -F. '{print $4"."$3"."$2"."$1}')
  for ns in 77.88.8.8 8.8.8.8; do
    if has_cmd dig; then
      out=$(dig +short +time=3 +tries=1 "@$ns" "${rev}.origin.asn.cymru.com" TXT 2>/dev/null | head -n 1 || true)
    else
      out=$(nslookup -type=TXT -timeout=3 -retry=1 "${rev}.origin.asn.cymru.com" "$ns" 2>/dev/null \
        | grep -oE '"[0-9]+ \|[^"]*"' | head -n 1 || true)
    fi
    asn=$(echo "$out" | tr -d '"' | awk -F'|' '{print $1}' | awk '{print $1}')
    if [[ "$asn" =~ ^[0-9]+$ ]]; then
      echo "$asn"
      return 0
    fi
  done
  return 1
}

test_xbox_tls() {
  local ip="$1"
  if ! has_cmd openssl; then
    return 0
  fi
  local out
  if has_cmd timeout; then
    out=$(timeout 5 openssl s_client -connect "${ip}:443" -servername "$TARGET_HOST" -verify_return_error </dev/null 2>&1 || true)
  elif has_cmd perl; then
    out=$(perl -e 'alarm 5; exec @ARGV' openssl s_client -connect "${ip}:443" -servername "$TARGET_HOST" -verify_return_error </dev/null 2>&1 || true)
  else
    out=$(openssl s_client -connect "${ip}:443" -servername "$TARGET_HOST" -verify_return_error </dev/null 2>&1 || true)
  fi
  echo "$out" | grep -q "Verify return code: 0 (ok)"
}

now_ms() {
  if has_cmd python3; then
    python3 -c 'import time; print(int(time.time()*1000))'
  elif has_cmd perl; then
    perl -MTime::HiRes=time -e 'printf "%d\n", time()*1000'
  else
    echo "$(( $(date +%s) * 1000 ))"
  fi
}

detect_ipv6() {
  local v6=""
  if [[ "$(uname -s)" == "Darwin" ]]; then
    v6=$(scutil --dns 2>/dev/null | grep -E 'nameserver\[[0-9]+\] : [0-9a-fA-F:]+:' | grep -v 'fe80' | head -n 1 || true)
    if [[ -z "$v6" ]]; then
      v6=$(ifconfig 2>/dev/null | awk '/inet6 / {print $2}' | grep -Ev '^(::1|fe80|fc|fd)' | head -n 1 || true)
    fi
  else
    v6=$(grep -E '^nameserver[[:space:]]+[0-9a-fA-F:]+:' /etc/resolv.conf 2>/dev/null | head -n 1 || true)
    if [[ -z "$v6" ]] && has_cmd ip; then
      v6=$(ip -6 addr show scope global 2>/dev/null | grep 'inet6 ' | head -n 1 || true)
    fi
  fi
  [[ -n "$v6" ]]
}

echo ""
echo "=== Диагностика Xbox DNS (0x80a40401) ==="
echo "Цель: $TARGET_HOST | Запускать в той же Wi-Fi/LAN-сети, что и консоль"
echo ""

HAS_IPV6="NO"
if detect_ipv6; then
  HAS_IPV6="YES"
  echo "[!] IPv6: обнаружен глобальный IPv6 или IPv6-DNS"
  echo "    Сам по себе IPv6 не доказывает сбой, но если роутер отдает IPv6-DNS провайдера,"
  echo "    Xbox может игнорировать введенные вручную IPv4 DNS."
else
  echo "[OK] IPv6: глобальные IPv6-DNS не обнаружены"
fi

# Прямой тест прозрачного перехвата UDP/53 (RFC 5737 TEST-NET-3 не должен отвечать)
TRAP_ANS=$(resolve_ipv4 "example.com" "203.0.113.53" 2)
HIJACK_DIRECT="NO"
if [[ -n "$TRAP_ANS" ]]; then
  HIJACK_DIRECT="YES"
  echo "[!] Перехват UDP/53 (прямой тест): ДА! 203.0.113.53:53 вернул $(echo "$TRAP_ANS" | tr '\n' ' ')"
else
  echo "[OK] Перехват UDP/53 (прямой тест 203.0.113.53): таймаут как в норме"
fi

# Опционально подтягиваем свежий статус из Москвы для сверки
MOSCOW_JSON=""
if has_cmd curl; then
  MOSCOW_JSON=$(curl -fsS --max-time 4 "$API_URL" 2>/dev/null || true)
fi

moscow_state() {
  local id="$1"
  [[ -z "$MOSCOW_JSON" ]] && return 0
  if has_cmd python3; then
    printf '%s' "$MOSCOW_JSON" | python3 -c "import sys,json; d=json.load(sys.stdin); print(next((p.get('state') or '' for p in d.get('providers',[]) if p.get('id')=='$id'), ''))" 2>/dev/null || true
  fi
}

echo ""
echo "Проверка публичных DNS из вашей сети:"

SERVERS=(
  "xbox-dns-ru|XBox DNS (xbox-dns.ru)|111.88.96.54|0"
  "geohide|GeoHide DNS (geohide.ru)|159.194.200.33|0"
  "comss|Comss.one DNS (comss.ru)|83.220.169.155|0"
  "google|Google Public DNS (эталон)|8.8.8.8|1"
)

HIJACK_COMPARE="NO"
WORKING_FREE_IP=""
WORKING_FREE_NAME=""
REPORT_LINES=()

for entry in "${SERVERS[@]}"; do
  IFS='|' read -r id name ip is_ref <<< "$entry"
  t0=$(now_ms)
  ips=$(resolve_ipv4 "$TARGET_HOST" "$ip" 4)
  t1=$(now_ms)
  dns_ms=$((t1 - t0))
  state="down"
  asn_note="-"

  if [[ -n "$ips" ]]; then
    relay_ip=""
    relay_asn=""
    unknown=0
    first_asn=""
    while IFS= read -r a; do
      [[ -z "$a" ]] && continue
      asn=$(lookup_asn "$a" || true)
      if [[ -z "$asn" ]]; then
        unknown=1
        break
      fi
      [[ -z "$first_asn" ]] && first_asn="$asn"
      if ! is_ms_asn "$asn"; then
        relay_ip="$a"
        relay_asn="$asn"
        break
      fi
    done <<< "$ips"

    if [[ "$unknown" -eq 1 ]]; then
      state="unknown"
    elif [[ -z "$relay_ip" ]]; then
      state="plain"
      asn_note="AS${first_asn} (Microsoft)"
    else
      asn_note="AS${relay_asn}"
      if test_xbox_tls "$relay_ip"; then
        state="ok"
      else
        state="down"
      fi
    fi
  fi

  ms="-"
  if [[ "$state" != "down" && "$state" != "unknown" ]]; then
    ms="${dns_ms} ms"
  fi

  m_state=$(moscow_state "$id")
  m_note=""
  [[ -n "$m_state" ]] && m_note=" | Москва: $m_state"

  if [[ "$is_ref" -eq 0 && "$state" == "plain" && "$m_state" == "ok" ]]; then
    HIJACK_COMPARE="YES"
  fi
  if [[ "$is_ref" -eq 0 && "$state" == "ok" && -z "$WORKING_FREE_IP" ]]; then
    WORKING_FREE_IP="$ip"
    WORKING_FREE_NAME="$name"
  fi

  printf "  - %-28s %-15s -> %-7s (%s, %s%s)\n" "$name" "$ip" "$state" "$ms" "$asn_note" "$m_note"
  REPORT_LINES+=("DNS ${id} (${ip}): ${state} (${ms})")
done

HIJACK="NO"
[[ "$HIJACK_DIRECT" == "YES" || "$HIJACK_COMPARE" == "YES" ]] && HIJACK="YES"

echo ""
echo "=== Диагноз и следующий шаг ==="
if [[ "$HIJACK" == "YES" ]]; then
  echo "Обнаружен перехват DNS на порту UDP/53 (провайдер или роутер подменяет ответы)."
  echo "В этой сети ручной ввод любого публичного DNS на Xbox будет игнорироваться."
  echo "Что помогает:"
  echo "  1) Проверить на роутере настройки переадресации DNS / отключить IPv6-DNS."
  echo "  2) Использовать роутер с OpenWrt или локальный клиент через ПК/телефон,"
  echo "     который не зависит от порта 53 провайдера (например, https://gokatku.com/app - 48ч тест)."
elif [[ -n "$WORKING_FREE_IP" ]]; then
  echo "Перехвата UDP/53 не найдено. Из вашей сети прямо сейчас работает бесплатный DNS:"
  echo "  Основной DNS: ${WORKING_FREE_IP} (${WORKING_FREE_NAME})"
  echo "Шаги на Xbox: Параметры -> Общие -> Параметры сети -> Дополнительные -> Параметры DNS -> Вручную."
  if [[ "$HAS_IPV6" == "YES" ]]; then
    echo "Если после ввода ошибка 0x80a40401 осталась - отключите IPv6 на роутере и перезагрузите консоль (https://gokatku.com/ipv6)."
  fi
else
  echo "Ни один из проверенных публичных DNS сейчас не прошел тест из вашей сети."
  echo "  1) Проверьте живую таблицу из Москвы: https://gokatku.com/kakoy-dns-dlya-xbox-rabotaet"
  echo "  2) Если в Москве они 'ok', а у вас 'down' - провайдер/роутер режет UDP/53 или маршруты."
  echo "     Альтернатива без зависимости от публичных DNS: OpenWrt или клиент (https://gokatku.com/app - 48ч тест)."
fi

echo ""
echo "=== Отчет для GitHub Issue (обезличенный, без вашего IP) ==="
echo '```text'
echo "OS: $(uname -s) $(uname -m)"
echo "Date (UTC): $(date -u '+%Y-%m-%d %H:%M')"
echo "IPv6 present: $HAS_IPV6"
echo "UDP/53 hijack: $HIJACK (direct=$HIJACK_DIRECT, compare=$HIJACK_COMPARE)"
for line in "${REPORT_LINES[@]}"; do
  echo "$line"
done
echo '```'
echo "Добавить свой провайдер в реестр: https://github.com/gokatku/0x80a40401/issues/new?template=provider-report.yml"
