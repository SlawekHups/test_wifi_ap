# 🚀 System Testowania Sieci Wi-Fi/LAN

Profesjonalny system do testowania wydajności sieci Wi-Fi i LAN na macOS z automatyczną konfiguracją i raportowaniem.

## 📁 Struktura projektu

```
test_wifi_ap/
├── 🎮 start_test.sh          # Główny launcher z menu
├── 🔍 auto_config.sh         # Automatyczna konfiguracja sieci
├── ⚡ quick_test.sh          # Szybki test lokalny
├── 🔧 mac_lan_test.sh        # Główny skrypt testowy
├── 🌐 dashboard.html         # Dashboard HTML z wykresami
├── 🚀 start_dashboard.sh     # Uruchamianie dashboard'a
├── 📁 config/                # Pliki konfiguracyjne
│   ├── config.conf           # Główna konfiguracja
│   ├── config_przyklady.conf # Przykłady konfiguracji
│   └── README.md             # Opis katalogu config
├── 📁 docs/                  # Dokumentacja
│   ├── INSTRUKCJA.md         # Pełna instrukcja
│   ├── README.md             # Podstawowa dokumentacja
│   └── README.md             # Opis katalogu docs
├── 📁 results/               # Wyniki testów (CSV, JSON)
│   ├── *.json                # Wyniki iperf3 i speedtest
│   └── summary.csv           # Podsumowanie wszystkich testów
├── 📁 reports/               # Raporty HTML z wykresami
│   └── report_*.html         # Raporty HTML z Chart.js
└── 📁 temp/                  # Pliki tymczasowe
    └── README.md             # Opis katalogu temp
```

## 🚀 Szybki start

### 1. Automatyczna konfiguracja (zalecane)
```bash
./start_test.sh
# Wybierz opcję 1: Automatyczna konfiguracja sieci
```

### 2. Szybki test lokalny
```bash
./quick_test.sh
```

### 3. Dashboard HTML
```bash
./start_dashboard.sh
```

### 4. Ręczne uruchomienie
```bash
./mac_lan_test.sh 127.0.0.1 en0 5 --html
```

## ✨ Funkcje

- ✅ **Automatyczne wykrywanie** konfiguracji sieci
- ✅ **Automatyczne czyszczenie** starych plików
- ✅ **Automatyczne otwieranie** raportów HTML
- ✅ **Testy TCP, UDP, Speedtest** z raportowaniem
- ✅ **Raporty HTML** z wykresami Chart.js
- ✅ **Dashboard HTML** z interaktywnymi wykresami
- ✅ **Bezpieczna struktura** katalogów
- ✅ **Launcher z menu** (10 opcji)

## 📚 Dokumentacja

- **[docs/INSTRUKCJA.md](docs/INSTRUKCJA.md)** - Pełna instrukcja użytkowania
- **[docs/README.md](docs/README.md)** - Podstawowa dokumentacja
- **[docs/DASHBOARD.md](docs/DASHBOARD.md)** - Dokumentacja dashboard'a HTML
- **[config/README.md](config/README.md)** - Opis konfiguracji

## 🔧 Wymagania

- macOS
- iperf3
- jq
- speedtest-cli (opcjonalnie)
- mtr (opcjonalnie)
- Python 3 (dla dashboard'a)

## 🛡️ Bezpieczeństwo

- Pliki konfiguracyjne w katalogu `config/`
- Dokumentacja w katalogu `docs/`
- Wyniki w katalogu `results/` i `reports/`
- Tylko pliki wykonywalne w katalogu głównym
- Automatyczne czyszczenie plików tymczasowych

## 📊 Przykład wyniku

System generuje:
- Raporty HTML z interaktywnymi wykresami
- Pliki CSV z danymi testów
- Podsumowania wydajności sieci
- Analizy siły sygnału Wi-Fi