#!/usr/bin/env bash
# mac_lan_test.sh — macOS Wi-Fi/LAN test + CSV + loader
# Usage:
#   ./mac_lan_test.sh <IP_IPERF_SERVER> <IFACE> [DURATION] [--label "Opis miejsca"] [--no-speedtest] [--no-mtr]
# Example:
#   ./mac_lan_test.sh 192.168.88.55 en0 15 --label "Sala A (okno)"

set -euo pipefail

# Wymuś kropkę w liczbach i stabilny parsing
export LC_ALL=C
export LC_NUMERIC=C
export LANG=C

# ---------- Colors ----------
COLOR_RST='\033[0m'
COLOR_OK='\033[32m'
COLOR_ERR='\033[31m'
COLOR_INFO='\033[36m'
COLOR_WARN='\033[33m'
COLOR_DIM='\033[2m'
COLOR_BLUE='\033[34m'
COLOR_CYAN='\033[96m'

# ---------- Configuration functions ----------
load_config() {
  local config_file="$1"
  
  if [ ! -f "$config_file" ]; then
    printf "%s[!] Brak pliku konfiguracji: %s%s\n" "$COLOR_WARN" "$config_file" "$COLOR_RST"
    return 1
  fi
  
  printf "%s[?] Ładuję konfigurację z: %s%s\n" "$COLOR_INFO" "$config_file" "$COLOR_RST"
  
  # Parsuj plik konfiguracji (ignoruj komentarze i puste linie)
  while IFS='=' read -r key value; do
    # Usuń spacje i komentarze
    key=$(echo "$key" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
    value=$(echo "$value" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
    
    # Pomiń puste linie i komentarze
    if [ -z "$key" ] || [[ "$key" =~ ^# ]]; then
      continue
    fi
    
    # Ustaw zmienne środowiskowe
    case "$key" in
      "ROUTER_IP") ROUTER_IP="$value" ;;
      "AP_IP") AP_IP="$value" ;;
      "IPERF_SERVER") IPERF_SERVER="$value" ;;
      "TCP_DURATION") TCP_DURATION="$value" ;;
      "NETWORK_INTERFACE") NETWORK_INTERFACE="$value" ;;
      "DEFAULT_LABEL") DEFAULT_LABEL="$value" ;;
      "ENABLE_MTR") 
        if [ "$value" = "true" ]; then
          ENABLE_MTR=true
        else
          ENABLE_MTR=false
        fi
        ;;
      "ENABLE_SPEEDTEST")
        if [ "$value" = "true" ]; then
          ENABLE_SPEEDTEST=true
        else
          ENABLE_SPEEDTEST=false
        fi
        ;;
      "GENERATE_HTML")
        if [ "$value" = "true" ]; then
          GENERATE_HTML=true
        else
          GENERATE_HTML=false
        fi
        ;;
    esac
    
    printf "%s[✓] %s = %s%s\n" "$COLOR_OK" "$key" "$value" "$COLOR_RST"
  done < "$config_file"
  
  printf "%s[✓] Konfiguracja załadowana%s\n" "$COLOR_OK" "$COLOR_RST"
  return 0
}

# ---------- Professional Progress Indicator ----------
show_progress_header() {
  printf "\n%s╔══════════════════════════════════════════════════════════════╗%s\n" "$COLOR_CYAN" "$COLOR_RST"
  printf "%s║                    🚀 NETWORK TEST PROGRESS                 ║%s\n" "$COLOR_CYAN" "$COLOR_RST"
  printf "%s║                   Professional Test Suite                   ║%s\n" "$COLOR_CYAN" "$COLOR_RST"
  printf "%s╚══════════════════════════════════════════════════════════════╝%s\n" "$COLOR_CYAN" "$COLOR_RST"
  printf "%s🎯 Test: %s%s\n" "$COLOR_INFO" "$LABEL" "$COLOR_RST"
  printf "%s📡 Serwer: %s%s\n" "$COLOR_INFO" "$SERVER" "$COLOR_RST"
  printf "%s🌐 Interfejs: %s%s\n" "$COLOR_INFO" "$IFACE" "$COLOR_RST"
  printf "%s⏱️  Czas: %ds%s\n" "$COLOR_INFO" "$DURATION" "$COLOR_RST"
  printf "%s📅 Data: %s%s\n" "$COLOR_INFO" "$(date '+%Y-%m-%d %H:%M:%S')" "$COLOR_RST"
  printf "\n"
}

show_test_step() {
  local step="$1"
  local description="$2"
  local duration="$3"
  
  printf "%s[%d/6] %s%s\n" "$COLOR_BLUE" "$step" "$description" "$COLOR_RST"
  if [ -n "$duration" ]; then
    printf "%s    ⏱️  Szacowany czas: %ds%s\n" "$COLOR_DIM" "$duration" "$COLOR_RST"
  fi
}

show_step_progress() {
  local current="$1"
  local total="$2"
  local description="$3"
  
  local percent=$((current * 100 / total))
  local filled=$((percent / 5))
  local empty=$((20 - filled))
  
  printf "\r%s[%d/%d] %s " "$COLOR_INFO" "$current" "$total" "$description" "$COLOR_RST"
  printf "%s[" "$COLOR_CYAN"
  for ((i=0; i<filled; i++)); do printf "█"; done
  for ((i=0; i<empty; i++)); do printf "░"; done
  printf "] %d%%%s" "$percent" "$COLOR_RST"
}

show_step_complete() {
  local step="$1"
  local description="$2"
  local result="$3"
  
  printf "\n%s[✓] Krok %d ukończony: %s%s\n" "$COLOR_OK" "$step" "$description" "$COLOR_RST"
  if [ -n "$result" ]; then
    printf "%s    📊 Wynik: %s%s\n" "$COLOR_DIM" "$result" "$COLOR_RST"
  fi
}

show_test_summary() {
  printf "\n%s╔══════════════════════════════════════════════════════════════╗%s\n" "$COLOR_OK" "$COLOR_RST"
  printf "%s║                    ✅ TEST COMPLETED                        ║%s\n" "$COLOR_OK" "$COLOR_RST"
  printf "%s║                   All tests finished successfully            ║%s\n" "$COLOR_OK" "$COLOR_RST"
  printf "%s╚══════════════════════════════════════════════════════════════╝%s\n" "$COLOR_OK" "$COLOR_RST"
}

# ---------- Paths ----------
OUTDIR=./results
TMPDIR=./temp
CONFIGDIR=./config
REPORTDIR=./reports

