#!/bin/bash
# start_dashboard.sh - Uruchamia dashboard HTML dla systemu testowania sieci

set -euo pipefail

# Kolory
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

# Funkcja wyświetlająca nagłówek
show_header() {
    clear 2>/dev/null || printf '\033[2J\033[H'
    echo -e "${CYAN}╔══════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║                    🌐 DASHBOARD HTML                        ║${NC}"
    echo -e "${CYAN}║                   Network Test Dashboard                   ║${NC}"
    echo -e "${CYAN}╚══════════════════════════════════════════════════════════════╝${NC}"
    echo
}

# Funkcja sprawdzania portu
check_port() {
    local port="$1"
    if lsof -Pi :$port -sTCP:LISTEN -t >/dev/null 2>&1; then
        return 0
    else
        return 1
    fi
}

# Funkcja znajdowania wolnego portu
find_free_port() {
    local port=8000
    while check_port $port; do
        port=$((port + 1))
        if [ $port -gt 8100 ]; then
            echo -e "${RED}❌ Nie można znaleźć wolnego portu (8000-8100)${NC}"
            exit 1
        fi
    done
    echo $port
}

# Funkcja uruchamiania serwera HTTP
start_server() {
    local port="$1"
    local dashboard_file="$2"
    
    echo -e "${BLUE}🚀 Uruchamianie serwera HTTP na porcie $port...${NC}"
    echo -e "${GREEN}📊 Dashboard: http://localhost:$port/dashboard.html${NC}"
    echo -e "${YELLOW}💡 Naciśnij Ctrl+C aby zatrzymać serwer${NC}"
    echo
    
    # Sprawdź czy istnieje serwer z API
    if [ -f "./server_with_api.py" ]; then
        echo -e "${GREEN}⚡ Uruchamianie serwera z API...${NC}"
        echo -e "${BLUE}🔧 API endpoint: http://localhost:$port/execute_script${NC}"
        
        # Uruchom serwer z API
        if command -v python3 >/dev/null 2>&1; then
            python3 server_with_api.py $port
        elif command -v python >/dev/null 2>&1; then
            python server_with_api.py $port
        else
            echo -e "${RED}❌ Błąd: Python nie jest dostępny${NC}"
            echo -e "${YELLOW}💡 Zainstaluj: brew install python3${NC}"
            exit 1
        fi
    else
        echo -e "${YELLOW}⚠️  Serwer z API nie znaleziony, uruchamianie standardowego serwera${NC}"
        echo -e "${YELLOW}⚠️  UWAGA: Dashboard będzie działał tylko w trybie symulacji${NC}"
        
        # Uruchom prosty serwer HTTP
        if command -v python3 >/dev/null 2>&1; then
            python3 -m http.server $port
        elif command -v python >/dev/null 2>&1; then
            python -m SimpleHTTPServer $port
        elif command -v php >/dev/null 2>&1; then
            php -S localhost:$port
        else
            echo -e "${RED}❌ Błąd: Brak obsługiwanego serwera HTTP${NC}"
            echo -e "${YELLOW}💡 Zainstaluj: brew install python3${NC}"
            exit 1
        fi
    fi
}

# Funkcja otwierania dashboard'a w przeglądarce
open_dashboard() {
    local port="$1"
    local dashboard_url="http://localhost:$port/dashboard.html"
    
    echo -e "${BLUE}🌐 Otwieranie dashboard'a w przeglądarce...${NC}"
    
    # Poczekaj chwilę na uruchomienie serwera
    sleep 2
    
    # Otwórz w przeglądarce
    if command -v open >/dev/null 2>&1; then
        open "$dashboard_url"
    elif command -v xdg-open >/dev/null 2>&1; then
        xdg-open "$dashboard_url"
    else
        echo -e "${YELLOW}⚠️  Otwórz ręcznie: $dashboard_url${NC}"
    fi
}

# Funkcja sprawdzania zależności
check_dependencies() {
    echo -e "${BLUE}🔍 Sprawdzanie zależności...${NC}"
    
    local missing_deps=()
    
    if ! command -v python3 >/dev/null 2>&1 && ! command -v python >/dev/null 2>&1 && ! command -v php >/dev/null 2>&1; then
        missing_deps+=("python3 lub php")
    fi
    
    if [ ${#missing_deps[@]} -gt 0 ]; then
        echo -e "${RED}❌ Brakujące zależności:${NC}"
        for dep in "${missing_deps[@]}"; do
            echo -e "${RED}   - $dep${NC}"
        done
        echo -e "${YELLOW}💡 Zainstaluj: brew install python3${NC}"
        exit 1
    fi
    
    echo -e "${GREEN}✅ Wszystkie zależności dostępne${NC}"
}

# Główna funkcja
main() {
    show_header
    
    echo -e "${CYAN}🎯 Uruchamianie dashboard'a HTML dla systemu testowania sieci${NC}"
    echo
    
    # Sprawdź czy jesteśmy w odpowiednim katalogu
    if [ ! -f "./dashboard.html" ]; then
        echo -e "${RED}❌ Błąd: Nie znaleziono dashboard.html${NC}"
        echo -e "${YELLOW}💡 Uruchom skrypt z katalogu zawierającego dashboard.html${NC}"
        exit 1
    fi
    
    # Sprawdź zależności
    check_dependencies
    
    # Znajdź wolny port
    local port=$(find_free_port)
    echo -e "${GREEN}✓ Znaleziono wolny port: $port${NC}"
    
    # Sprawdź czy katalog results istnieje
    if [ ! -d "./results" ]; then
        echo -e "${YELLOW}⚠️  Katalog results nie istnieje, tworzę...${NC}"
        mkdir -p ./results
    fi
    
    echo
    
    # Uruchom serwer w tle i otwórz dashboard
    start_server "$port" "./dashboard.html" &
    local server_pid=$!
    
    # Otwórz dashboard w przeglądarce
    open_dashboard "$port"
    
    echo -e "${GREEN}🎉 Dashboard uruchomiony pomyślnie!${NC}"
    echo -e "${BLUE}📊 URL: http://localhost:$port/dashboard.html${NC}"
    echo -e "${YELLOW}💡 Serwer działa w tle (PID: $server_pid)${NC}"
    echo
    
    # Poczekaj na sygnał przerwania
    trap "echo -e '\n${YELLOW}🛑 Zatrzymywanie serwera...${NC}'; kill $server_pid 2>/dev/null; echo -e '${GREEN}✅ Serwer zatrzymany${NC}'; exit 0" INT TERM
    
    # Czekaj na zakończenie serwera
    wait $server_pid
}

# Uruchom główną funkcję
main
