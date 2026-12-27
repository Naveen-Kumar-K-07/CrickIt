# CrickIt 0.13.2 – Practice mode fix
Batting and bowling training use one fixed training participant, with no player selection, wickets, dismissal statistics, broken-stump celebrations or wicket labels in the timing meter. Misses are dot balls and retain coaching feedback. The configured drill length, run totals, accuracy, saved records and normal match/tournament rules are retained.
Also guards the squad scroll restoration callback when the squad screen has already closed.

Godot 4.8 headless validation: 45 practice checks, 291 match/scoring/tournament checks passed. Physical Android installation and touch testing are pending. Development-signed Android package reuses the previous CrickIt Android runtime and signing certificate because the full Android SDK is unavailable.
