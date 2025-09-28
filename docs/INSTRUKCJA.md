# 📋 Instrukcja obsługi - mac_lan_test.sh

## 🎯 Co to jest?

`mac_lan_test.sh` to profesjonalny skrypt do testowania wydajności sieci Wi-Fi/LAN na macOS. Automatycznie:
- Testuje przepustowość TCP (download/upload)
- Mierzy parametry UDP (przepustowość, straty pakietów, jitter)
- Sprawdza siłę sygnału Wi-Fi (RSSI, kanał, SSID)
- Testuje prędkość internetu (speedtest)
- Generuje raporty CSV i HTML z wykresami

---

## 🚀 Szybki start

### Krok 1: Przygotowanie

```bash
# 1. Przejdź do katalogu ze skryptem
cd /Users/slawek/test_wifi_ap

# 2. Sprawdź czy masz wymagane programy
which iperf3 jq speedtest-cli

# 3. Jeśli brakuje, zainstaluj:
brew install iperf3 jq speedtest-cli
```

### Krok 2: Uruchomienie testu

#### Opcja A: Launcher z menu (zalecana)
```bash
./start_test.sh
```

#### Opcja B: Szybki test lokalny
```bash
./quick_test.sh
```

#### Opcja C: Ręczne uruchomienie
```bash
# Test lokalny (najprostszy)
./mac_lan_test.sh 127.0.0.1 en0 5 --html

# Test do routera
./mac_lan_test.sh 192.168.88.1 en0 10 --label "Biuro" --html
```

---

## 🎮 Launcher z menu (start_test.sh)

### Opcje menu:
- **1. 🔍 Automatyczna konfiguracja sieci** - Wykrywa wszystkie parametry sieci i tworzy config.conf
- **2. 🏠 Test lokalny** - Test do 127.0.0.1 (wymaga lokalnego serwera iperf3)
- **3. 🌐 Test do routera** - Test do 192.168.88.1
- **4. 📡 Test do Access Point** - Test do 192.168.88.10
- **5. ⚙️ Test z konfiguracji** - Używa config.conf
- **6. 🔧 Edytuj konfigurację** - Otwiera config.conf w edytorze
- **7. 📊 Pokaż ostatnie wyniki** - Wyświetla podsumowanie
- **8. 🗑️ Wyczyść stare pliki** - Usuwa pliki starsze niż 7 dni
- **9. ❌ Wyjście**

### Funkcje launcher'a:
- ✅ **Automatyczne czyszczenie** starych plików przed testem
- ✅ **Automatyczne otwieranie** raportu HTML w przeglądarce
- ✅ **Kolorowy interfejs** z ikonami
- ✅ **Wyświetlanie ostatnich wyników**
- ✅ **Edytor konfiguracji**

### Automatyczne czyszczenie:
Skrypt automatycznie usuwa pliki starsze niż 7 dni:
- `*.json` - Wyniki testów iperf3 i speedtest
- `*.html` - Raporty HTML
- `*.txt` - Pliki MTR

**Uwaga:** Czyszczenie działa tylko w trybie normalnym (nie w --dry-run)

---

## 🔍 Automatyczna konfiguracja sieci (auto_config.sh)

### Co robi automatyczna konfiguracja:
- **🔍 Wykrywa interfejs Wi-Fi** - Znajduje aktywny interfejs sieciowy
- **🌐 Wykrywa bramę sieciową** - Automatycznie znajduje adres IP routera
- **📶 Wykrywa SSID** - Pobiera nazwę sieci Wi-Fi
- **🔧 Sprawdza serwery iperf3** - Wykrywa dostępne serwery do testów
- **📝 Tworzy config.conf** - Generuje plik konfiguracyjny z wszystkimi parametrami

### Jak uruchomić:
```bash
./auto_config.sh
```

### Przykład działania:
```
🔍 Faza 1: Wykrywanie konfiguracji sieci
✓ Znaleziono interfejs: en0
✓ Wykryto bramę: 192.168.88.1
✓ SSID: Air_hUps_apple_5G

🔍 Faza 2: Sprawdzanie serwerów iperf3
✓ Lokalny serwer iperf3 jest uruchomiony

📝 Faza 3: Tworzenie konfiguracji
✅ Config.conf utworzony pomyślnie!
```

### Wygenerowany config.conf:
```ini
# Konfiguracja automatycznie wygenerowana
ROUTER_IP=192.168.88.1
AP_IP=192.168.88.1
IPERF_SERVER=127.0.0.1
NETWORK_INTERFACE=en0
DEFAULT_LABEL=AutoTest_Air_hUps_apple_5G
ENABLE_MTR=false
ENABLE_SPEEDTEST=true
GENERATE_HTML=true
```

