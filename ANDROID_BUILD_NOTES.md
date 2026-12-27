# Android build notes — 27 December 2026

Source for CrickIt 0.12.2, package com.crickit.game, version code 14. This cumulative copy includes the settings screen identifier compatibility fix, updated tournament tile regression test, and the batting-practice Tap to continue behavior. It retains the existing game assets and match setup.

The delivered Android APK was packaged using the existing Godot 4.8 release runtime and newly exported CrickIt data because the local Android SDK was unavailable. The game resource archive and Android v2 signing block were validated. The packaged resources started under the desktop Godot 4.8 headless engine. Physical phone install and graphics acceptance are pending. APK SHA-256: d5656ea4b7a22a7c7a9c4b90c05cc6fa98192a08fa2691ae07c2216bec080a4e

To rebuild conventionally, use Godot 4.8 stable, matching export templates, Android SDK and Java SDK; export the Android preset. The delivered APK uses a private development signing key, not included here; a build signed with another key cannot update it in place. Uninstalling may delete saved game data.

Regression results (actual headless output):
- hotfix_play: HOTFIX: 85/85 PASS
- intro_replacement: INTRO REPLACEMENT: 17/17 PASS
- phase10_play: PHASE 10 PLAY: 20/20 PASS
- phase10_tournament: PHASE 10 TOURNAMENT: 63/63 PASS
- phase11_play: PHASE 11 PLAY: 20/20 PASS
- phase11_practice: PHASE 11 PRACTICE: 24/24 PASS
- phase12_presentation: PHASE 12 PRESENTATION: 32/32 PASS
- phase5_smoke: PHASE 5–8 INTEGRATION: PASS
- phase6_delivery: PHASE 6 DELIVERY: 75/75 PASS
- phase7_batting: PHASE 7 BATTING RULES: 96/96 PASS
- phase7_play: PHASE 7 PLAY: 18/18 PASS
- phase8_match: PHASE 8 MATCH: 15/15 PASS
- phase8_rules: PHASE 8 RULES: 32/32 PASS
- phase9_ai: PHASE 9 AI: 41/41 PASS
