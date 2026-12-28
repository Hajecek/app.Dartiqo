# iPad rozhraní, část 4

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans. Rozložení vybral uživatel z nákresů, plán se provádí rovnou v této session.

**Goal:** Trénink, Ranked, Online, Profil, Nastavení a zbylé seznamy využijí velké okno iPadu podle vybraných nákresů.

**Architecture:** `MainAside` umí nově i sloupec vlevo. Trénink u terče používá velikosti zápasu (`MatchLayoutMetrics`). Karty profilu skládá mřížka se stejně vysokými řádky. Nastavení má jedny skupiny pro obě podoby, položka se v širokém okně otevře do pravé části.

**Tech Stack:** SwiftUI, iOS 27, XCTest.

**Spec:** docs/superpowers/specs/2026-12-26-ipad-interface-design.md

## Global Constraints
- O rozložení rozhoduje velikost okna: vedle sebe od 860 bodů šířky a 560 výšky, Profil a Nastavení od 700.
- iPhone beze změny, i na šířku. Na iPhonu se nesmí prohloubit strom pohledů (zásobník 1 MB).
- Bez nových závislostí. Komentáře a texty česky.

## Review Focus
1. Změna okna uprostřed kola tréninku nebo s běžící kamerou: hozené šipky i kamera zůstanou.
2. Cíl v tréninku s dlouhým textem (Bullseye, víc polí najednou): vejde se do karty.
3. Online s vlastním lobby: Vytvořit je vypnuté a je vidět proč.
4. Zúžení okna s otevřenou položkou Nastavení: zůstane otevřená, Zpět vede na seznam.
5. Profil hosta bez zápasů a bez kamarádů: karty v řadě začínají i končí stejně.

### Task 1: Trénink
**Files:** Modify `Dartiqo/Design/MainAside.swift`, `TrainingCenterView.swift`, `ClassicTrainingSetupView.swift`, Test `DartiqoTests/MainAsideTests.swift`

**Produces:** `MainAside(asideFirst: Bool)`
- [x] Test: s `asideFirst` stojí sloupec vlevo a velká část za ním, mimo `wide` se nic nemění.
- [x] Přehled vlevo, hry vpravo, tlačítko Hrát v šířce karet. Ověřit, commit.

### Task 2: Trénink u terče
**Files:** Modify `TrainingPlayView.swift`, `TargetSeriesViews.swift`
- [x] Rozvržení podle `MatchLayoutMetrics`, spodní lišta na šířku pod zápisem. Ověřit všechny způsoby zápisu, výsledek a změnu okna uprostřed kola, commit.

### Task 3: Ranked a Online
**Files:** Modify `RankedHomeView.swift`, `OnlineHomeView.swift`
- [x] Podle návrhu, tlačítka spodní lišty v kartách. Ověřit s místním zkušebním serverem, commit.

### Task 4: Profil a Nastavení
**Files:** Modify `ProfileView.swift`, `SettingsView.swift`, Create `SettingsColumns.swift`, Test `DartiqoTests/SettingsColumnsTests.swift`

**Produces:** `SettingsSection`, `SettingsPage`
- [x] Karty po dvou, skupiny vlevo a položka vpravo. Ověřit změnu okna s otevřenou položkou, commit.

### Task 5: Přihlášení a seznamy
**Files:** Modify `AuthenticationSheet.swift`, `FriendsView.swift`, `HeadToHeadView.swift` a další seznamy z profilu a nastavení
- [x] Celé přihlašovací okno na šířku, seznamy v čitelné šířce. Ověřit, commit.

### Task 6: Závěrečné ověření
- [x] iPad na šířku, na výšku, změna okna s otevřenými obrazovkami; iPhone beze změny; zásobník.
- [x] Celá sada testů, `graphify update .`, sloučení do `main`.
