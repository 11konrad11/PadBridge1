# PadBridge — iPhone iOS 26 → Windows 11 (prototyp)

Projekt jest źródłowym prototypem, nie gotową aplikacją. iPhone używa frameworka Apple GameController do odczytu pada, a następnie wysyła stan przycisków/analogów przez UDP w LAN do Windowsa. Windows emuluje kontroler Xbox 360.

## Ważne ograniczenia
- iOS musi rozpoznawać DualShock 4 jako kontroler. Apple dokumentuje profil DualShock 4 w GameController.
- Aplikacja musi pozostać na pierwszym planie; iOS może ograniczać działanie w tle.
- Ten prototyp nie został jeszcze zbudowany ani przetestowany na konkretnym iPhonie.
- Do zbudowania IPA bez Maca używamy GitHub Actions (macOS runner w chmurze). Potrzebne jest konto GitHub.
- IPA z Actions jest niepodpisane. AltStore/AltServer na Windowsie służy do podpisania i instalacji na własnym iPhonie. Darmowy podpis zwykle trzeba odświeżać co 7 dni.
- ViGEmBus/vgamepad to starszy stos wirtualnego pada. Instaluj sterownik wyłącznie ze źródeł projektu i tylko jeśli akceptujesz ten warunek.

## 1. Zbuduj IPA w chmurze — bez Maca
1. Zaloguj się do GitHuba i utwórz prywatne repozytorium, np. `PadBridge`.
2. Wgraj całą zawartość tego folderu do repozytorium (zachowaj `.github/workflows/build-ipa.yml`).
3. Wejdź w zakładkę **Actions**, wybierz **Build unsigned iOS IPA**, kliknij **Run workflow**.
4. Po zakończeniu pobierz artefakt `PadBridge-unsigned-IPA` i rozpakuj ZIP — w środku będzie `PadBridge-unsigned.ipa`.

## 2. Zainstaluj AltStore na iPhonie
Postępuj według oficjalnej instrukcji AltStore dla Windows: https://faq.altstore.io/altstore-classic/how-to-install-altstore-windows
Wymaga ona iTunes i iCloud dla Windows zainstalowanych bezpośrednio od Apple, AltServer, podłączenia iPhone'a kablem do pierwszej instalacji i włączenia Developer Mode w iOS 16+.

Następnie w AltStore użyj `+` / My Apps, wybierz plik IPA i zainstaluj. AltServer musi działać na PC do odświeżania podpisu.

## 3. Uruchom odbiornik na Windowsie
1. Zainstaluj Python 3 z https://www.python.org/downloads/windows/ (zaznacz Add Python to PATH).
2. W PowerShell w folderze `WindowsReceiver` uruchom: `py -m pip install vgamepad`
3. Instalator może zaproponować sterownik ViGEmBus. Przeczytaj i zaakceptuj tylko jeśli ufasz źródłu.
4. Uruchom: `py receiver.py`
5. Przy zaporze Windows zezwól Pythonowi tylko na sieci prywatne. Nie przekierowuj portu 26760 na internet.

## 4. Połącz
1. Na Windowsie uruchom `ipconfig` i znajdź adres IPv4 aktywnego adaptera Ethernet (np. 192.168.1.25).
2. Upewnij się, że iPhone jest w tej samej sieci Wi-Fi/routerze.
3. Sparuj DualShock 4 z iPhonem w Ustawienia → Bluetooth.
4. Otwórz PadBridge, wpisz IP komputera i kliknij Połącz.
5. W Windows uruchom `joy.cpl`, aby sprawdzić, czy pojawił się kontroler Xbox 360.

## Diagnostyka
- Jeśli iPhone nie widzi pada: sprawdź Ustawienia → Bluetooth i czy pad jest połączony.
- Jeśli brak połączenia: sprawdź IP, tę samą sieć LAN i regułę zapory dla UDP 26760.
- Jeśli gra nie widzi kontrolera: najpierw sprawdź `joy.cpl`.
- Jeśli analogi działają odwrotnie w konkretnej grze, trzeba skorygować mapowanie osi.
