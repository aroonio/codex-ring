# Codex Ring

**Ile zostało na ten tydzień?** Codex Ring pokazuje na biurku Maca pozostały procent tygodniowego limitu Codexa oraz datę i godzinę odnowienia. Zielony łuk skraca się w miarę pracy, tak jak wskaźnik naładowania w widżecie Baterie.

<p align="center">
  <img src="docs/preview.png" width="344" height="344" alt="Przykład widżetu Codex Ring. Pozostało 76 procent limitu, odnowienie 18 maja o 14.30.">
</p>

Wybierz jeden z dwóch sposobów wyświetlania na biurku.

| Wariant | Kiedy go wybrać | Kto steruje kolorami |
| --- | --- | --- |
| **Duży widżet WidgetKit** | Chcesz, żeby pierścień przygasał razem z systemowym widżetem Baterie | macOS |
| **Ruchomy panel** | Chcesz samodzielnie ustawić rozmiar i miejsce lub zachować kolor podczas pracy | Codex Ring |

## Pierwsze uruchomienie

Potrzebujesz macOS 14 lub nowszego, narzędzi wiersza poleceń Xcode oraz działającej aplikacji [Codex Usage Bar](https://github.com/CMMUU/codex-usage-bar) z wybraną subskrypcją Codex. Sprawdź najpierw, czy pokazuje Twój limit tygodniowy. Zgodność odczytu sprawdzono z wersją 0.4.8.

W katalogu projektu uruchom w Terminalu

```sh
make test
make run
```

Na końcu kompilacji Terminal podaje ścieżkę do aplikacji. Zwykle jest to `.build/Codex Ring.app`. W projektach z katalogu `Library/CloudStorage` kompilacja korzysta z lokalnego katalogu tymczasowego, bo usługi synchronizacji mogą dopisać metadane zakłócające weryfikację podpisu. Skopiuj aplikację do folderu Aplikacje i uruchom ją stamtąd. Aplikacja i jej rozszerzenie korzystają z lokalnego podpisu ad hoc.

## Duży widżet systemowy

1. Po uruchomieniu Codex Ring kliknij prawym przyciskiem tapetę i wybierz **Edycja widżetów**.
2. Wyszukaj **Codex Ring** i przeciągnij duży kwadrat na biurko. Kliknij **Gotowe**.
3. Gdy widżet pokaże dane, zamknij dodatkowy ruchomy panel przez **Zakończ Codex Ring**. Pozostaw włączoną aplikację **Codex Usage Bar**.

Systemowy widżet korzysta z [trybu wyświetlania WidgetKit](https://developer.apple.com/documentation/widgetkit/widgetrenderingmode). Prosi o nowy pomiar po pięciu minutach lub przy wcześniejszym odnowieniu limitu. [macOS ustala faktyczny czas odświeżenia](https://developer.apple.com/documentation/widgetkit/keeping-a-widget-up-to-date). Jeśli odświeżenie się opóźnia, po 20 minutach widżet oznacza wynik jako nieaktualny. Po terminie odnowienia ukrywa poprzedni procent.

## Obsługa ruchomego panelu

- **Odsłoń biurko** kliknięciem w tapetę lub poleceniem „Pokaż biurko”, aby zobaczyć pełny kolor pierścienia. Gdy wrócisz do pracy w oknie, panel przygaśnie. Procent i termin odnowienia pozostaną widoczne.
- Wyłącz **Automatyczne przygaszanie** w menu pod prawym przyciskiem, jeśli wolisz stale widzieć kolor pozostałego limitu.
- **Przesuń panel** w wybrane miejsce, przeciągając go myszą. Aplikacja zapamiętuje położenie.
- **Kliknij prawym przyciskiem** lub z wciśniętym Control, aby wybrać bok kwadratu o długości 280, 344 albo 440 punktów. Domyślnie panel ma 344 punkty.
- **Odczytaj ponownie** wczytuje ostatni pomiar z Codex Usage Bar. Aby pobrać nowy pomiar, odśwież dane w samej aplikacji źródłowej.
- **Zakończ Codex Ring** zamyka panel. Codex Usage Bar może nadal działać.

| Kolor | Pozostały limit |
| --- | --- |
| Zielony | Co najmniej 30% |
| Pomarańczowy | Od 15% do mniej niż 30% |
| Czerwony | Poniżej 15% |
| Szary | Praca w aplikacji. Jeśli dane są nieaktualne lub niedostępne, pojawi się też komunikat. |

### Jak działa przygaszanie

Panel przygasa, kiedy główna część aktywnego okna jest na ekranie panelu. Okno na sąsiednim monitorze nie powinno go przygaszać. Gdy odsłaniasz biurko, rozpoznaje pełnoekranową warstwę systemową, którą wyświetla [Dock](https://github.com/AlexToumayan/quietdesk/blob/main/experiments/README.md#reveal-triggerswift-reveal-probeswift-reveal-events-probeswift) lub [WindowManager](https://github.com/nikitabobko/AeroSpace/discussions/2223). Gdy ta warstwa po chwili znika, panel zachowuje kolor. Zmiany aktywnego okna krótsze niż pół sekundy nie przełączają kolorów. Jest to przybliżenie działania systemowych widżetów. W kolejnych wersjach macOS sygnał może się zmienić.

Aplikacja nie wykonuje zrzutów ekranu, nie odczytuje tytułów okien i nie zapisuje ich układu. Nie zmienia ustawień pozostałych widżetów.

## Skąd pochodzą dane

Co 30 sekund ruchomy panel pobiera ostatni pomiar przez [lokalny interfejs widżetów Codex Usage Bar](https://github.com/CMMUU/codex-usage-bar/blob/main/Sources/CodexUsageShared/LocalUsageSnapshotBridge.swift). Sama aplikacja źródłowa [odświeża dane zwykle co 5 minut](https://github.com/CMMUU/codex-usage-bar#install). Zmianę limitu na ruchomym panelu zobaczysz zazwyczaj w ciągu około 5 minut i 30 sekund.

Panel wyświetla wyłącznie limit Codexa o długości 10 080 minut. Pozostałą wartość oblicza jako 100% minus zużycie. Termin odnowienia podaje w lokalnej strefie czasowej Maca.

Codex Ring łączy się wyłącznie z usługą na tym samym Macu (`127.0.0.1`, porty 51872–51874). Odbiera dane bez wysyłania treści zapytania. Nie czyta plików logowania ani nie przechowuje historii limitów. Lokalnie zapisuje rozmiar, położenie panelu i wybrany sposób przygaszania. Obraz w tym opisie powstał z danych przykładowych.

### Gdy brakuje odczytu

| Komunikat | Co zrobić |
| --- | --- |
| Wybierz Codex | W menu Codex Usage Bar wybierz subskrypcję Codex. |
| Brak danych | Sprawdź, czy aplikacja źródłowa udostępnia limit tygodniowy i datę odnowienia. |
| Otwórz Usage Bar | Uruchom Codex Usage Bar i pozostaw ją włączoną w pasku menu. |
| Dane nieaktualne | Minęło ponad 15 minut od pomiaru lub źródło zgłosiło niedostępność. Odśwież Codex Usage Bar. |
| Czekam na dane | Minął termin odnowienia. Poprzedni procent pozostanie ukryty do nowego pomiaru. |

Format danych może zmienić się po aktualizacji Codex Usage Bar. W razie problemów `make check` wyświetla lokalny odczyt w Terminalu. Przed publicznym udostępnieniem wyniku usuń swoje wartości i daty.

## Dla programistów

- `make build` buduje aplikację dla architektury bieżącego Maca i weryfikuje jej lokalny podpis.
- `make test` sprawdza odczyt, rozpoznawanie odsłoniętego biurka, kolory oraz harmonogram widżetu na przykładowych danych, bez uruchamiania Codexa.
- `make artwork` generuje ikonę i podgląd z przykładowym odczytem.

Projekt jest niezależny od OpenAI, Apple i twórców Codex Usage Bar.