# ---------- Args ----------
# Najpierw sprawdź czy jest --config
CONFIG_FILE=""
LABEL=""
DO_SPEEDTEST=1
DO_MTR=1
DRY_RUN=0
GENERATE_HTML=0
# Flagi do śledzenia czy użytkownik podał parametry
USER_SET_SPEEDTEST=0
USER_SET_MTR=0
CLEANUP_ONLY=0

# Parsuj argumenty
SERVER=""
IFACE=""
DURATION=""

while (( "$#" )); do
  case "$1" in
    --config)
      CONFIG_FILE="${2:-}"; shift 2 || true;;
    --label)
      LABEL="${2:-}"; shift 2 || true;;
    --no-speedtest)
      DO_SPEEDTEST=0; USER_SET_SPEEDTEST=1; shift;;
    --no-mtr)
      DO_MTR=0; USER_SET_MTR=1; shift;;
    --dry-run)
      DRY_RUN=1; shift;;
    --html)
      GENERATE_HTML=1; shift;;
    --cleanup-only)
      CLEANUP_ONLY=1; shift;;
    *)
      # To może być pozycyjny argument
      if [ -z "$SERVER" ]; then
        SERVER="$1"
      elif [ -z "$IFACE" ]; then
        IFACE="$1"
      elif [ -z "$DURATION" ]; then
        DURATION="$1"
      fi
      shift;;
  esac
done

# Ustaw domyślne wartości
IFACE=${IFACE:-en0}
DURATION=${DURATION:-15}

