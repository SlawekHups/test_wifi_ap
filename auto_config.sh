#!/bin/bash
# auto_config_v2.sh - Automatyczne wykrywanie konfiguracji sieci i tworzenie config.conf
# Profesjonalny launcher który wszystko konfiguruje automatycznie

set -euo pipefail

# Zmienne globalne
NON_INTERACTIVE=false

# Parsowanie argumentów
while [[ $# -gt 0 ]]; do
    case $1 in
        --non-interactive|-n)
            NON_INTERACTIVE=true
            shift
            ;;
        --help|-h)
            echo "Użycie: $0 [--non-interactive] [--help]"
            echo "  --non-interactive, -n  Tryb nieinteraktywny (bez pytań użytkownika)"
            echo "  --help, -h            Wyświetl tę pomoc"
            exit 0
            ;;
        *)
            echo "Nieznany argument: $1"
            echo "Użyj --help aby zobaczyć dostępne opcje"
            exit 1
            ;;
    esac
done

# Kolory
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
PURPLE='\033[0;35m'
NC='\033[0m'

# Funkcja wyświetlająca nagłówek
show_header() {
    clear 2>/dev/null || printf '\033[2J\033[H'
    echo -e "${CYAN}╔══════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║                🔍 AUTOMATYCZNA KONFIGURACJA SIECI          ║${NC}"
    echo -e "${CYAN}║                   macOS Network Auto-Detection              ║${NC}"
    echo -e "${CYAN}╚══════════════════════════════════════════════════════════════╝${NC}"
    echo
}

# Funkcja wykrywania interfejsu Wi-Fi (tylko zwraca wartość)
get_wifi_interface() {
    local wifi_iface=""
    
    # Sprawdź interfejsy z połączeniem Wi-Fi
    for iface in en0 en1 en2 wlan0 wlan1; do
        if networksetup -getairportnetwork "$iface" >/dev/null 2>&1; then
            local ssid=$(networksetup -getairportnetwork "$iface" 2>/dev/null | cut -d: -f2 | xargs)
            if [ -n "$ssid" ] && [ "$ssid" != "You are not associated with an AirPort network." ]; then
                wifi_iface="$iface"
                break
            fi
        fi
    done
    
    # Sprawdź interfejsy z routowaniem
    if [ -z "$wifi_iface" ]; then
        for iface in en0 en1 en2; do
            if route get default 2>/dev/null | grep "interface: $iface" >/dev/null; then
                wifi_iface="$iface"
                break
            fi
        done
    fi
    
    # Domyślnie en0
    if [ -z "$wifi_iface" ]; then
        wifi_iface="en0"
    fi
    
    echo "$wifi_iface"
}

# Funkcja wykrywania bramy/routera (tylko zwraca wartość)
get_gateway() {
    local gateway=""
    
    # Metoda 1: route get default
    gateway=$(route get default 2>/dev/null | grep gateway | awk '{print $2}')
    
    # Metoda 2: netstat -rn
    if [ -z "$gateway" ]; then
        gateway=$(netstat -rn | grep default | head -1 | awk '{print $2}')
    fi
    
    # Domyślnie
    if [ -z "$gateway" ]; then
        gateway="192.168.88.1"
    fi
    
    echo "$gateway"
}

# Funkcja wykrywania SSID (tylko zwraca wartość)
get_ssid() {
    local iface="$1"
    local ssid=""
    
    # Metoda 1: networksetup
    if command -v networksetup >/dev/null 2>&1; then
        ssid=$(networksetup -getairportnetwork "$iface" 2>/dev/null | cut -d: -f2 | xargs)
        if [ "$ssid" = "You are not associated with an AirPort network." ]; then
            ssid=""
        fi
    fi
    
    # Metoda 2: system_profiler (bardziej niezawodna)
    if [ -z "$ssid" ] && command -v system_profiler >/dev/null 2>&1; then
        local wifi_info=$(system_profiler SPAirPortDataType 2>/dev/null | grep -A 15 "Current Network Information:")
        if [ -n "$wifi_info" ]; then
            ssid=$(echo "$wifi_info" | grep -E "^[[:space:]]*[^[:space:]]+:" | head -1 | sed 's/^[[:space:]]*//' | cut -d: -f1)
        fi
    fi
    
    # Sprawdź czy to nie jest nagłówek
    if [ -z "$ssid" ] || [ "$ssid" = "Current Network Information" ]; then
        ssid="Unknown"
    fi
    
    echo "$ssid"
}

# Funkcja sprawdzania lokalnego serwera iperf3 (tylko zwraca wartość)
get_iperf_server() {
    if nc -z 127.0.0.1 5201 2>/dev/null; then
        echo "127.0.0.1"
    else
        echo "127.0.0.1"
    fi
}

