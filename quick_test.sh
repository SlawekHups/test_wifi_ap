#!/bin/bash
# quick_test.sh - Szybki test sieci bez menu
# Uruchamia test lokalny z automatycznym czyszczeniem i otwieraniem raportu

set -euo pipefail

echo "🚀 Uruchamianie szybkiego testu sieci..."
echo

# Przejdź do katalogu ze skryptem
cd "$(dirname "$0")"

# Sprawdź czy mac_lan_test.sh istnieje
if [ ! -f "./mac_lan_test.sh" ]; then
    echo "❌ Błąd: Nie znaleziono mac_lan_test.sh"
    exit 1
fi

# Uruchom test lokalny
echo "📡 Test lokalny (127.0.0.1)..."
echo "💡 Upewnij się, że serwer iperf3 jest uruchomiony: iperf3 -s"
echo

./mac_lan_test.sh 127.0.0.1 en0 5 --label "QuickTest" --html --no-mtr

echo
echo "✅ Test zakończony!"
echo "📊 Raport HTML został otwarty w przeglądarce"