---

## ⚙️ Tryby uruchamiania

### 1. Tryb podstawowy (argumenty)

```bash
./mac_lan_test.sh <IP_SERWERA> <INTERFEJS> <CZAS> [OPCJE]
```

**Przykłady:**
```bash
# Test 5-sekundowy do routera
./mac_lan_test.sh 192.168.88.1 en0 5

# Test z etykietą i HTML
./mac_lan_test.sh 192.168.88.1 en0 10 --label "Sala konferencyjna" --html

# Test bez speedtest i MTR
./mac_lan_test.sh 127.0.0.1 en0 3 --no-speedtest --no-mtr
```

### 2. Tryb konfiguracji (zalecany)

```bash
./mac_lan_test.sh --config config.conf
```

**Korzyści:**
- ✅ Wszystkie ustawienia w jednym pliku
- ✅ Łatwe przełączanie między różnymi testami
- ✅ Brak potrzeby pamiętania argumentów

---

## 📝 Konfiguracja krok po kroku

### Krok 1: Edytuj plik konfiguracji

```bash
nano config.conf
```

### Krok 2: Ustaw podstawowe parametry

```ini
# Serwer iperf3 do testowania
IPERF_SERVER=127.0.0.1        # Lokalny test
# IPERF_SERVER=192.168.88.1   # Test do routera
# IPERF_SERVER=192.168.88.10  # Test do AP

# Czas trwania testów TCP
TCP_DURATION=5

# Etykieta testu
DEFAULT_LABEL=TestKonfigurowany
```

### Krok 3: Włącz/wyłącz testy

```ini
# Czy uruchamiać MTR (wymaga sudo)
ENABLE_MTR=false

# Czy uruchamiać speedtest internetu
ENABLE_SPEEDTEST=true

# Czy generować raport HTML
GENERATE_HTML=true
```

### Krok 4: Uruchom test

```bash
./mac_lan_test.sh --config config.conf
```

---

## 🔧 Różne scenariusze testów

### Test lokalny (loopback)
```bash
# Uruchom serwer iperf3 w drugim terminalu:
iperf3 -s

# W pierwszym terminalu:
./mac_lan_test.sh 127.0.0.1 en0 5 --label "TestLokalny" --html
```

### Test do routera
```bash
# Jeśli router ma iperf3:
./mac_lan_test.sh 192.168.88.1 en0 10 --label "TestRouter" --html

# Jeśli router nie ma iperf3:
./mac_lan_test.sh 192.168.88.1 en0 10 --label "TestRouter" --html --no-mtr
```

### Test do Access Point
```bash
# Znajdź IP AP:
arp -a | grep -E "192\.168\.88\."

# Test do AP:
./mac_lan_test.sh 192.168.88.10 en0 8 --label "TestAP" --html
```

### Test długoterminowy
```bash
# Edytuj config.conf:
# TCP_DURATION=30
# DEFAULT_LABEL=TestDługi

./mac_lan_test.sh --config config.conf
```

---

## 📊 Interpretacja wyników

### Wartości RSSI (siła sygnału Wi-Fi)
- **-30 do -50 dBm**: Doskonały sygnał
- **-50 do -70 dBm**: Dobry sygnał
- **-70 do -80 dBm**: Słaby sygnał
- **Poniżej -80 dBm**: Bardzo słaby sygnał

### Przepustowość TCP
- **Lokalny test**: 100+ Gbps (normalne)
- **Gigabit LAN**: 900+ Mbps
- **Wi-Fi 6**: 500+ Mbps
- **Wi-Fi 5**: 200+ Mbps

### UDP (straty pakietów)
- **< 1%**: Doskonałe
- **1-5%**: Dobre
- **> 5%**: Problematyczne

---

## 📁 Struktura plików wynikowych

```
results/
├── summary.csv                    # Podsumowanie wszystkich testów
├── report_*.html                  # Raporty HTML z wykresami
├── iperf_tcp_*.json              # Wyniki TCP download
├── iperf_tcp_reverse_*.json      # Wyniki TCP upload
├── iperf_udp_*.json              # Wyniki UDP
├── speedtest_*.json              # Wyniki speedtest
└── meta_*.json                   # Metadane testu
```

---

## 🛠️ Rozwiązywanie problemów

