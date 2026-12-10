# Ronin against Gladiator

## Ronin: the move file (content/moves/katana.json)

All 16 moves load, agree with timings.json and sit inside the sword bands.

## Ronin: reach on a standing Gladiator

Distance between the two fighters' centres at the start of the move, in game px (1 px = 2 art px). An aerial is started 30 px above the ground (dair 70).

| Move | Hitbox | First frame | Hits first from | to | Note |
|---|---|---|---|---|---|
| jab1 | 0 | 5 | 0 | 28 |  |
| jab1 | 1 | 5 | 29 | 43 |  |
| jab2 | 0 | 5 | 2 | 33 |  |
| jab2 | 1 | 5 | 34 | 48 |  |
| jab3 | 0 | 6 | 5 | 47 |  |
| jab3 | 1 | 6 | 48 | 58 | sweetspot |
| ftilt | 0 | 8 | 1 | 43 |  |
| ftilt | 1 | 8 | 44 | 58 | sweetspot |
| utilt | 0 | 6 | 2 | 30 |  |
| utilt | 1 | 8 | -19 | 1 | late |
| utilt | 2 | 6 | | | sweetspot (never the first hit on a standing fighter) |
| dtilt | 0 | 6 | -1 | 36 |  |
| dtilt | 1 | 6 | 37 | 48 | sweetspot |
| dash_attack | 0 | 9 | 38 | 68 |  |
| dash_attack | 1 | 9 | 69 | 88 | sweetspot |
| fsmash | 0 | 13 | -1 | 50 | sourspot |
| fsmash | 1 | 13 | 51 | 61 | sweetspot |
| usmash | 0 | 11 | -1 | 29 | sourspot |
| usmash | 1 | 12 | -9 | -2 | sourspot |
| usmash | 2 | 11 | 30 | 34 | sweetspot |
| usmash | 3 | 12 | 35 | 37 | sweetspot |
| dsmash | 0 | 7 | -2 | 35 | sourspot |
| dsmash | 1 | 7 | 36 | 48 | sweetspot |
| dsmash | 2 | 14 | -35 | -3 | back, sourspot |
| dsmash | 3 | 14 | -48 | -36 | back, sweetspot |
| nair | 0 | 5 | -6 | 32 |  |
| nair | 1 | 9 | -34 | -7 | late |
| nair | 2 | 5 | 33 | 44 | sweetspot |
| nair | 3 | 9 | -45 | -35 | late, sweetspot |
| fair | 0 | 6 | -7 | 36 |  |
| fair | 1 | 6 | 37 | 47 | sweetspot |
| bair | 0 | 7 | -35 | 4 |  |
| bair | 1 | 7 | -47 | -36 | sweetspot |
| uair | 0 | 5 | | |  (never the first hit on a standing fighter) |
| uair | 1 | 5 | | | sweetspot (never the first hit on a standing fighter) |
| dair | 0 | 11 | | |  (never the first hit on a standing fighter) |
| dair | 1 | 11 | -8 | 16 | meteor, sweetspot |
| getup_attack | 0 | 18 | -41 | 8 | back |
| getup_attack | 1 | 23 | 9 | 41 |  |

## Ronin: lowest KO % on a Gladiator at centre stage

The opponent stands at the stage's centre with no stick input; the hitbox lands from the middle of its reach. "none" = no KO up to 300 %. A KO off the bottom does not count.

| Move | Hitbox | From (px) | Damage | KO % | Note |
|---|---|---|---|---|---|
| jab1 | 0 | 14 | 2.0 | none |  |
| jab1 | 1 | 36 | 2.0 | none |  |
| jab2 | 0 | 17 | 2.0 | none |  |
| jab2 | 1 | 41 | 2.0 | none |  |
| jab3 | 0 | 26 | 4.5 | none |  |
| jab3 | 1 | 53 | 6.0 | 163 | sweetspot |
| ftilt | 0 | 22 | 8.0 | none |  |
| ftilt | 1 | 51 | 11.5 | 150 | sweetspot |
| utilt | 1 | -9 | 5.0 | none | late |
| utilt | 0 | 16 | 6.0 | none |  |
| dtilt | 0 | 17 | 5.5 | none |  |
| dtilt | 1 | 42 | 8.5 | 189 | sweetspot |
| dash_attack | 0 | 53 | 8.0 | 236 |  |
| dash_attack | 1 | 78 | 11.0 | 150 | sweetspot |
| fsmash | 0 | 24 | 12.0 | 138 | sourspot |
| fsmash | 1 | 56 | 16.0 | 105 | sweetspot |
| usmash | 1 | -5 | 10.0 | 152 | sourspot |
| usmash | 0 | 14 | 10.0 | 152 | sourspot |
| usmash | 2 | 32 | 14.5 | 102 | sweetspot |
| usmash | 3 | 36 | 14.5 | 102 | sweetspot |
| dsmash | 3 | -42 | 13.5 | 115 | back, sweetspot |
| dsmash | 2 | -19 | 9.5 | 133 | back, sourspot |
| dsmash | 0 | 16 | 8.5 | 148 | sourspot |
| dsmash | 1 | 42 | 12.5 | 125 | sweetspot |
| nair | 3 | -40 | 7.5 | 193 | late, sweetspot |
| nair | 1 | -20 | 5.0 | none | late |
| nair | 0 | 13 | 6.0 | none |  |
| nair | 2 | 38 | 8.5 | 173 | sweetspot |
| fair | 0 | 14 | 7.5 | 250 |  |
| fair | 1 | 42 | 11.0 | 140 | sweetspot |
| bair | 1 | -41 | 12.5 | 117 | sweetspot |
| bair | 0 | -15 | 8.5 | 203 |  |
| dair | 1 | 4 | 13.0 | 185 | meteor, sweetspot |
| getup_attack | 0 | -16 | 7.0 | 201 | back |
| getup_attack | 1 | 25 | 7.0 | 201 |  |

