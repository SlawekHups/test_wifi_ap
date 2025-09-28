# Katalog konfiguracji

Ten katalog zawiera pliki konfiguracyjne dla systemu testowania sieci.

## Pliki:

- **`config.conf`** - Główny plik konfiguracyjny (generowany automatycznie)
- **`config_przyklady.conf`** - Przykłady różnych konfiguracji

## Uwagi:

- Plik `config.conf` jest automatycznie generowany przez `auto_config.sh`
- Można go edytować ręcznie lub przez launcher (`start_test.sh` → opcja 6)
- Plik `config_przyklady.conf` zawiera przykłady różnych scenariuszy testów

## Bezpieczeństwo:

- Pliki konfiguracyjne są oddzielone od plików wykonywalnych
- Nie można przypadkowo usunąć konfiguracji podczas czyszczenia głównego katalogu