# Funkcja tworzenia config.conf
create_config() {
    local iface="$1"
    local gateway="$2"
    local ssid="$3"
    local iperf_server="$4"
    
    echo -e "${BLUE}📝 Tworzenie config.conf...${NC}"
    
    # Utwórz katalog config jeśli nie istnieje
    mkdir -p ./config
    
    # Utwórz config.conf w katalogu config
    cat > ./config/config.conf << EOF
# Konfiguracja automatycznie wygenerowana przez auto_config_v2.sh
# Data: $(date)
# Interfejs: $iface
# SSID: $ssid
# Brama: $gateway
# Serwer iperf3: $iperf_server

# === ADRESY IP DO TESTOWANIA ===
# Router główny
ROUTER_IP=$gateway

# Access Point (jeśli inny niż router)
AP_IP=$gateway

# Serwer iperf3 (automatycznie wykryty)
IPERF_SERVER=$iperf_server

# === DOMYŚLNE USTAWIENIA TESTOW ===
# Czas trwania testów TCP (w sekundach)
TCP_DURATION=5

# Interfejs sieciowy (automatycznie wykryty)
NETWORK_INTERFACE=$iface

# Etykieta testu
DEFAULT_LABEL=AutoTest_${ssid}

# === OPCJE TESTOW ===
# Czy uruchamiać MTR (true/false)
ENABLE_MTR=false

# Czy uruchamiać speedtest (true/false)
ENABLE_SPEEDTEST=true

# Czy generować HTML (true/false)
GENERATE_HTML=true

# === INFORMACJE O SIECI ===
# Wykryta konfiguracja:
# - Interfejs: $iface
# - SSID: $ssid
# - Brama: $gateway
# - Serwer iperf3: $iperf_server
EOF
    
    echo -e "${GREEN}✅ Config.conf utworzony pomyślnie!${NC}"
    echo -e "${BLUE}📄 Lokalizacja: $(pwd)/config/config.conf${NC}"
}

# Funkcja uruchamiania testu
run_test() {
    echo -e "${BLUE}🚀 Uruchamianie testu z automatyczną konfiguracją...${NC}"
    echo
    
    if [ -f "./mac_lan_test.sh" ]; then
        ./mac_lan_test.sh --config config/config.conf
    else
        echo -e "${RED}❌ Błąd: Nie znaleziono mac_lan_test.sh${NC}"
        return 1
    fi
}

# Główna funkcja
main() {
    show_header
    
    echo -e "${PURPLE}🎯 Automatyczne wykrywanie konfiguracji sieci${NC}"
    echo -e "${PURPLE}   Ten skrypt wykryje wszystkie parametry sieci i utworzy config.conf${NC}"
    echo
    
    # Sprawdź czy jesteśmy w odpowiednim katalogu
    if [ ! -f "./mac_lan_test.sh" ]; then
        echo -e "${RED}❌ Błąd: Nie znaleziono mac_lan_test.sh${NC}"
        echo -e "${YELLOW}💡 Uruchom skrypt z katalogu zawierającego mac_lan_test.sh${NC}"
        exit 1
    fi
    
    # Wykryj konfigurację sieci
    echo -e "${CYAN}🔍 Faza 1: Wykrywanie konfiguracji sieci${NC}"
    
    local iface=$(get_wifi_interface)
    echo -e "${BLUE}🔍 Wykrywanie interfejsu Wi-Fi...${NC}"
    echo -e "${GREEN}✓ Znaleziono interfejs: $iface${NC}"
    
    local gateway=$(get_gateway)
    echo -e "${BLUE}🔍 Wykrywanie bramy sieciowej...${NC}"
    echo -e "${GREEN}✓ Wykryto bramę: $gateway${NC}"
    
    local ssid=$(get_ssid "$iface")
    echo -e "${BLUE}🔍 Wykrywanie SSID...${NC}"
    echo -e "${GREEN}✓ SSID: $ssid${NC}"
    
    echo
    
    # Sprawdź serwery iperf3
    echo -e "${CYAN}🔍 Faza 2: Sprawdzanie serwerów iperf3${NC}"
    
    local iperf_server=$(get_iperf_server)
    echo -e "${BLUE}🔍 Sprawdzanie lokalnego serwera iperf3...${NC}"
    if nc -z 127.0.0.1 5201 2>/dev/null; then
        echo -e "${GREEN}✓ Lokalny serwer iperf3 jest uruchomiony${NC}"
    else
        echo -e "${YELLOW}⚠️  Brak lokalnego serwera iperf3${NC}"
    fi
    
    echo
    
    # Utwórz konfigurację
    echo -e "${CYAN}📝 Faza 3: Tworzenie konfiguracji${NC}"
    create_config "$iface" "$gateway" "$ssid" "$iperf_server"
    
    echo
    
    # Zapytaj czy uruchomić test (tylko w trybie interaktywnym)
    if [[ "$NON_INTERACTIVE" == "true" ]]; then
        echo -e "${GREEN}✅ Konfiguracja gotowa! (tryb nieinteraktywny)${NC}"
        echo -e "${BLUE}   Uruchom test: ./mac_lan_test.sh --config config/config.conf${NC}"
    else
        echo -e "${YELLOW}❓ Czy chcesz uruchomić test teraz? (y/N): ${NC}"
        read -r answer
        
        if [[ $answer =~ ^[Yy]$ ]]; then
            echo
            run_test
        else
            echo -e "${GREEN}✅ Konfiguracja gotowa! Uruchom test:${NC}"
            echo -e "${BLUE}   ./mac_lan_test.sh --config config/config.conf${NC}"
            echo -e "${BLUE}   lub${NC}"
            echo -e "${BLUE}   ./start_test.sh${NC}"
        fi
    fi
    
    echo
    echo -e "${GREEN}🎉 Gotowe! Konfiguracja została automatycznie wykryta i zapisana.${NC}"
}

# Uruchom główną funkcję
main
