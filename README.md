# Rezonans

[![Play on itch.io](https://img.shields.io/badge/itch.io-Play%20Now-orange?style=flat-square&logo=itch.io)](https://ketraxpl.itch.io/rezonans)

[English](#english) | [Polski](#polski)

---

## English

**Rezonans** is a fast-paced parkour racing platformer built in Godot 4.7 around echolocation and bouncing sound waves. Race through dark, procedurally generated caves solo, locally in split-screen, or online, using sound to light the path ahead, break shortcuts, and gain speed.

### Game Modes

* **Singleplayer** - Full-screen time trial on a seeded course with support for both control schemes at once (WASD and Arrow keys) and global leaderboard submission.
* **Local Two-Player** - Horizontal split-screen race on one keyboard. Both players run the exact same generated course side by side.
* **Online Multiplayer** - Two-player split-screen races powered by GD-Sync:
  * **Quick Match** - Automatically joins an open public room or creates one if none is available.
  * **With Friend** - Private two-player races via a shareable room code, with mutual rematch support.
* **Global Leaderboard** - Submit your finish time with a nickname after any singleplayer, local, or online race and view the top 15 fastest runs.

### Controls

| Action | Player 1 (top) | Player 2 (bottom) |
| :--- | :--- | :--- |
| **Move (Left / Right)** | `A` / `D` | `←` / `→` |
| **Jump** | `W` or `Space` | `↑` |
| **Acoustic Trampoline (Mid-air Boost)** | `Q` | `/` |
| **Slide** | `S` | `↓` |
| **Scream (Echo Pulse)** | `E` | Right `Shift` / Right `Ctrl` |

#### General Keys

* `Esc` - Pause during a race / go back in menus
* `R` - Restart / rematch on the same course (or request rematch online)
* `N` - Generate a new random course (singleplayer & local)
* `M` - Return to main menu (from pause)
* Arrow keys or `W` / `S` - Menu navigation
* `Enter` or `Space` - Confirm

> **Note:** In online matches, you use Player 1 controls. In singleplayer, both control layouts (WASD and Arrow keys) work simultaneously.

### Gameplay Mechanics

* **Echolocation & Sound Waves:** Cave obstacles start hidden in darkness and slow you down if you run into them unlit. Running, jumping, and landing emit short-range pulses, while **Scream** (`E` / Right `Shift` / Right `Ctrl`) sends out a strong, multi-bounce wave that lights up the cave ahead and grants a speed and jump boost (on a short cooldown).
* **Parkour Movement:** Chain slides (`S` / `↓`), wall slides, and wall jumps to climb vertical shafts and keep momentum through tight passages.
* **Acoustic Trampoline (`Q` / `/`):** Fires a downward sonic pulse in mid-air, launching you upward with a flip.
* **Breakable Walls:** Cracked stone barriers hiding shortcuts. Normal sound pulses only highlight them; only a **Scream** shatters them.
* **Noise Foam:** Dark, porous terrain that absorbs sound waves instead of reflecting them.
* **Yellow Obstacle Blocks:** Indestructible semi-transparent yellow blocks placed along traversal routes. Hidden until revealed by a flash on contact or immediately by a **Scream**.

### Settings & Visuals

* In-game **Settings** menu (available from both the main menu and pause menu) with automatic saving:
  * **Language:** English (default) / Polish (`Polski`)
  * **Master Volume**
  * **CRT Filter** toggle
  * **Fullscreen** toggle

### Play & Run Locally

* **Play in browser or download for Windows:** [Rezonans on itch.io](https://ketraxpl.itch.io/rezonans) (Web & Windows builds are also published via GitHub Releases).

#### Running from Source

1. Clone the repository.
2. *(Optional, for online play & global leaderboard)* Place your GD-Sync config file at `addons/GD-Sync/keys.cfg`.
3. Open the project in **Godot 4.7** (GL Compatibility renderer) and run `scenes/game/race.tscn`.

#### Build & Test Scripts

```bash
# Run headless Godot test suite
./scripts/run_tests.sh

# Export Windows Desktop build (build/windows/Rezonans.exe)
./scripts/build_windows.sh

# Export Web build (build/web/index.html)
./scripts/build_web.sh
```

### Credits & Licenses

Original source code and custom assets in this repository are licensed under the BSD 3-Clause License ([LICENSE](LICENSE)). Third-party assets and libraries remain under their respective licenses and terms:

* **Sound Effects:** Additional sound effects obtained from [freesfx.co.uk](https://www.freesfx.co.uk)
* **Fonts:**
  * *RuneScape UF* by nayfan ([FontStruct](https://fontstruct.com/fontstructions/show/292878)) - [CC BY-ND 3.0](https://creativecommons.org/licenses/by-nd/3.0/)
  * *KiwiSoda* by jeti ([Font End Dev](https://fontenddev.com/fonts/kiwi-soda/)) - [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)
  * *Outfit* by The Outfit Project Authors (bundled with GD-Sync) - [SIL OFL 1.1](https://scripts.sil.org/OFL)
* **Tileset:** *Cavernas / Caves of Gallet* by Adam Saltsman ([itch.io](https://adamatomic.itch.io/cavernas)) - Public Domain (CC0)
* **Multiplayer:** [GD-Sync](https://www.gd-sync.com/) (`addons/GD-Sync/LICENSE`, Copyright © 2023-present GD-Sync)
* **Engine & Default Icon:** Built with [Godot Engine](https://godotengine.org/license/) (MIT License); default Godot icon (`icon.svg`) by Andrea Calabró ([CC BY 4.0](https://creativecommons.org/licenses/by/4.0/))

---

## Polski

**Rezonans** to dynamiczna gra platformowo-wyścigowa stworzona w Godot 4.7, oparta na echolokacji i odbijających się falach dźwiękowych. Ścigaj się przez ciemne, proceduralnie generowane jaskinie solo, lokalnie na podzielonym ekranie albo online, używając dźwięku do oświetlania przeszkód, przebijania skrótów i nabierania prędkości.

### Tryby gry

* **Jeden gracz** - Próba czasowa na pełnym ekranie na losowanej trasie, ze wsparciem obu układów sterowania naraz (WASD i strzałek) oraz zapisem wyniku w globalnym rankingu.
* **Dwóch graczy (lokalnie)** - Wyścig na podzielonym w poziomie ekranie na jednej klawiaturze. Obaj gracze biegną po identycznej wygenerowanej trasie.
* **Gra online** - Wyścigi dla dwóch osób na podzielonym ekranie oparte na GD-Sync:
  * **Szybki mecz** - Automatycznie dołącza do otwartego pokoju publicznego albo tworzy nowy.
  * **Ze znajomym** - Prywatny wyścig dla dwóch graczy z kodem pokoju i możliwością rewanżu.
* **Globalny ranking** - Po ukończeniu wyścigu w dowolnym trybie możesz wpisać swój nick, zapisać czas przejścia i zobaczyć listę 15 najszybszych wyników.

### Sterowanie

| Akcja | Gracz 1 (góra) | Gracz 2 (dół) |
| :--- | :--- | :--- |
| **Ruch (lewo / prawo)** | `A` / `D` | `←` / `→` |
| **Skok** | `W` lub `Spacja` | `↑` |
| **Akustyczna trampolina (skok w powietrzu)** | `Q` | `/` |
| **Wślizg** | `S` | `↓` |
| **Krzyk (impuls echa)** | `E` | prawy `Shift` / prawy `Ctrl` |

#### Pozostałe klawisze

* `Esc` - Pauza podczas wyścigu / cofnięcie w menu
* `R` - Powtórzenie tej samej trasy / rewanż (w grze online: prośba o rewanż)
* `N` - Wygenerowanie nowej trasy (tryb jednoosobowy i lokalny)
* `M` - Powrót do menu głównego (z ekranu pauzy)
* Strzałki lub `W` / `S` - Nawigacja po menu
* `Enter` lub `Spacja` - Zatwierdzenie

> **Uwaga:** W grze online sterujesz jak Gracz 1. W trybie jednoosobowym działają jednocześnie oba układy sterowania (WASD oraz strzałki).

### Mechaniki rozgrywki

* **Echolokacja i fale dźwiękowe:** Przeszkody w powietrzu zaczynają ukryte w ciemności, a zderzenie z nieoświetlonym blokiem wyraźnie spowalnia postać. Bieg, skoki i lądowania wysyłają krótkie fale, natomiast **Krzyk** (`E` / prawy `Shift` / prawy `Ctrl`) uwalnia silną, wielokrotnie odbijającą się falę, która oświetla dalszą część jaskini oraz daje chwilowe przyspieszenie i wyższy skok (z czasem odnowienia).
* **Parkour:** Łącz wślizgi (`S` / `↓`), zsuwanie się po ścianach i odbicia od ścian, aby pokonywać pionowe szyby i utrzymywać tempo.
* **Akustyczna trampolina (`Q` / `/`):** Wysłanie impulsu dźwiękowego w dół w trakcie lotu wyrzuca postać wysoko w górę z obrotem.
* **Kruche ściany:** Pęknięte kamienne bariery skrywające skróty. Zwykłe fale tylko je podświetlają, a rozbić je można wyłącznie **Krzykiem**.
* **Pianka wygłuszająca:** Ciemna, porowata powierzchnia pochłaniająca fale dźwiękowe zamiast je odbijać.
* **Żółte bloki przeszkód:** Niezniszczalne, półprzezroczyste żółte bloki na trasie. Pozostają ukryte do momentu zderzenia (odsłaniają się wtedy rozbłyskiem) albo użycia **Krzyku**.

### Ustawienia i oprawa

* Wbudowane menu **Ustawień** (dostępne z menu głównego oraz z pauzy) z automatycznym zapisem:
  * **Język:** Angielski (domyślny) / Polski
  * **Głośność**
  * **Filtr CRT** (wł./wył.)
  * **Pełny ekran** (wł./wył.)

### Zagraj i uruchom lokalnie

* **Zagraj w przeglądarce lub pobierz na Windows:** [Rezonans na itch.io](https://ketraxpl.itch.io/rezonans) (wersje Web i Windows są też publikowane w GitHub Releases).

#### Uruchomienie ze źródeł

1. Sklonuj repozytorium.
2. *(Opcjonalnie, dla trybu online i globalnego rankingu)* Umieść swój plik konfiguracyjny GD-Sync w `addons/GD-Sync/keys.cfg`.
3. Otwórz projekt w **Godot 4.7** (renderer GL Compatibility) i uruchom `scenes/game/race.tscn`.

#### Skrypty budowania i testów

```bash
# Uruchomienie testów Godot (headless)
./scripts/run_tests.sh

# Eksport wersji Windows (build/windows/Rezonans.exe)
./scripts/build_windows.sh

# Eksport wersji Web (build/web/index.html)
./scripts/build_web.sh
```

### Autorzy i licencje

Oryginalny kod źródłowy oraz autorskie zasoby projektu są udostępniane na licencji BSD 3-Clause ([LICENSE](LICENSE)). Zasoby i biblioteki zewnętrzne podlegają własnym licencjom i warunkom użycia:

* **Efekty dźwiękowe:** Dodatkowe efekty dźwiękowe pochodzą z [freesfx.co.uk](https://www.freesfx.co.uk)
* **Czcionki:**
  * *RuneScape UF* - autor: nayfan ([FontStruct](https://fontstruct.com/fontstructions/show/292878)), licencja [CC BY-ND 3.0](https://creativecommons.org/licenses/by-nd/3.0/)
  * *KiwiSoda* - autor: jeti ([Font End Dev](https://fontenddev.com/fonts/kiwi-soda/)), licencja [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)
  * *Outfit* - The Outfit Project Authors (dołączona do GD-Sync), licencja [SIL OFL 1.1](https://scripts.sil.org/OFL)
* **Tileset:** *Cavernas / Caves of Gallet* - autor: Adam Saltsman ([itch.io](https://adamatomic.itch.io/cavernas)), domena publiczna (CC0)
* **Tryb sieciowy:** [GD-Sync](https://www.gd-sync.com/) (`addons/GD-Sync/LICENSE`, Copyright © 2023-present GD-Sync)
* **Silnik i domyślna ikona:** Gra stworzona w [Godot Engine](https://godotengine.org/license/) (licencja MIT); domyślna ikona Godot (`icon.svg`) - autor: Andrea Calabró, licencja [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)
