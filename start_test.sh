#!/bin/bash
# start_test.sh - Automatyczny launcher dla mac_lan_test.sh
# Uruchamia test sieci z automatycznym czyszczeniem i generowaniem raportu

set -euo pipefail

# Kolory dla wyświetlania
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Funkcja wyświetlająca nagłówek
show_header() {
    printf '\033[2J\033[H' 2>/dev/null || true
    echo -e "${CYAN}╔══════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║                    🚀 LAUNCHER TESTÓW SIECI                 ║${NC}"
    echo -e "${CYAN}║                   macOS Wi-Fi/LAN Performance              ║${NC}"
    echo -e "${CYAN}╚══════════════════════════════════════════════════════════════╝${NC}"
    echo
}

# Funkcja wyświetlająca aktualną konfigurację
show_current_config() {
    echo -e "${BLUE}📋 Aktualna konfiguracja sieci:${NC}"
    
    if [ -f "./config/config.conf" ]; then
        # Wczytaj konfigurację
        source ./config/config.conf 2>/dev/null || true
        
        echo -e "  ${GREEN}🌐 SSID:${NC} ${SSID:-Unknown}"
        echo -e "  ${GREEN}📡 Interfejs:${NC} ${NETWORK_INTERFACE:-en0}"
        echo -e "  ${GREEN}🏠 Router:${NC} ${ROUTER_IP:-192.168.88.1}"
        echo -e "  ${GREEN}📶 Access Point:${NC} ${AP_IP:-192.168.88.1}"
        echo -e "  ${GREEN}⚡ Serwer iperf3:${NC} ${IPERF_SERVER:-127.0.0.1}"
        echo -e "  ${GREEN}⏱️  Czas testów:${NC} ${TCP_DURATION:-5}s"
        echo -e "  ${GREEN}🏷️  Etykieta:${NC} ${DEFAULT_LABEL:-AutoTest}"
        echo -e "  ${GREEN}🔍 MTR:${NC} ${ENABLE_MTR:-false}"
        echo -e "  ${GREEN}🌐 Speedtest:${NC} ${ENABLE_SPEEDTEST:-true}"
        echo -e "  ${GREEN}📊 HTML:${NC} ${GENERATE_HTML:-true}"
    else
        echo -e "  ${YELLOW}⚠️  Brak pliku konfiguracji${NC}"
        echo -e "  ${BLUE}💡 Uruchom opcję 1 aby wygenerować konfigurację${NC}"
    fi
    echo
}

# Funkcja potwierdzenia testu
confirm_test() {
    local desc="$1"
    echo -e "${YELLOW}⚠️  Potwierdzenie uruchomienia testu${NC}"
    echo -e "${BLUE}📋 Opis: ${desc}${NC}"
    echo -e "${CYAN}❓ Czy chcesz kontynuować? (y/N): ${NC}"
    read -r answer
    [[ $answer =~ ^[Yy]$ ]]
}

# Funkcja potwierdzenia testu sieciowego
confirm_network_test() {
    local desc="$1"
    echo -e "${RED}⚠️  UWAGA: Test sieciowy${NC}"
    echo -e "${BLUE}📋 Opis: ${desc}${NC}"
    echo -e "${YELLOW}🔍 Ten test będzie:${NC}"
    echo -e "   • Wysyłać dane przez sieć${NC}"
    echo -e "   • Testować wydajność sieci${NC}"
    echo -e "   • Generować ruch sieciowy${NC}"
    echo -e "   • Trwać kilka minut${NC}"
    echo
    echo -e "${CYAN}❓ Czy na pewno chcesz uruchomić test sieciowy? (y/N): ${NC}"
    read -r answer
    [[ $answer =~ ^[Yy]$ ]]
}

# Funkcja uruchamiająca test z zabezpieczeniami
run_test() {
    local type="$1"
    local desc="$2"
    local command="$3"
    
    # Pierwsze potwierdzenie
    if ! confirm_test "$desc"; then
        echo -e "${YELLOW}❌ Test anulowany przez użytkownika.${NC}"
        echo -e "${BLUE}Press Enter to continue...${NC}"
        read -r
        return 1
    fi
    
    # Drugie potwierdzenie dla testów sieciowych
    if [[ "$type" == "router" || "$type" == "ap" || "$type" == "config" ]]; then
        if ! confirm_network_test "$desc"; then
            echo -e "${YELLOW}❌ Test anulowany przez użytkownika.${NC}"
            echo -e "${BLUE}Press Enter to continue...${NC}"
            read -r
            return 1
        fi
    fi
    
    show_header
    echo -e "${BLUE}🚀 Uruchamianie testu: ${desc}...${NC}"
    echo
    
    # Czyszczenie przed każdym testem
    cleanup_old_files
    
    # Uruchom test
    if eval "$command"; then
        echo -e "${GREEN}✅ Test '${desc}' zakończony!${NC}"
        # Otwórz raport HTML jeśli został wygenerowany
        local latest_html=$(find ./reports -name "report_*.html" -type f -printf '%T@ %p\n' 2>/dev/null | sort -n | tail -1 | cut -d' ' -f2-)
        if [ -n "$latest_html" ]; then
            echo -e "${BLUE}📊 Otwieranie raportu HTML...${NC}"
            open "$latest_html"
        fi
    else
        echo -e "${RED}❌ Test '${desc}' zakończony błędem.${NC}"
    fi
    echo
    echo -e "${BLUE}Press Enter to continue...${NC}"
    read -r
}