## Ronin: on hit, frames the attacker is free before the Gladiator can attack

Ground moves, each hitbox from the nearest distance at which it lands. KO = the hit KO'd. A minus is fine as long as the opponent was sent too far to reach him (that is the test; a real problem is marked PUNISHED). The forward smash's first column is at 10 %: 0 and 5 % wait for the owner's decision (MVP §14 target 4).

| Move | Hitbox | 0 % | 30 % | 60 % | 100 % | 150 % |
|---|---|---|---|---|---|---|
| jab1 | 0 | -3 | -3 | -2 | -2 | -1 |
| jab1 | 1 | -3 | -3 | -2 | -2 | -1 |
| jab2 | 0 | -3 | -3 | -2 | -2 | -1 |
| jab2 | 1 | -3 | -3 | -2 | -2 | -1 |
| jab3 | 0 | -4 | -2 | +1 | +3 | +6 |
| jab3 | 1 | +0 | +3 | +7 | +10 | +12 |
| ftilt | 0 | -1 | +3 | +6 | +9 | +13 |
| ftilt | 1 | +0 | +7 | +11 | +16 | +19 |
| utilt | 1 | +0 | +3 | +7 | +11 | +14 |
| utilt | 0 | +0 | +4 | +8 | +12 | +14 |
| dtilt | 0 | +3 | +5 | +8 | +11 | +16 |
| dtilt | 1 | +5 | +11 | +16 | +19 | +23 |
| dash_attack | 0 | +0 | +5 | +7 | +9 | +11 |
| dash_attack | 1 | +0 | +5 | +8 | +11 | +15 |
| fsmash | 0 | -3 | -1 | +2 | +5 | +8 |
| fsmash | 1 | -6 | -3 | +3 | +7 | KO |
| usmash | 1 | -3 | +2 | +5 | +8 | +11 |
| usmash | 0 | -4 | +1 | +4 | +7 | +10 |
| usmash | 2 | -5 | +2 | +6 | +10 | KO |
| usmash | 3 | -4 | +3 | +7 | +11 | KO |
| dsmash | 3 | -4 | +4 | +8 | +12 | KO |
| dsmash | 2 | +2 | +5 | +9 | +11 | KO |
| dsmash | 0 | -5 | -3 | -1 | +2 | +6 |
| dsmash | 1 | -11 | -4 | -1 | +6 | +9 |
| getup_attack | 0 | +7 | +9 | +10 | +12 | +14 |
| getup_attack | 1 | +12 | +14 | +15 | +17 | +19 |

## Ronin: on shield

Frames a defender who drops his shield is free before the attacker (5 or more: a jab punishes).

| Move | Hitbox | Frames |
|---|---|---|
| jab1 | 0 | -1 |
| jab1 | 1 | -1 |
| jab2 | 0 | -1 |
| jab2 | 1 | -1 |
| jab3 | 0 | 11 |
| jab3 | 1 | 9 |
| ftilt | 0 | 2 |
| ftilt | 1 | -1 |
| utilt | 0 | 3 |
| utilt | 1 | 2 |
| utilt | 2 | 1 |
| dtilt | 0 | -4 |
| dtilt | 1 | -7 |
| dash_attack | 0 | 8 |
| dash_attack | 1 | 5 |
| fsmash | 0 | 13 |
| fsmash | 1 | 11 |
| usmash | 0 | 14 |
| usmash | 1 | 13 |
| usmash | 2 | 12 |
| usmash | 3 | 11 |
| dsmash | 0 | 15 |
| dsmash | 1 | 13 |
| dsmash | 2 | 8 |
| dsmash | 3 | 5 |