### Problem: "Brak: iperf3"
```bash
brew install iperf3
```

### Problem: "Serwer iperf3 niedostępny"
```bash
# Sprawdź czy serwer działa:
nc -z 192.168.88.1 5201

# Uruchom serwer lokalnie:
iperf3 -s
```

### Problem: "Brak uprawnień sudo" (MTR)
```bash
# Uruchom z sudo:
sudo ./mac_lan_test.sh 192.168.88.1 en0 5 --html

# Lub wyłącz MTR:
./mac_lan_test.sh 192.168.88.1 en0 5 --html --no-mtr
```

### Problem: Puste wykresy w HTML
```bash
# Sprawdź czy CSV ma dane:
tail -3 results/summary.csv

# Uruchom test ponownie:
rm results/summary.csv
./mac_lan_test.sh --config config.conf
```

---

## 🎨 Opcje zaawansowane

### Wszystkie dostępne opcje
```bash
./mac_lan_test.sh [OPCJE] [<IP> <INTERFEJS> <CZAS>]

Opcje:
  --config FILE      - załaduj konfigurację z pliku
  --label "tekst"     - etykieta testu
  --no-mtr           - pomiń test MTR
  --no-speedtest     - pomiń test speedtest
  --dry-run          - symuluj testy bez wykonywania
  --html             - generuj raport HTML
  -h, --help         - pokaż pomoc
```

### Tryb dry-run (test bez rzeczywistych pomiarów)
```bash
./mac_lan_test.sh 192.168.88.1 en0 5 --dry-run --html
```

### Mieszane użycie konfiguracji i argumentów
```bash
# Konfiguracja + dodatkowe opcje
./mac_lan_test.sh --config config.conf --label "TestSpecjalny"

# Konfiguracja + wyłączenie niektórych testów
./mac_lan_test.sh --config config.conf --no-speedtest
```

---

## 📈 Analiza wyników

### Raport HTML
- Otwiera się automatycznie w przeglądarce
- Zawiera interaktywne wykresy (Chart.js)
- Pokazuje porównanie między testami
- Tabela ze szczegółowymi danymi

### Plik CSV
```bash
# Wyświetl ostatnie wyniki:
tail -5 results/summary.csv

# Analizuj dane:
cat results/summary.csv | cut -d';' -f9,10 | tail -10
```

---

## 🔄 Automatyzacja testów

### Test co 5 minut
```bash
# Stwórz skrypt:
cat > test_auto.sh << 'EOF'
#!/bin/bash
while true; do
  ./mac_lan_test.sh --config config.conf
  sleep 300  # 5 minut
done
EOF

chmod +x test_auto.sh
./test_auto.sh
```

### Test w różnych lokalizacjach
```bash
# Stwórz różne konfiguracje:
cp config.conf config_biuro.conf
cp config.conf config_sala.conf

# Edytuj każdą konfigurację:
# config_biuro.conf: DEFAULT_LABEL=Biuro
# config_sala.conf: DEFAULT_LABEL=Sala

# Uruchom testy:
./mac_lan_test.sh --config config_biuro.conf
./mac_lan_test.sh --config config_sala.conf
```

---

## 📞 Wsparcie

### Sprawdzenie wersji i zależności
```bash
# Wersje programów:
iperf3 --version
jq --version
speedtest-cli --version

# Sprawdzenie interfejsów sieciowych:
ifconfig | grep "en0" -A 5
```

### Debugowanie
```bash
# Uruchom z debugowaniem:
bash -x ./mac_lan_test.sh 192.168.88.1 en0 5

# Sprawdź logi:
tail -f /var/log/system.log | grep -i network
```

---

## 🎯 Najlepsze praktyki

1. **Zawsze używaj --html** dla wizualizacji wyników
2. **Testuj w różnych porach dnia** - wydajność Wi-Fi się zmienia
3. **Porównuj wyniki** - uruchamiaj testy w tych samych warunkach
4. **Używaj konfiguracji** - łatwiej zarządzać różnymi scenariuszami
5. **Regularne testy** - monitoruj jakość sieci w czasie

---

## 📋 Checklist przed testem

- [ ] Serwer iperf3 uruchomiony (lokalnie lub zdalnie)
- [ ] Połączenie Wi-Fi stabilne
- [ ] Brak innych aplikacji obciążających sieć
- [ ] Konfiguracja skorygowana do potrzeb
- [ ] Katalog `results/` istnieje
- [ ] Wymagane programy zainstalowane (iperf3, jq)

---

**Gotowy do testowania! 🚀**
