<div align="center">

# 🏏 CrickIt

### The nostalgia of classic cricket games. Reimagined for modern Android.

**One pitch. One more ball. Endless cricket memories.**

![Godot](https://img.shields.io/badge/Godot-4.8-478CBF?logo=godot-engine&logoColor=white)
![Android](https://img.shields.io/badge/Platform-Android-3DDC84?logo=android&logoColor=white)
![Offline](https://img.shields.io/badge/Gameplay-Offline--First-202B40)
![Status](https://img.shields.io/badge/Status-Playtest%20Build-orange)

</div>

## ✨ Relive the cricket games you grew up with

Remember the simple, addictive cricket games that made every boundary feel special? **CrickIt** is an independent passion project inspired by that old-school experience, rebuilt in **Godot 4** for today's Android devices. Familiar side-view cricket meets smoother touch controls, animated deliveries, modern match presentation, and offline competition.

> **CrickIt is an original, unofficial cricket game.** It is not a port, remake, endorsement, or affiliated product of any existing game, cricket board, or tournament organizer.

## 🎮 What's inside?

- **⚡ Quick Match** — choose two teams, select your playing XI, win the toss, and play a complete limited-overs match.
- **🏆 Tournament Mode** — play custom offline competitions themed around International T20, IPL, BBL, and SA20, with standings, playoffs, fixture simulation, and batting/bowling leaderboards.
- **🎯 Practice Mode** — sharpen batting timing and bowling accuracy with configurable drills and saved personal bests.
- **🏏 Side-view gameplay** — time front-foot, good-length, or back-foot shots as the bowler delivers; track boundaries, wickets, extras, and scorecards.
- **👆 Tap to continue** — unobtrusive between-ball prompts keep the pitch clear.
- **🎬 Cricket-style intro** — opening animation, crowd ambience, bat impact, and match sounds.
- **📱 Offline-first** — local profiles, settings, and tournament progress without mandatory sign-in or network connection.

## 📱 Android build

The latest development version is **v0.12.2** (`com.crickit.game`), designed for landscape play at 1280 × 720. Source code and Android export settings are in this repository.

An Android **development APK** was prepared separately. It remains a **playtest build** until installation, performance, touchscreen behaviour, and audio are verified on a real device. When a public binary is available, it can be attached under GitHub **Releases**; please do not mistake a source ZIP for an APK.

## 🚀 Open the source project

1. Install [Godot 4.8](https://godotengine.org/download/).
2. Clone or download this repository.
3. Open `project.godot` in Godot.
4. Press **F5** to launch the game.
5. To export Android, install the matching Godot export templates and Android SDK, configure **Editor Settings → Export → Android**, then use **Project → Export**.

See [Android build notes](ANDROID_BUILD_NOTES.md) for development-build details.

## 🧪 Run automated checks

Import resources first:

```bash
godot --headless --path . --editor --import --quit
```

Example integration checks:

```bash
godot --headless --path . res://tests/intro_replacement.tscn
godot --headless --path . res://tests/phase10_tournament.tscn
godot --headless --path . res://tests/phase11_practice.tscn
godot --headless --path . res://tests/phase12_presentation.tscn
```

There are **14** Godot test scenes in `tests/`. Headless tests are not a substitute for visual or physical-device testing.

## 🛠️ Built with

**Godot 4.8** · **GDScript** · **2D side-view gameplay** · **Android** · **local offline saves**

## 📁 Repository layout

```text
assets/          Game artwork, menu emblems and audio
intro/           Opening cutscene
scenes/          Godot scenes and boot flow
scripts/         Gameplay, UI, scoring, AI, tournaments, practice
data/            Dated squad snapshots and player-role mapping
tests/           Automated Godot test scenes
licenses/        Engine third-party notices
project.godot    Godot project
export_presets.cfg  Android export settings
```

## ⚠️ Important notes

- Tournament **names** are for navigation; menu emblems are **original and unofficial**, not official league logos.
- Roster snapshots are dated reference data and do **not** guarantee current match-day availability or official player licensing.
- Competition formats and some cricket rules are simplified for gameplay.
- No open-source license is granted by this repository unless the owner adds a LICENSE file. Godot's own third-party notices are included separately.

---

<div align="center">

**Made for the fans who never forgot their first mobile cricket game. ❤️🏏**

*Relive the innings. Rewrite the result.*

</div>