## Ronin: jab chain and short-hop aerials on a Gladiator

Held Attack lands jab1, jab2, jab3 from 0 to 40 px at 0, 60, 120 and 180 % (44 cases). A rising short-hop nair, fair and bair each touch a standing fighter on 2 frames or more.

## Gladiator: the move file (content/moves/short_sword.json)

All 16 moves load, agree with timings.json and sit inside the sword bands.

## Gladiator: reach on a standing Ronin

Distance between the two fighters' centres at the start of the move, in game px (1 px = 2 art px). An aerial is started 30 px above the ground (dair 70).

| Move | Hitbox | First frame | Hits first from | to | Note |
|---|---|---|---|---|---|
| jab1 | 0 | 4 | -2 | 26 |  |
| jab1 | 1 | 4 | 27 | 37 |  |
| jab2 | 0 | 4 | -2 | 29 |  |
| jab2 | 1 | 4 | 30 | 39 |  |
| jab3 | 0 | 5 | -1 | 32 |  |
| jab3 | 1 | 5 | 33 | 47 |  |
| ftilt | 0 | 8 | 15 | 43 |  |
| ftilt | 1 | 8 | -1 | 14 |  |
| utilt | 0 | 6 | -3 | 11 |  |
| utilt | 1 | 6 | 12 | 28 |  |
| dtilt | 0 | 6 | 0 | 26 |  |
| dtilt | 1 | 6 | 27 | 41 |  |
| dash_attack | 0 | 8 | 33 | 69 |  |
| dash_attack | 1 | 10 | 70 | 75 | late |
| fsmash | 0 | 14 | 17 | 47 | sweetspot |
| fsmash | 1 | 14 | 0 | 16 | sourspot |
| usmash | 0 | 11 | -7 | 17 | sweetspot |
| usmash | 1 | 11 | 18 | 31 | sourspot |
| dsmash | 0 | 8 | 9 | 39 |  |
| dsmash | 1 | 16 | -39 | -9 | back |
| nair | 0 | 5 | -23 | 23 |  |
| nair | 1 | 9 | | | late (never the first hit on a standing fighter) |
| fair | 0 | 7 | 8 | 44 |  |
| fair | 1 | 7 | -4 | 7 |  |
| bair | 0 | 8 | -44 | -8 |  |
| bair | 1 | 8 | -7 | 4 |  |
| uair | 0 | 6 | | |  (never the first hit on a standing fighter) |
| dair | 0 | 12 | -11 | 19 | meteor |
| dair | 1 | 12 | | |  (never the first hit on a standing fighter) |
| getup_attack | 0 | 18 | -41 | 8 | back |
| getup_attack | 1 | 23 | 9 | 41 |  |

## Gladiator: lowest KO % on a Ronin at centre stage

The opponent stands at the stage's centre with no stick input; the hitbox lands from the middle of its reach. "none" = no KO up to 300 %. A KO off the bottom does not count.

| Move | Hitbox | From (px) | Damage | KO % | Note |
|---|---|---|---|---|---|
| jab1 | 0 | 12 | 2.5 | none |  |
| jab1 | 1 | 32 | 2.5 | none |  |
| jab2 | 0 | 13 | 2.5 | none |  |
| jab2 | 1 | 34 | 2.5 | none |  |
| jab3 | 0 | 15 | 5.0 | 275 |  |
| jab3 | 1 | 40 | 5.0 | 275 |  |
| ftilt | 1 | 6 | 9.0 | 191 |  |
| ftilt | 0 | 29 | 9.0 | 191 |  |
| utilt | 0 | 4 | 6.5 | 242 |  |
| utilt | 1 | 20 | 6.5 | 242 |  |
| dtilt | 0 | 13 | 6.0 | none |  |
| dtilt | 1 | 34 | 6.0 | none |  |
| dash_attack | 0 | 51 | 9.0 | 223 |  |
| dash_attack | 1 | 72 | 6.0 | none | late |
| fsmash | 1 | 8 | 12.0 | 178 | sourspot |
| fsmash | 0 | 32 | 15.0 | 120 | sweetspot |
| usmash | 0 | 5 | 13.0 | 117 | sweetspot |
| usmash | 1 | 24 | 11.0 | 146 | sourspot |
| dsmash | 1 | -24 | 12.0 | 131 | back |
| dsmash | 0 | 24 | 11.0 | 137 |  |
| nair | 0 | 0 | 8.0 | 214 |  |
| fair | 1 | 1 | 9.5 | 167 |  |
| fair | 0 | 26 | 9.5 | 167 |  |
| bair | 0 | -26 | 11.0 | 128 |  |
| bair | 1 | -1 | 11.0 | 128 |  |
| dair | 0 | 4 | 12.0 | 202 | meteor |
| getup_attack | 0 | -16 | 7.0 | 190 | back |
| getup_attack | 1 | 25 | 7.0 | 190 |  |