# Załaduj konfigurację jeśli podano plik
if [ -n "$CONFIG_FILE" ]; then
  # Jeśli ścieżka nie jest absolutna, sprawdź w katalogu config
  if [[ "$CONFIG_FILE" != /* ]]; then
    if [ -f "$CONFIGDIR/$CONFIG_FILE" ]; then
      CONFIG_FILE="$CONFIGDIR/$CONFIG_FILE"
    elif [ -f "$CONFIG_FILE" ]; then
      # Plik istnieje w bieżącym katalogu
      true
    else
      printf "%s[!] Nie znaleziono pliku konfiguracji: %s%s\n" "$COLOR_ERR" "$CONFIG_FILE" "$COLOR_RST"
      exit 1
    fi
  fi
  load_config "$CONFIG_FILE"
  # Użyj wartości z konfiguracji jeśli argumenty nie zostały podane
  SERVER=${SERVER:-$IPERF_SERVER}
  IFACE=${IFACE:-$NETWORK_INTERFACE}
  DURATION=${DURATION:-$TCP_DURATION}
  LABEL=${LABEL:-$DEFAULT_LABEL}
  # Ustaw z konfiguracji tylko jeśli użytkownik nie podał flag
  if [ "$USER_SET_MTR" -eq 0 ]; then
    DO_MTR=$([ "$ENABLE_MTR" = "true" ] && echo 1 || echo 0)
  fi
  if [ "$USER_SET_SPEEDTEST" -eq 0 ]; then
    DO_SPEEDTEST=$([ "$ENABLE_SPEEDTEST" = "true" ] && echo 1 || echo 0)
  fi
  GENERATE_HTML=$([ "$GENERATE_HTML" = "true" ] && echo 1 || echo 0)
fi

if [ -z "${SERVER}" ]; then
  echo "Użycie: $0 [--config FILE] [<IP_IPERF_SERVER> <IFACE> [DURATION]] [--label \"Miejsce\"] [--no-speedtest] [--no-mtr] [--dry-run] [--html]"
  echo "Lub: $0 --config config.conf"
  exit 1
fi

# ---------- Dep checks ----------
need(){ command -v "$1" >/dev/null || { echo "Brak: $1"; exit 2; }; }
need iperf3; need jq
# mtr/speedtest-cli opcjonalne

# Sprawdź dostępność serwera iperf3
check_server(){
  printf "%s[?] Sprawdzam serwer iperf3 na %s:5201...%s\n" "$COLOR_INFO" "$SERVER" "$COLOR_RST"
  if command -v nc >/dev/null 2>&1; then
    if nc -z "$SERVER" 5201 2>/dev/null; then
      printf "%s[✓] Serwer iperf3 dostępny%s\n" "$COLOR_OK" "$COLOR_RST"
    else
      printf "%s[!] Serwer iperf3 niedostępny na %s:5201%s\n" "$COLOR_ERR" "$SERVER" "$COLOR_RST"
      printf "%s[!] Uruchom serwer: iperf3 -s%s\n" "$COLOR_INFO" "$COLOR_RST"
      read -p "Kontynuować mimo to? (y/N): " -n 1 -r
      echo
      if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 3
      fi
    fi
  else
    printf "%s[!] Brak 'nc' - nie mogę sprawdzić serwera%s\n" "$COLOR_DIM" "$COLOR_RST"
  fi
}

# ---------- UI helpers (loader/spinner) ----------
# Kolory już zdefiniowane na górze

spinner() { # $1=pid $2=label
  local pid="$1" msg="$2"
  local marks='⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏'
  local i=0
  while kill -0 "$pid" 2>/dev/null; do
    i=$(( (i+1) % 10 ))
    printf "\r%s[%s]%s %s" "$COLOR_INFO" "${marks:$i:1}" "$COLOR_RST" "$msg"
    sleep 0.1
  done
}

run_step(){ # desc output_file cmd...
  local desc="$1"
  local output_file="$2"
  shift 2
  
  printf "%s[>] %s%s\n" "$COLOR_INFO" "$desc" "$COLOR_RST"
  
  # Uruchom komendę z przekierowaniem do pliku
  if "$@" > "$output_file" 2>&1; then
    # Sprawdź czy plik został utworzony i ma zawartość
    if [ -s "$output_file" ]; then
      printf "\r%s[OK]%s %s\n" "$COLOR_OK" "$COLOR_RST" "$desc"
      return 0
    else
      printf "\r%s[ERR]%s %s - pusty plik wynikowy\n" "$COLOR_ERR" "$COLOR_RST" "$desc"
      return 1
    fi
  else
    printf "\r%s[ERR]%s %s - błąd wykonania\n" "$COLOR_ERR" "$COLOR_RST" "$desc"
    return 1
  fi
}

# ---------- Validation functions ----------
validate_json_file() {
  local file="$1"
  local test_name="$2"
  
  if [ ! -f "$file" ]; then
    printf "%s[ERR] Brak pliku: %s%s\n" "$COLOR_ERR" "$file" "$COLOR_RST"
    return 1
  fi
  
  if [ ! -s "$file" ]; then
    printf "%s[ERR] Pusty plik: %s%s\n" "$COLOR_ERR" "$file" "$COLOR_RST"
    return 1
  fi
  
  if ! jq empty "$file" 2>/dev/null; then
    printf "%s[ERR] Nieprawidłowy JSON w %s%s\n" "$COLOR_ERR" "$file" "$COLOR_RST"
    return 1
  fi
  
  printf "%s[✓] %s: %s%s\n" "$COLOR_OK" "$test_name" "$(basename "$file")" "$COLOR_RST"
  return 0
}

# ---------- Time ----------
TIMESTAMP=$(date +%Y-%m-%dT%H:%M:%S%z)
mkdir -p "$OUTDIR" "$TMPDIR" "$REPORTDIR"

# Pokaż profesjonalny header (tylko jeśli nie jest to cleanup-only)
if [ "$CLEANUP_ONLY" -eq 0 ]; then
  show_progress_header
fi

# ---------- Cleanup old files ----------
cleanup_old_files() {
  printf "%s[?] Czyszczenie starych plików testowych...%s\n" "$COLOR_INFO" "$COLOR_RST"
  
  local count=0
  
  # Usuń wszystkie stare pliki testowe (tylko jeśli nie jest to dry-run)
  if [ "$DRY_RUN" -eq 0 ] && [ -d "$OUTDIR" ]; then
    # Usuń wszystkie stare pliki JSON (oprócz aktualnego testu)
    local json_files=$(find "$OUTDIR" -name "*.json" -not -name "*$(date '+%Y-%m-%d')*" 2>/dev/null | wc -l | tr -d ' ')
    if [ "$json_files" -gt 0 ]; then
      find "$OUTDIR" -name "*.json" -not -name "*$(date '+%Y-%m-%d')*" -delete 2>/dev/null && ((count+=json_files))
    fi
    
    # Usuń wszystkie stare pliki HTML (oprócz aktualnego testu)
    local html_files=$(find "$OUTDIR" -name "*.html" -not -name "*$(date '+%Y-%m-%d')*" 2>/dev/null | wc -l | tr -d ' ')
    if [ "$html_files" -gt 0 ]; then
      find "$OUTDIR" -name "*.html" -not -name "*$(date '+%Y-%m-%d')*" -delete 2>/dev/null && ((count+=html_files))
    fi
    
    local report_files=$(find "$REPORTDIR" -name "*.html" -not -name "*$(date '+%Y-%m-%d')*" 2>/dev/null | wc -l | tr -d ' ')
    if [ "$report_files" -gt 0 ]; then
      find "$REPORTDIR" -name "*.html" -not -name "*$(date '+%Y-%m-%d')*" -delete 2>/dev/null && ((count+=report_files))
    fi
    
    # Usuń wszystkie stare pliki TXT (oprócz aktualnego testu)
    local txt_files=$(find "$OUTDIR" -name "*.txt" -not -name "*$(date '+%Y-%m-%d')*" 2>/dev/null | wc -l | tr -d ' ')
    if [ "$txt_files" -gt 0 ]; then
      find "$OUTDIR" -name "*.txt" -not -name "*$(date '+%Y-%m-%d')*" -delete 2>/dev/null && ((count+=txt_files))
    fi
  fi
  
  if [ $count -gt 0 ]; then
    printf "%s[✓] Usunięto %d starych plików testowych%s\n" "$COLOR_OK" "$count" "$COLOR_RST"
  else
    printf "%s[ℹ] Brak starych plików do usunięcia%s\n" "$COLOR_DIM" "$COLOR_RST"
  fi
}

# Wykonaj czyszczenie
cleanup_old_files
# Sanity label to filename (bez spacji/PL znaków)
LABEL_SAFE=$(echo "${LABEL}" | tr '[:upper:]' '[:lower:]' | tr ' ' '_' | tr -cd '[:alnum:]_-')
TAG=${LABEL_SAFE:+_${LABEL_SAFE}}

AIRPORT="/System/Library/PrivateFrameworks/Apple80211.framework/Versions/Current/Resources/airport"

# ---------- Meta (Wi-Fi) - nowsze metody macOS ----------
get_wifi_info(){
  # Metoda 1: networksetup (najbardziej niezawodna)
  if command -v networksetup >/dev/null 2>&1; then
    SSID=$(networksetup -getairportnetwork "$IFACE" 2>/dev/null | cut -d: -f2 | xargs)
    if [ -n "$SSID" ] && [ "$SSID" != "You are not associated with an AirPort network." ]; then
      # Znaleziono SSID przez networksetup
      return 0
    fi
  fi
  
  # Metoda 2: system_profiler (zawiera więcej szczegółów)
  if command -v system_profiler >/dev/null 2>&1; then
    WIFI_INFO=$(system_profiler SPAirPortDataType 2>/dev/null | grep -A 15 "Current Network Information:")
    if [ -n "$WIFI_INFO" ]; then
      # Parsuj SSID - linia po "Current Network Information:" z dwukropkiem
      SSID=$(echo "$WIFI_INFO" | grep -E "^[[:space:]]*[^[:space:]]+:" | head -1 | sed 's/^[[:space:]]*//' | cut -d: -f1)
      # Parsuj Signal/Noise - tylko pierwszy (aktywny)
      SIGNAL_NOISE=$(echo "$WIFI_INFO" | grep "Signal / Noise:" | head -1)
      if [ -n "$SIGNAL_NOISE" ]; then
        # Parsuj: "Signal / Noise: -60 dBm / -89 dBm"
        RSSI=$(echo "$SIGNAL_NOISE" | awk '{for(i=1;i<=NF;i++) if($i=="Noise:") print $(i+1)}')
        NOISE=$(echo "$SIGNAL_NOISE" | awk '{if($(NF-2)=="/") print $(NF-1)}')
      fi
      # Parsuj Channel - tylko pierwszy (aktywny)
      CHANNEL=$(echo "$WIFI_INFO" | grep "Channel:" | head -1 | awk '{print $2}')
      if [ -n "$SSID" ] && [ "$SSID" != "" ] && [ "$SSID" != "Current Network Information" ]; then
        return 0
      fi
    fi
  fi
  
  # Metoda 3: airport (przestarzała, ale może działać)
  if [ -f "$AIRPORT" ]; then
    SSID=$($AIRPORT -I 2>/dev/null | awk -F': ' '/ SSID:/ {print $2}')
    RSSI=$($AIRPORT -I 2>/dev/null | awk -F': ' '/ agrCtlRSSI/ {print $2}')
    NOISE=$($AIRPORT -I 2>/dev/null | awk -F': ' '/ agrCtlNoise/ {print $2}')
    CHANNEL=$($AIRPORT -I 2>/dev/null | awk -F': ' '/ channel:/ {print $2}')
  fi
  
  # Metoda 4: wdutil (wymaga sudo, tylko informacyjnie)
  if command -v wdutil >/dev/null 2>&1; then
    printf "%s[!] Uwaga: wdutil wymaga sudo dla pełnych informacji o Wi-Fi%s\n" "$COLOR_DIM" "$COLOR_RST"
  fi
}

# Zbierz informacje o Wi-Fi
get_wifi_info

# Gateway zawsze przez netstat
GATEWAY=$(netstat -nr | awk '/default/ {print $2; exit}')

printf "%s[%s] iface=%s ssid=%s rssi=%s ch=%s gw=%s label=\"%s\"%s\n" \
  "$COLOR_DIM" "$TIMESTAMP" "$IFACE" "${SSID:-?}" "${RSSI:-?}" "${CHANNEL:-?}" "$GATEWAY" "$LABEL" "$COLOR_RST"

# Sprawdź dostępność serwera przed testami (pomiń w dry-run)
if [ "$DRY_RUN" -eq 0 ]; then
  check_server
else
  printf "%s[!] TRYB DRY-RUN - pomijam sprawdzenie serwera%s\n" "$COLOR_INFO" "$COLOR_RST"
fi

# ---------- File names ----------
TCP_JSON="$OUTDIR/iperf_tcp_${TIMESTAMP}${TAG}.json"
TCPR_JSON="$OUTDIR/iperf_tcp_reverse_${TIMESTAMP}${TAG}.json"
UDP_JSON="$OUTDIR/iperf_udp_${TIMESTAMP}${TAG}.json"
PING_JSON="$OUTDIR/ping_gateway_${TIMESTAMP}${TAG}.json"
MTR_TXT="$OUTDIR/mtr_${TIMESTAMP}${TAG}.txt"
SPD_JSON="$OUTDIR/speedtest_${TIMESTAMP}${TAG}.json"
META_JSON="$OUTDIR/meta_${TIMESTAMP}${TAG}.json"
CSV_SUM="$OUTDIR/summary.csv"
DELIM=';'

# ---------- HTML Report Generator ----------
generate_html_report(){
  local csv_file="$CSV_SUM"
  local html_file="$HTML_FILE"
  
  # Czytaj dane z CSV (pomiń nagłówek)
  local csv_data=$(tail -n +2 "$csv_file" 2>/dev/null || echo "")
  
  if [ -z "$csv_data" ]; then
    printf "%s[!] Brak danych CSV do generowania HTML%s\n" "$COLOR_DIM" "$COLOR_RST"
    return 1
  fi
  
  # Parsuj dane CSV do tablicy
  local data_points=()
  while IFS=';' read -r timestamp label iface ssid rssi noise channel gateway tcp_mbps tcpr_mbps udp_mbps udp_loss udp_jitter gateway_ping_ms dl_mbps ul_mbps ping_ms; do
    # Usuń cudzysłowy z danych
    timestamp=$(echo "$timestamp" | tr -d '"')
    label=$(echo "$label" | tr -d '"')
    ssid=$(echo "$ssid" | tr -d '"')
    rssi=$(echo "$rssi" | tr -d '"')
    channel=$(echo "$channel" | tr -d '"')
    
    # Obsłuż puste wartości
    ping_ms=${ping_ms:-0}
    gateway_ping_ms=${gateway_ping_ms:-0}
    
    data_points+=("{\"timestamp\":\"$timestamp\",\"label\":\"$label\",\"ssid\":\"$ssid\",\"rssi\":\"$rssi\",\"channel\":\"$channel\",\"tcp_mbps\":$tcp_mbps,\"tcpr_mbps\":$tcpr_mbps,\"udp_mbps\":$udp_mbps,\"udp_loss\":$udp_loss,\"gateway_ping_ms\":$gateway_ping_ms,\"dl_mbps\":$dl_mbps,\"ul_mbps\":$ul_mbps,\"ping_ms\":$ping_ms}")
  done <<< "$csv_data"
  
  # Generuj HTML
  cat > "$html_file" << 'EOF'
<!DOCTYPE html>
<html lang="pl">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Raport Testów Sieci Wi-Fi/LAN</title>
    <script src="https://cdn.jsdelivr.net/npm/chart.js"></script>
    <style>
        body { font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif; margin: 0; padding: 20px; background: #f5f5f7; }
        .container { max-width: 1200px; margin: 0 auto; }
        .header { background: linear-gradient(135deg, #667eea 0%, #764ba2 100%); color: white; padding: 30px; border-radius: 12px; margin-bottom: 30px; text-align: center; }
        .header h1 { margin: 0; font-size: 2.5em; font-weight: 300; }
        .header p { margin: 10px 0 0 0; opacity: 0.9; }
        .grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(400px, 1fr)); gap: 20px; margin-bottom: 30px; }
        .card { background: white; border-radius: 12px; padding: 25px; box-shadow: 0 4px 20px rgba(0,0,0,0.1); }
        .card h3 { margin: 0 0 20px 0; color: #333; font-size: 1.3em; }
        .chart-container { position: relative; height: 300px; }
        .table-container { overflow-x: auto; }
        table { width: 100%; border-collapse: collapse; margin-top: 20px; }
        th, td { padding: 12px; text-align: left; border-bottom: 1px solid #eee; }
        th { background: #f8f9fa; font-weight: 600; color: #495057; }
        tr:hover { background: #f8f9fa; }
        .metric { display: inline-block; background: #e3f2fd; color: #1976d2; padding: 4px 8px; border-radius: 4px; font-size: 0.9em; margin: 2px; }
        .good { background: #e8f5e8; color: #2e7d32; }
        .warning { background: #fff3e0; color: #f57c00; }
        .error { background: #ffebee; color: #d32f2f; }
        .full-width { grid-column: 1 / -1; margin: 20px 0; }
        .metrics-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(150px, 1fr)); gap: 15px; margin-top: 20px; }
        .metric-card { background: linear-gradient(135deg, #f8f9fa 0%, #e9ecef 100%); border-radius: 8px; padding: 20px; text-align: center; border-left: 4px solid #667eea; }
        .metric-value { font-size: 2em; font-weight: bold; color: #2c3e50; margin-bottom: 5px; }
        .metric-label { font-size: 0.9em; color: #6c757d; margin-bottom: 3px; }
        .metric-unit { font-size: 0.8em; color: #adb5bd; font-weight: 500; }
        .back-button { display: inline-block; background: linear-gradient(135deg, #667eea 0%, #764ba2 100%); color: white; padding: 12px 24px; border-radius: 8px; text-decoration: none; font-weight: 500; margin: 20px 0; transition: transform 0.2s; }
        .back-button:hover { transform: translateY(-2px); box-shadow: 0 4px 15px rgba(102, 126, 234, 0.4); }
        .footer { text-align: center; margin-top: 40px; color: #666; font-size: 0.9em; }
    </style>
</head>
<body>
    <div class="container">
        <div class="header">
            <h1>📊 Raport Testów Sieci</h1>
            <p>Wi-Fi/LAN Performance Analysis</p>
        </div>
        
        <div class="grid">
            <div class="card">
                <h3>📈 Przepustowość TCP</h3>
                <div class="chart-container">
                    <canvas id="tcpChart"></canvas>
                </div>
            </div>
            
            <div class="card">
                <h3>📡 Siła Sygnału Wi-Fi</h3>
                <div class="chart-container">
                    <canvas id="wifiChart"></canvas>
                </div>
            </div>
            
            <div class="card">
                <h3>🌐 Test Internetu</h3>
                <div class="chart-container">
                    <canvas id="internetChart"></canvas>
                </div>
            </div>
        </div>
        
        <!-- Wyniki Cyfrowe - na górze pod wykresami -->
        <div class="card full-width">
            <h3>📈 Wyniki Cyfrowe</h3>
            <div class="metrics-grid">
                <div class="metric-card">
                    <div class="metric-value" id="tcpDownloadValue">-</div>
                    <div class="metric-label">TCP Download</div>
                    <div class="metric-unit">Prędkość</div>
                </div>
                <div class="metric-card">
                    <div class="metric-value" id="tcpUploadValue">-</div>
                    <div class="metric-label">TCP Upload</div>
                    <div class="metric-unit">Prędkość</div>
                </div>
                <div class="metric-card">
                    <div class="metric-value" id="udpValue">-</div>
                    <div class="metric-label">UDP Throughput</div>
                    <div class="metric-unit">Prędkość</div>
                </div>
                <div class="metric-card">
                    <div class="metric-value" id="rssiValue">-</div>
                    <div class="metric-label">Wi-Fi Signal</div>
                    <div class="metric-unit">dBm</div>
                </div>
                <div class="metric-card">
                    <div class="metric-value" id="channelValue">-</div>
                    <div class="metric-label">Wi-Fi Channel</div>
                    <div class="metric-unit">-</div>
                </div>
                <div class="metric-card">
                    <div class="metric-value" id="pingValue">-</div>
                    <div class="metric-label">Ping</div>
                    <div class="metric-unit">Opóźnienie</div>
                </div>
                <div class="metric-card">
                    <div class="metric-value" id="udpLossValue">-</div>
                    <div class="metric-label">UDP Loss</div>
                    <div class="metric-unit">%</div>
                </div>
                <div class="metric-card">
                    <div class="metric-value" id="gatewayPingValue">-</div>
                    <div class="metric-label">Ping Bramy</div>
                    <div class="metric-unit">Opóźnienie</div>
                </div>
                <div class="metric-card">
                    <div class="metric-value" id="udpJitterValue">-</div>
                    <div class="metric-label">UDP Jitter</div>
                    <div class="metric-unit">ms</div>
                </div>
            </div>
        </div>
        
        <div class="grid">
            <div class="card">
                <h3>📊 Szczegółowe Dane</h3>
                <div class="table-container">
                    <table id="dataTable">
                        <thead>
                            <tr>
                                <th>Czas</th>
                                <th>Miejsce</th>
                                <th>SSID</th>
                                <th>RSSI</th>
                                <th>Kanał</th>
                                <th>TCP ↓</th>
                                <th>TCP ↑</th>
                                <th>UDP</th>
                                <th>Download</th>
                                <th>Upload</th>
                                <th>Ping</th>
                            </tr>
                        </thead>
                        <tbody id="tableBody">
                        </tbody>
                    </table>
                </div>
            </div>
        </div>
        
        <div class="footer">
            <a href="../dashboard.html" class="back-button">🏠 Powrót do Dashboard</a>
            <p>Wygenerowano przez mac_lan_test.sh | <span id="generatedTime"></span></p>
        </div>
    </div>

    <script>
        // Dane z CSV
        const dataPoints = [
EOF

  # Dodaj dane JavaScript
  for point in "${data_points[@]}"; do
    echo "            $point," >> "$html_file"
  done
  
  cat >> "$html_file" << 'EOF'
        ];
        
        // Formatowanie danych
        const labels = dataPoints.map(d => d.label || 'Test');
        const timestamps = dataPoints.map(d => d.timestamp);
        
        // TCP Chart
        const tcpCtx = document.getElementById('tcpChart').getContext('2d');
        new Chart(tcpCtx, {
            type: 'line',
            data: {
                labels: labels,
                datasets: [{
                    label: 'TCP Download (Mbps)',
                    data: dataPoints.map(d => d.tcp_mbps || 0),
                    borderColor: '#4CAF50',
                    backgroundColor: 'rgba(76, 175, 80, 0.1)',
                    tension: 0.4
                }, {
                    label: 'TCP Upload (Mbps)',
                    data: dataPoints.map(d => d.tcpr_mbps || 0),
                    borderColor: '#2196F3',
                    backgroundColor: 'rgba(33, 150, 243, 0.1)',
                    tension: 0.4
                }]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                scales: {
                    y: {
                        beginAtZero: true,
                        title: {
                            display: true,
                            text: 'Mbps'
                        }
                    }
                }
            }
        });
        
        // Wi-Fi Chart
        const wifiCtx = document.getElementById('wifiChart').getContext('2d');
        new Chart(wifiCtx, {
            type: 'bar',
            data: {
                labels: labels,
                datasets: [{
                    label: 'RSSI (dBm)',
                    data: dataPoints.map(d => parseInt(d.rssi) || 0),
                    backgroundColor: dataPoints.map(d => {
                        const rssi = parseInt(d.rssi) || 0;
                        if (rssi > -50) return 'rgba(76, 175, 80, 0.8)';
                        if (rssi > -70) return 'rgba(255, 193, 7, 0.8)';
                        return 'rgba(244, 67, 54, 0.8)';
                    }),
                    borderColor: dataPoints.map(d => {
                        const rssi = parseInt(d.rssi) || 0;
                        if (rssi > -50) return '#4CAF50';
                        if (rssi > -70) return '#FFC107';
                        return '#F44336';
                    }),
                    borderWidth: 1
                }]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                scales: {
                    y: {
                        beginAtZero: false,
                        max: -20,
                        min: -100,
                        title: {
                            display: true,
                            text: 'dBm'
                        }
                    }
                }
            }
        });
        
        // Internet Chart
        const internetCtx = document.getElementById('internetChart').getContext('2d');
        new Chart(internetCtx, {
            type: 'doughnut',
            data: {
                labels: ['Download', 'Upload'],
                datasets: [{
                    data: [
                        dataPoints.reduce((sum, d) => sum + (parseFloat(d.dl_mbps) || 0), 0) / dataPoints.length,
                        dataPoints.reduce((sum, d) => sum + (parseFloat(d.ul_mbps) || 0), 0) / dataPoints.length
                    ],
                    backgroundColor: ['#4CAF50', '#2196F3'],
                    borderWidth: 2,
                    borderColor: '#fff'
                }]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                plugins: {
                    legend: {
                        position: 'bottom'
                    }
                }
            }
        });
        
        // Tabela danych
        const tableBody = document.getElementById('tableBody');
        dataPoints.forEach(point => {
            const row = tableBody.insertRow();
            row.innerHTML = `
                <td>${point.timestamp}</td>
                <td>${point.label}</td>
                <td>${point.ssid}</td>
                <td><span class="metric ${getRSSIClass(point.rssi)}">${point.rssi} dBm</span></td>
                <td>${point.channel}</td>
                <td>${formatSpeed(parseFloat(point.tcp_mbps || 0))}</td>
                <td>${formatSpeed(parseFloat(point.tcpr_mbps || 0))}</td>
                <td>${formatSpeed(parseFloat(point.udp_mbps || 0))}</td>
                <td>${formatSpeed(parseFloat(point.dl_mbps || 0))}</td>
                <td>${formatSpeed(parseFloat(point.ul_mbps || 0))}</td>
                <td>${point.ping_ms ? formatPing(parseFloat(point.ping_ms)) : 'N/A'}</td>
            `;
        });
        
        function getRSSIClass(rssi) {
            const rssiValue = parseInt(rssi) || 0;
            if (rssiValue > -50) return 'good';
            if (rssiValue > -70) return 'warning';
            return 'error';
        }
        
        // Funkcje formatowania (jak w dashboard)
        function formatSpeed(mbps) {
            if (mbps >= 1000) {
                return (mbps / 1000).toFixed(1) + ' GB/s';
            } else if (mbps >= 1) {
                return mbps.toFixed(1) + ' MB/s';
            } else {
                return (mbps * 1000).toFixed(0) + ' KB/s';
            }
        }

        function formatPing(ms) {
            if (ms <= 0 || isNaN(ms)) {
                return 'N/A';
            } else if (ms < 1) {
                return '< 1 ms';
            } else if (ms < 10) {
                return ms.toFixed(1) + ' ms';
            } else if (ms < 100) {
                return ms.toFixed(0) + ' ms';
            } else if (ms < 1000) {
                return ms.toFixed(0) + ' ms';
            } else if (ms < 60000) {
                return (ms / 1000).toFixed(1) + ' s';
            } else {
                return (ms / 60000).toFixed(1) + ' min';
            }
        }
        
        // Wypełnij wyniki cyfrowe (najnowszy test)
        if (dataPoints.length > 0) {
            const latest = dataPoints[dataPoints.length - 1];
            
            // TCP Download
            const tcpDownload = latest.tcp_mbps || 0;
            document.getElementById('tcpDownloadValue').textContent = formatSpeed(tcpDownload);
            document.getElementById('tcpDownloadValue').parentElement.style.borderLeftColor = tcpDownload > 100 ? '#4CAF50' : tcpDownload > 50 ? '#FFC107' : '#F44336';
            
            // TCP Upload
            const tcpUpload = latest.tcpr_mbps || 0;
            document.getElementById('tcpUploadValue').textContent = formatSpeed(tcpUpload);
            document.getElementById('tcpUploadValue').parentElement.style.borderLeftColor = tcpUpload > 100 ? '#4CAF50' : tcpUpload > 50 ? '#FFC107' : '#F44336';
            
            // UDP Throughput
            const udpValue = latest.udp_mbps || 0;
            document.getElementById('udpValue').textContent = formatSpeed(udpValue);
            document.getElementById('udpValue').parentElement.style.borderLeftColor = udpValue > 50 ? '#4CAF50' : udpValue > 25 ? '#FFC107' : '#F44336';
            
            // Wi-Fi Signal
            const rssiValue = parseInt(latest.rssi) || 0;
            document.getElementById('rssiValue').textContent = rssiValue;
            document.getElementById('rssiValue').parentElement.style.borderLeftColor = rssiValue > -50 ? '#4CAF50' : rssiValue > -70 ? '#FFC107' : '#F44336';
            
            // Wi-Fi Channel
            const channelValue = latest.channel || '-';
            document.getElementById('channelValue').textContent = channelValue;
            
            // Ping
            const pingValue = latest.ping_ms || 0;
            document.getElementById('pingValue').textContent = formatPing(pingValue);
            document.getElementById('pingValue').parentElement.style.borderLeftColor = pingValue < 20 ? '#4CAF50' : pingValue < 50 ? '#FFC107' : '#F44336';
            
            // UDP Loss
            const udpLoss = latest.udp_loss || 0;
            document.getElementById('udpLossValue').textContent = udpLoss.toFixed(2);
            document.getElementById('udpLossValue').parentElement.style.borderLeftColor = udpLoss < 1 ? '#4CAF50' : udpLoss < 5 ? '#FFC107' : '#F44336';
            
            // Gateway Ping
            const gatewayPing = latest.gateway_ping_ms || 0;
            document.getElementById('gatewayPingValue').textContent = formatPing(gatewayPing);
            document.getElementById('gatewayPingValue').parentElement.style.borderLeftColor = gatewayPing < 10 ? '#4CAF50' : gatewayPing < 25 ? '#FFC107' : '#F44336';
            
            // UDP Jitter
            const udpJitter = latest.udp_jitter || 0;
            document.getElementById('udpJitterValue').textContent = udpJitter.toFixed(1);
            document.getElementById('udpJitterValue').parentElement.style.borderLeftColor = udpJitter < 5 ? '#4CAF50' : udpJitter < 15 ? '#FFC107' : '#F44336';
        }
        
        // Czas generowania
        document.getElementById('generatedTime').textContent = new Date().toLocaleString('pl-PL');
    </script>
</body>
</html>
EOF

  printf "%s[✓] Wygenerowano raport HTML%s\n" "$COLOR_OK" "$COLOR_RST"
}

# ---------- Tests ----------
if [ "$DRY_RUN" -eq 1 ]; then
  printf "%s[!] TRYB DRY-RUN - symuluję testy%s\n" "$COLOR_INFO" "$COLOR_RST"
  
  # Symuluj wyniki testów z progress indicator
  show_test_step 1 "Symulacja TCP Download" 2
  echo '{"start":{"connected":[],"version":"iperf 3.19.1","system_info":"Darwin"},"intervals":[],"end":{"sum_received":{"bits_per_second":1000000000}}}' > "$TCP_JSON"
  show_step_complete 1 "TCP Download" "1.0 Gbps (symulacja)"
  
  show_test_step 2 "Symulacja TCP Upload" 2
  echo '{"start":{"connected":[],"version":"iperf 3.19.1","system_info":"Darwin"},"intervals":[],"end":{"sum_sent":{"bits_per_second":950000000}}}' > "$TCPR_JSON"
  show_step_complete 2 "TCP Upload" "950 Mbps (symulacja)"
  
  show_test_step 3 "Symulacja UDP" 1
  echo '{"end":{"sum":{"bits_per_second":100000000,"lost_percent":0.1,"jitter_ms":2.5}}}' > "$UDP_JSON"
  show_step_complete 3 "UDP Test" "100 Mbps, 0.1% loss (symulacja)"
  
  show_test_step 4 "Symulacja Ping Gateway" 1
  echo '{"gateway":"'$GATEWAY'","ping_avg_ms":5.5,"packets":10,"timestamp":"'$TIMESTAMP'"}' > "$PING_JSON"
  show_step_complete 4 "Ping Gateway" "5.5ms ping (symulacja)"
  GATEWAY_PING_RESULT="5.5"
  
  show_test_step 5 "Symulacja Speedtest" 1
  echo '{"download":50000000,"upload":25000000,"ping":25}' > "$SPD_JSON"
  show_step_complete 5 "Speedtest" "50/25 Mbps, 25ms ping (symulacja)"
  
  printf "%s[✓] Symulowane wyniki zapisane%s\n" "$COLOR_OK" "$COLOR_RST"
else
  show_test_step 1 "TCP Download Test" "$DURATION"
  run_step "TCP (→ serwer) 8 strumieni, ${DURATION}s" "$TCP_JSON" \
    iperf3 -c "$SERVER" -t "$DURATION" -P 8 -J
  show_step_complete 1 "TCP Download" "Test zakończony"

  show_test_step 2 "TCP Upload Test" "$DURATION"
  run_step "TCP (← serwer) 8 strumieni, ${DURATION}s" "$TCPR_JSON" \
    iperf3 -c "$SERVER" -t "$DURATION" -P 8 -R -J
  show_step_complete 2 "TCP Upload" "Test zakończony"

  show_test_step 3 "UDP Test" 10
  run_step "UDP 100 Mb/s, 4 strumienie, 10s" "$UDP_JSON" \
    bash -c "iperf3 -c \"$SERVER\" -u -b 100M -t 10 -P 4 -J 2>/dev/null | grep -v '^warning:'"
  show_step_complete 3 "UDP Test" "Test zakończony"
fi

if [ "$DRY_RUN" -eq 0 ]; then
  # Ping test do bramy (gateway) - zawsze wykonywany
  show_test_step 4 "Ping Gateway" 5
  printf "%s[>] Ping do bramy %s (10 pakietów)%s\n" "$COLOR_INFO" "$GATEWAY" "$COLOR_RST"
  
  # Wykonaj ping do bramy
  GATEWAY_PING_RESULT=$(ping -c 10 "$GATEWAY" 2>/dev/null | tail -1 | awk -F'/' '{print $5}' 2>/dev/null || echo "0")
  
  # Stwórz JSON z wynikami ping
  if [ "$GATEWAY_PING_RESULT" != "0" ] && [ -n "$GATEWAY_PING_RESULT" ]; then
    printf "%s[✓] Ping do bramy: %s ms%s\n" "$COLOR_OK" "$GATEWAY_PING_RESULT" "$COLOR_RST"
    # Stwórz prosty JSON z wynikiem ping
    echo "{\"gateway\": \"$GATEWAY\", \"ping_avg_ms\": $GATEWAY_PING_RESULT, \"packets\": 10, \"timestamp\": \"$TIMESTAMP\"}" > "$PING_JSON"
  else
    printf "%s[!] Błąd ping do bramy%s\n" "$COLOR_WARN" "$COLOR_RST"
    echo "{\"gateway\": \"$GATEWAY\", \"ping_avg_ms\": 0, \"packets\": 10, \"timestamp\": \"$TIMESTAMP\", \"error\": \"ping failed\"}" > "$PING_JSON"
    GATEWAY_PING_RESULT="0"
  fi
  
  show_step_complete 4 "Ping Gateway" "Ping zakończony"

  if [ "$DO_MTR" -eq 1 ] && command -v mtr >/dev/null; then
    show_test_step 5 "MTR Test" 15
    run_step "MTR do bramy (${GATEWAY}) 100 próbek" "$MTR_TXT" \
      bash -c "sudo mtr -r -c 100 -w \"$GATEWAY\" 2>/dev/null"
    show_step_complete 5 "MTR Test" "Analiza ścieżki zakończona"
  else
    printf "%s[!] Pomijam MTR (brak mtr lub --no-mtr)%s\n" "$COLOR_DIM" "$COLOR_RST"
  fi

  if [ "$DO_SPEEDTEST" -eq 1 ] && command -v speedtest-cli >/dev/null; then
    show_test_step 6 "Speedtest Internet" 20
    run_step "Speedtest internetu (ISP)" "$SPD_JSON" \
      speedtest-cli --json
    show_step_complete 6 "Speedtest Internet" "Test ISP zakończony"
    
    # Dodaj prawdziwy ping test (speedtest-cli ma błędny ping)
    printf "%s[→] Wykonuję prawdziwy ping test...%s\n" "$COLOR_INFO" "$COLOR_RST"
    REAL_PING=$(ping -c 3 8.8.8.8 2>/dev/null | tail -1 | awk -F'/' '{print $5}' 2>/dev/null || echo "0")
    if [ "$REAL_PING" != "0" ] && [ -n "$REAL_PING" ]; then
      printf "%s[✓] Prawdziwy ping: %s ms%s\n" "$COLOR_OK" "$REAL_PING" "$COLOR_RST"
      # Dodaj prawdziwy ping do pliku JSON speedtest (nadpisz błędną wartość)
      if [ -f "$SPD_JSON" ]; then
        jq --arg ping "$REAL_PING" '.ping = ($ping | tonumber)' "$SPD_JSON" > "${SPD_JSON}.tmp" && mv "${SPD_JSON}.tmp" "$SPD_JSON"
      fi
    else
      printf "%s[!] Błąd podczas testu ping%s\n" "$COLOR_WARN" "$COLOR_RST"
    fi
  else
    printf "%s[!] Pomijam speedtest (brak speedtest-cli lub --no-speedtest)%s\n" "$COLOR_DIM" "$COLOR_RST"
  fi
else
  printf "%s[!] TRYB DRY-RUN - pomijam MTR i Speedtest%s\n" "$COLOR_INFO" "$COLOR_RST"
fi

# ---------- Walidacja wyników ----------
printf "\n%s[?] Walidacja wyników testów...%s\n" "$COLOR_INFO" "$COLOR_RST"

if [ "$DRY_RUN" -eq 0 ]; then
  validate_json_file "$TCP_JSON" "TCP Download"
  validate_json_file "$TCPR_JSON" "TCP Upload" 
  validate_json_file "$UDP_JSON" "UDP Test"
  validate_json_file "$PING_JSON" "Ping Gateway"
  
  if [ "$DO_SPEEDTEST" -eq 1 ]; then
    validate_json_file "$SPD_JSON" "Speedtest"
  fi
else
  printf "%s[✓] Tryb dry-run - walidacja pominięta%s\n" "$COLOR_OK" "$COLOR_RST"
fi

# ---------- Meta zapis ----------
jq -n \
  --arg ts "$TIMESTAMP" --arg ssid "${SSID:-}" --arg rssi "${RSSI:-}" \
  --arg noise "${NOISE:-}" --arg channel "${CHANNEL:-}" \
  --arg gw "$GATEWAY" --arg label "$LABEL" \
  '{timestamp:$ts, ssid:$ssid, rssi:$rssi, noise:$noise, channel:$channel, gateway:$gw, label:$label}' > "$META_JSON"

# ---------- Ekstrakcja i CSV ----------
jqv(){ jq -r "$1 // empty" "$2" 2>/dev/null || echo ""; }
to_mbps(){ awk -v v="${1:-0}" 'BEGIN{printf "%.2f", (v==""?0:v)/1000000}'; }
validate_ping(){ 
    local ping_val="$1"
    # Sprawdź czy ping jest liczbą i w rozsądnych granicach (0-1000ms)
    if [[ "$ping_val" =~ ^[0-9]+\.?[0-9]*$ ]] && (( $(echo "$ping_val < 1000" | bc -l) )); then
        echo "$ping_val"
    else
        echo "0"  # Zwróć 0 dla błędnych wartości (ping > 1s to błąd)
    fi
}

tcp_bps=$(jqv '.end.sum_received.bits_per_second // .end.sum_sent.bits_per_second // .end.sum.bits_per_second' "$TCP_JSON")
tcpr_bps=$(jqv '.end.sum_received.bits_per_second // .end.sum_sent.bits_per_second // .end.sum.bits_per_second' "$TCPR_JSON")
udp_bps=$(jqv '.end.sum.bits_per_second' "$UDP_JSON")
udp_loss=$(jqv '.end.sum.lost_percent' "$UDP_JSON")
udp_jitt=$(jqv '.end.sum.jitter_ms' "$UDP_JSON")

dl_bps=$(jqv '.download' "$SPD_JSON")
ul_bps=$(jqv '.upload' "$SPD_JSON")
ping_raw=$(jqv '.ping' "$SPD_JSON")
ping_ms=$(validate_ping "$ping_raw")

TCP_Mbps=$(to_mbps "$tcp_bps")
TCPR_Mbps=$(to_mbps "$tcpr_bps")
UDP_Mbps=$(to_mbps "$udp_bps")
DL_Mbps=$(to_mbps "$dl_bps")
UL_Mbps=$(to_mbps "$ul_bps")

# Nagłówek gdy pierwszy raz
if [ ! -f "$CSV_SUM" ]; then
  echo "timestamp${DELIM}label${DELIM}iface${DELIM}ssid${DELIM}rssi${DELIM}noise${DELIM}channel${DELIM}gateway${DELIM}tcp_Mbps${DELIM}tcp_reverse_Mbps${DELIM}udp_Mbps${DELIM}udp_loss_perc${DELIM}udp_jitter_ms${DELIM}gateway_ping_ms${DELIM}isp_download_Mbps${DELIM}isp_upload_Mbps${DELIM}isp_ping_ms" > "$CSV_SUM"
fi

# Dopisz wiersz (wszystko w jednej linii)
echo "\"$TIMESTAMP\"$DELIM\"$LABEL\"$DELIM\"$IFACE\"$DELIM\"${SSID:-}\"$DELIM\"${RSSI:-}\"$DELIM${NOISE:-}$DELIM${CHANNEL:-}$DELIM$GATEWAY$DELIM$TCP_Mbps$DELIM$TCPR_Mbps$DELIM$UDP_Mbps$DELIM${udp_loss:-}$DELIM${udp_jitt:-}$DELIM${GATEWAY_PING_RESULT:-}$DELIM$DL_Mbps$DELIM$UL_Mbps$DELIM${ping_ms:-}" >> "$CSV_SUM"

printf "%s[✓] Zapisano wyniki → %s\n" "$COLOR_OK" "$OUTDIR/$TIMESTAMP$TAG.*$COLOR_RST"
printf "%s[→] Podsumowanie CSV: %s%s\n" "$COLOR_INFO" "$CSV_SUM" "$COLOR_RST"

# ---------- Generowanie HTML ----------
if [ "$GENERATE_HTML" -eq 1 ]; then
  show_test_step 7 "Generowanie raportu HTML" 3
  HTML_FILE="$REPORTDIR/report_${TIMESTAMP}${TAG}.html"
  generate_html_report
  show_step_complete 7 "Generowanie raportu HTML" "Raport gotowy"
  printf "%s[→] Raport HTML: %s%s\n" "$COLOR_INFO" "$HTML_FILE" "$COLOR_RST"
fi

# ---------- Podsumowanie ----------
show_test_summary