# Funkcja wyświetlająca menu
show_menu() {
    echo -e "${BLUE}📋 Dostępne opcje:${NC}"
    echo -e "  ${GREEN}1.${NC} 🔍 Automatyczna konfiguracja sieci"
    echo -e "  ${GREEN}2.${NC} 🏠 Test lokalny (127.0.0.1)"
    echo -e "  ${GREEN}3.${NC} 🌐 Test do routera (192.168.88.1)"
    echo -e "  ${GREEN}4.${NC} 📡 Test do Access Point (192.168.88.10)"
    echo -e "  ${GREEN}5.${NC} ⚙️  Test z konfiguracji (config/config.conf)"
    echo -e "  ${GREEN}6.${NC} 🔧 Edytuj konfigurację"
    echo -e "  ${GREEN}7.${NC} 📊 Pokaż ostatnie wyniki"
    echo -e "  ${GREEN}8.${NC} 🗑️  Wyczyść stare pliki"
    echo -e "  ${GREEN}9.${NC} 🌐 Otwórz Dashboard HTML"
    echo -e "  ${GREEN}10.${NC} ❌ Wyjście"
    echo
}

# Funkcja czyszcząca stare pliki
cleanup_old_files() {
    echo -e "${YELLOW}🗑️  Czyszczenie starych plików...${NC}"
    
    local count=0
    
    # Usuń pliki starsze niż 7 dni
    if [ -d "./results" ]; then
        # Usuń stare pliki JSON (starsze niż 7 dni)
        find ./results -name "*.json" -mtime +7 -delete 2>/dev/null && ((count++)) || true
        
        # Usuń stare pliki HTML (starsze niż 7 dni)
        find ./results -name "*.html" -mtime +7 -delete 2>/dev/null && ((count++)) || true
        
        # Usuń stare pliki TXT (starsze niż 7 dni)
        find ./results -name "*.txt" -mtime +7 -delete 2>/dev/null && ((count++)) || true
    fi
    
    if [ $count -gt 0 ]; then
        echo -e "${GREEN}✓ Usunięto stare pliki (starsze niż 7 dni)${NC}"
    else
        echo -e "${BLUE}ℹ️  Brak starych plików do usunięcia${NC}"
    fi
    
    echo
}

# Funkcja wyświetlająca ostatnie wyniki
show_recent_results() {
    echo -e "${BLUE}📊 Ostatnie wyniki testów:${NC}"
    echo
    
    if [ -f "./results/summary.csv" ]; then
        echo -e "${CYAN}📈 Podsumowanie CSV:${NC}"
        tail -5 "./results/summary.csv" | while IFS=';' read -r timestamp label iface ssid rssi noise channel gateway tcp_mbps tcpr_mbps udp_mbps udp_loss udp_jitter dl_mbps ul_mbps ping_ms; do
            # Usuń cudzysłowy
            timestamp=$(echo "$timestamp" | tr -d '"')
            label=$(echo "$label" | tr -d '"')
            ssid=$(echo "$ssid" | tr -d '"')
            rssi=$(echo "$rssi" | tr -d '"')
            
            echo -e "  ${GREEN}📅${NC} $timestamp"
            echo -e "  ${GREEN}🏷️ ${NC} $label"
            echo -e "  ${GREEN}📶${NC} $ssid (RSSI: ${rssi} dBm)"
            echo -e "  ${GREEN}⬇️ ${NC} TCP Download: ${tcp_mbps} Mbps"
            echo -e "  ${GREEN}⬆️ ${NC} TCP Upload: ${tcpr_mbps} Mbps"
            echo -e "  ${GREEN}📡${NC} UDP: ${udp_mbps} Mbps"
            echo
        done
    else
        echo -e "${YELLOW}⚠️  Brak plików z wynikami${NC}"
    fi
    
    # Pokaż ostatnie pliki HTML
    local latest_html=$(find ./reports -name "report_*.html" -type f -printf '%T@ %p\n' 2>/dev/null | sort -n | tail -1 | cut -d' ' -f2-)
    if [ -n "$latest_html" ]; then
        echo -e "${CYAN}📊 Ostatni raport HTML:${NC}"
        echo -e "  ${GREEN}📄${NC} $latest_html"
        echo
    fi
}

