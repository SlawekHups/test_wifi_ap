# 🌐 Dashboard HTML - Network Test Dashboard

Profesjonalny dashboard HTML do monitorowania i zarządzania testami sieci Wi-Fi/LAN.

## 🚀 Uruchamianie

### Sposób 1: Przez launcher (zalecane)
```bash
./start_test.sh
# Wybierz opcję 9: Otwórz Dashboard HTML
```

### Sposób 2: Bezpośrednio
```bash
./start_dashboard.sh
```

### Sposób 3: Ręcznie
```bash
python3 -m http.server 8000
# Otwórz: http://localhost:8000/dashboard.html
```

## ✨ Funkcje Dashboard'a

### 🎮 Panel Kontrolny
- **🔍 Automatyczna Konfiguracja** - Wykryj parametry sieci
- **⚡ Szybki Test** - Test lokalny z raportem
- **🎮 Launcher Menu** - Pełne menu z opcjami
- **🗑️ Wyczyść Pliki** - Usuń stare pliki testowe

### 📊 Statystyki i Wykresy
- **Statystyki Testów** - Liczba testów, średnie prędkości
- **Trend Wydajności** - Wykres download/upload w czasie
- **Siła Sygnału Wi-Fi** - Wykres RSSI z kolorowym kodowaniem
- **Lista Raportów** - Ostatnie raporty z linkami

### 🔄 Automatyczne Odświeżanie
- Dane odświeżane co 30 sekund
- Automatyczne ładowanie nowych raportów
- Wskaźnik statusu systemu

## 🎨 Design

### Nowoczesny Interface
- Gradient background z efektami glassmorphism
- Responsywny design (mobile-friendly)
- Animacje hover i transitions
- Kolorowe wykresy Chart.js

### Kolory i Statusy
- 🟢 **Zielony** - Dobry sygnał Wi-Fi (RSSI > -50 dBm)
- 🟡 **Żółty** - Średni sygnał Wi-Fi (-70 < RSSI < -50 dBm)
- 🔴 **Czerwony** - Słaby sygnał Wi-Fi (RSSI < -70 dBm)

## 📁 Struktura Plików

```
dashboard.html          # Główny plik dashboard'a
start_dashboard.sh      # Skrypt uruchamiający serwer HTTP
docs/DASHBOARD.md       # Ta dokumentacja
```

## 🔧 Wymagania

### Serwer HTTP
- Python 3 (zalecane)
- Python 2.7
- PHP 7+
- Dowolny serwer HTTP

### Przeglądarka
- Obsługa HTML5
- JavaScript enabled
- CSS3 support
- Chart.js (CDN)

## 🌐 URL i Porty

### Domyślne
- **Dashboard**: http://localhost:8000/dashboard.html
- **Port**: 8000 (automatycznie znajdzie wolny)

### Dostęp do plików
- **Wyniki**: http://localhost:8000/results/
- **Raporty HTML**: http://localhost:8000/reports/
- **Konfiguracja**: http://localhost:8000/config/
- **Dokumentacja**: http://localhost:8000/docs/

## 📊 Dane i Wykresy

### Źródła danych
- `results/summary.csv` - Statystyki testów
- `results/*.json` - Dane testów
- `reports/*.html` - Raporty HTML z wykresami

### Typy wykresów
- **Line Chart** - Trend wydajności w czasie
- **Bar Chart** - Siła sygnału Wi-Fi
- **Stat Cards** - Kluczowe metryki

## 🛠️ Konfiguracja

### Port serwera
```bash
# Zmień port w start_dashboard.sh
PORT=8080
```

### Auto-refresh interval
```javascript
// W dashboard.html
setInterval(() => {
    loadTestData();
    loadReports();
}, 30000); // 30 sekund
```

## 🔒 Bezpieczeństwo

### Lokalny serwer
- Serwer działa tylko lokalnie (localhost)
- Brak dostępu z zewnątrz
- Bezpieczne dla danych testowych

### Pliki statyczne
- Tylko odczyt plików
- Brak możliwości modyfikacji
- Izolacja w katalogu projektu

## 🐛 Rozwiązywanie problemów

### Port zajęty
```bash
# Dashboard automatycznie znajdzie wolny port
# Lub zmień port ręcznie w start_dashboard.sh
```

### Brak danych
```bash
# Uruchom testy aby wygenerować dane
./start_test.sh
```

### Błąd serwera HTTP
```bash
# Zainstaluj Python
brew install python3

# Lub użyj PHP
brew install php
```

## 📱 Mobile Support

Dashboard jest w pełni responsywny:
- Adaptuje się do ekranów mobilnych
- Touch-friendly controls
- Zoptymalizowane wykresy
- Szybkie ładowanie

## 🎯 Przyszłe funkcje

- [ ] Eksport danych do Excel
- [ ] Alerty o niskiej wydajności
- [ ] Historia długoterminowa
- [ ] Porównanie testów
- [ ] API dla zewnętrznych narzędzi
