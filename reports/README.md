# Katalog `reports/`

Ten katalog zawiera raporty HTML wygenerowane przez skrypty testujące sieć.

## Pliki:

- `report_*.html` - Raporty HTML z wynikami testów sieci, zawierające:
  - Wykresy Chart.js z danymi testów
  - Statystyki wydajności (download, upload, ping)
  - Informacje o sieci Wi-Fi (SSID, RSSI, kanał)
  - Metadane testów (czas, etykieta, interfejs)

## Format nazw plików:

```
report_YYYY-MM-DDTHH:MM:SS+TZ_label.html
```

Przykład:
```
report_2025-09-25T21:05:46+0200_autotest_air_hups_apple_5g.html
```

## Funkcje raportów:

- **Interaktywne wykresy** - Wykresy Chart.js z danymi testów
- **Statystyki** - Podsumowanie wydajności sieci
- **Informacje Wi-Fi** - Szczegóły połączenia bezprzewodowego
- **Historia testów** - Porównanie z poprzednimi testami
- **Eksport danych** - Możliwość pobrania danych

## Ważne:

- Raporty HTML są automatycznie generowane po każdym teście (jeśli włączona opcja `--html`)
- Stare raporty (starsze niż 7 dni) są automatycznie usuwane przez skrypty
- Raporty można otwierać bezpośrednio w przeglądarce
- Dashboard HTML automatycznie ładuje i wyświetla te raporty

## Dostęp przez Dashboard:

Dashboard HTML (`dashboard.html`) automatycznie:
- Ładuje listę dostępnych raportów
- Wyświetla je w sekcji "Ostatnie Raporty"
- Umożliwia otwieranie i pobieranie raportów
- Odświeża listę co 30 sekund