# Funkcja uruchamiająca test
run_test() {
    local test_type="$1"
    local test_label="$2"
    local test_command="$3"
    
    echo -e "${BLUE}🚀 Uruchamianie: $test_label${NC}"
    echo -e "${CYAN}📝 Komenda: $test_command${NC}"
    echo
    
    # Czyszczenie przed testem
    cleanup_old_files
    
    # Uruchomienie testu
    echo -e "${YELLOW}⏳ Test w toku...${NC}"
    echo
    
    if eval "$test_command"; then
        echo
        echo -e "${GREEN}✅ Test zakończony pomyślnie!${NC}"
        
        # Znajdź najnowszy plik HTML i otwórz go
        local latest_html=$(find ./reports -name "report_*.html" -type f -printf '%T@ %p\n' 2>/dev/null | sort -n | tail -1 | cut -d' ' -f2-)
        if [ -n "$latest_html" ]; then
            echo -e "${BLUE}📊 Otwieranie raportu HTML...${NC}"
            open "$latest_html"
        fi
        
        echo -e "${GREEN}🎉 Raport HTML został otwarty w przeglądarce!${NC}"
    else
        echo
        echo -e "${RED}❌ Test zakończony z błędami${NC}"
        echo -e "${YELLOW}💡 Sprawdź czy serwer iperf3 jest uruchomiony${NC}"
    fi
    
    echo
    echo -e "${BLUE}Press Enter to continue...${NC}"
    read -r
}

# Funkcja edytowania konfiguracji
edit_config() {
    echo -e "${BLUE}🔧 Edytowanie konfiguracji...${NC}"
    echo
    
    if command -v nano >/dev/null 2>&1; then
        nano config/config.conf
    elif command -v vim >/dev/null 2>&1; then
        vim config/config.conf
    elif command -v vi >/dev/null 2>&1; then
        vi config/config.conf
    else
        echo -e "${RED}❌ Brak edytora tekstu (nano, vim, vi)${NC}"
        echo -e "${YELLOW}💡 Zainstaluj: brew install nano${NC}"
    fi
    
    echo
    echo -e "${BLUE}Press Enter to continue...${NC}"
    read -r
}

# Główna pętla programu
main() {
        while true; do
            show_header
            show_current_config
            show_menu
        
        echo -e "${CYAN}Wybierz opcję (1-10): ${NC}"
        read -r choice
        
        case $choice in
            1)
                echo -e "${BLUE}🔍 Uruchamianie automatycznej konfiguracji...${NC}"
                if [ -f "./auto_config.sh" ]; then
                    ./auto_config.sh
                else
                    echo -e "${RED}❌ Błąd: Nie znaleziono auto_config.sh${NC}"
                    echo -e "${BLUE}Press Enter to continue...${NC}"
                    read -r
                fi
                ;;
            2)
                run_test "local" "Test lokalny" "./mac_lan_test.sh 127.0.0.1 en0 5 --label \"TestLokalny\" --html --no-mtr"
                ;;
            3)
                run_test "router" "Test do routera" "./mac_lan_test.sh 192.168.88.1 en0 10 --label \"TestRouter\" --html --no-mtr"
                ;;
            4)
                run_test "ap" "Test do Access Point" "./mac_lan_test.sh 192.168.88.10 en0 8 --label \"TestAP\" --html --no-mtr"
                ;;
            5)
                run_test "config" "Test z konfiguracji" "./mac_lan_test.sh --config config/config.conf"
                ;;
            6)
                edit_config
                ;;
            7)
                show_header
                show_recent_results
                echo -e "${BLUE}Press Enter to continue...${NC}"
                read -r
                ;;
            8)
                show_header
                cleanup_old_files
                echo -e "${BLUE}Press Enter to continue...${NC}"
                read -r
                ;;
            9)
                echo -e "${BLUE}🌐 Uruchamianie dashboard'a HTML...${NC}"
                if [ -f "./start_dashboard.sh" ]; then
                    ./start_dashboard.sh
                else
                    echo -e "${RED}❌ Błąd: Nie znaleziono start_dashboard.sh${NC}"
                    echo -e "${BLUE}Press Enter to continue...${NC}"
                    read -r
                fi
                ;;
            10)
                echo -e "${GREEN}👋 Dziękujemy za używanie launcher'a testów sieci!${NC}"
                exit 0
                ;;
            *)
                echo -e "${RED}❌ Nieprawidłowy wybór. Wybierz 1-10.${NC}"
                sleep 2
                ;;
        esac
    done
}

# Sprawdź czy jesteśmy w odpowiednim katalogu
if [ ! -f "./mac_lan_test.sh" ]; then
    echo -e "${RED}❌ Błąd: Nie znaleziono mac_lan_test.sh${NC}"
    echo -e "${YELLOW}💡 Uruchom skrypt z katalogu zawierającego mac_lan_test.sh${NC}"
    exit 1
fi

# Sprawdź uprawnienia
if [ ! -x "./mac_lan_test.sh" ]; then
    echo -e "${YELLOW}⚠️  Ustawianie uprawnień wykonywania...${NC}"
    chmod +x ./mac_lan_test.sh
fi

# Uruchom główną pętlę
main