## Gladiator: on hit, frames the attacker is free before the Ronin can attack

Ground moves, each hitbox from the nearest distance at which it lands. KO = the hit KO'd. A minus is fine as long as the opponent was sent too far to reach him (that is the test; a real problem is marked PUNISHED). The forward smash's first column is at 10 %: 0 and 5 % wait for the owner's decision (MVP §14 target 4).

| Move | Hitbox | 0 % | 30 % | 60 % | 100 % | 150 % |
|---|---|---|---|---|---|---|
| jab1 | 0 | -3 | -3 | -2 | -1 | +0 |
| jab1 | 1 | -3 | -3 | -2 | -1 | +0 |
| jab2 | 0 | -3 | -3 | -2 | -1 | +0 |
| jab2 | 1 | -3 | -3 | -2 | -1 | +0 |
| jab3 | 0 | -1 | +3 | +6 | +8 | +11 |
| jab3 | 1 | -1 | +3 | +6 | +8 | +11 |
| ftilt | 1 | +3 | +9 | +12 | +17 | +21 |
| ftilt | 0 | +3 | +9 | +12 | +17 | +21 |
| utilt | 0 | +6 | +11 | +15 | +18 | +21 |
| utilt | 1 | +6 | +11 | +15 | +18 | +21 |
| dtilt | 0 | +8 | +12 | +16 | +21 | +24 |
| dtilt | 1 | +8 | +12 | +16 | +21 | +24 |
| dash_attack | 0 | +3 | +7 | +9 | +12 | +14 |
| dash_attack | 1 | -4 | -1 | +3 | +8 | +11 |
| fsmash | 1 | -5 | -1 | +2 | +6 | +10 |
| fsmash | 0 | -7 | -1 | +5 | +9 | KO |
| usmash | 0 | -5 | +4 | +8 | +13 | KO |
| usmash | 1 | -5 | +3 | +6 | +10 | KO |
| dsmash | 1 | +0 | +4 | +9 | +12 | KO |
| dsmash | 0 | -8 | -4 | -1 | +2 | +7 |
| getup_attack | 0 | +7 | +9 | +10 | +12 | +14 |
| getup_attack | 1 | +12 | +14 | +15 | +17 | +19 |

## Gladiator: on shield

Frames a defender who drops his shield is free before the attacker (5 or more: a jab punishes).

| Move | Hitbox | Frames |
|---|---|---|
| jab1 | 0 | -2 |
| jab1 | 1 | -2 |
| jab2 | 0 | -2 |
| jab2 | 1 | -2 |
| jab3 | 0 | 7 |
| jab3 | 1 | 7 |
| ftilt | 0 | -3 |
| ftilt | 1 | -3 |
| utilt | 0 | 0 |
| utilt | 1 | 0 |
| dtilt | 0 | -6 |
| dtilt | 1 | -6 |
| dash_attack | 0 | 5 |
| dash_attack | 1 | 5 |
| fsmash | 0 | 7 |
| fsmash | 1 | 9 |
| usmash | 0 | 10 |
| usmash | 1 | 11 |
| dsmash | 0 | 14 |
| dsmash | 1 | 5 |

## Gladiator: jab chain and short-hop aerials on a Ronin

Held Attack lands jab1, jab2, jab3 from 0 to 32 px at 0, 60, 120 and 180 % (36 cases). A rising short-hop nair, fair and bair each touch a standing fighter on 2 frames or more.

## CPU matches: Ronin against Gladiator

3 lives, the game's own CPU on both sides, 40 matches a row. "Spaced" = that fighter's CPU also attacks from his tip range (44 to 58 px for ronin) with a forward tilt, or a forward smash at 80 % or more.

| CPUs | ronin wins | gladiator wins | Draws or time | Avg length (s) | ronin: % dealt a match | gladiator: % dealt a match | ronin: avg KO % | gladiator: avg KO % | ronin tip hits |
|---|---|---|---|---|---|---|---|---|---|
| both plain | 20 | 20 | 0 | 102 | 285 | 330 | 113 | 123 | 167 of 1740 |
| spaced ronin | 21 | 19 | 0 | 95 | 345 | 263 | 128 | 104 | 348 of 1784 |


CHECK OK
