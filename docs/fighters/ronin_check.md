# Ronin against Gladiator

## Ronin: the move file (content/moves/katana.json)

- **FAIL** bair hitbox 1: angle 280 is not one of the band's [[28, 72], 361]
- **FAIL** getup_attack hitbox 0: r is 12, outside the band 10 to 11
- **FAIL** getup_attack hitbox 1: r is 12, outside the band 10 to 11

## Ronin: reach on a standing Gladiator

Distance between the two fighters' centres at the start of the move, in game px (1 px = 2 art px). An aerial is started 30 px above the ground (dair 70).

| Move | Hitbox | First frame | Hits first from | to | Note |
|---|---|---|---|---|---|
| jab1 | 0 | 5 | -9 | 37 |  |
| jab1 | 1 | 6 | | |  (never the first hit on a standing fighter) |
| jab1 | 2 | 5 | 38 | 49 |  |
| jab1 | 3 | 6 | 50 | 54 |  |
| jab2 | 0 | 5 | -4 | 36 |  |
| jab2 | 1 | 6 | | |  (never the first hit on a standing fighter) |
| jab2 | 2 | 5 | 37 | 54 |  |
| jab2 | 3 | 6 | | |  (never the first hit on a standing fighter) |
| jab3 | 0 | 6 | -2 | 55 |  |
| jab3 | 1 | 6 | 56 | 59 | sweetspot |
| ftilt | 0 | 8 | 8 | 48 |  |
| ftilt | 1 | 8 | 49 | 59 | sweetspot |
| utilt | 0 | 6 | 9 | 33 |  |
| utilt | 1 | 8 | 2 | 8 | late |
| utilt | 2 | 6 | | | sweetspot (never the first hit on a standing fighter) |
| utilt | 3 | 8 | | | sweetspot (never the first hit on a standing fighter) |
| dtilt | 0 | 6 | 0 | 34 |  |
| dtilt | 1 | 6 | 35 | 39 | sweetspot |
| dash_attack | 0 | 12 | 39 | 71 |  |
| dash_attack | 1 | 12 | 72 | 93 | sweetspot |
| fsmash | 0 | 13 | -1 | 54 | sourspot |
| fsmash | 1 | 14 | | | sourspot (never the first hit on a standing fighter) |
| fsmash | 2 | 13 | 55 | 59 | sweetspot |
| fsmash | 3 | 14 | 60 | 62 | sweetspot |
| usmash | 0 | 11 | -8 | 12 | sourspot |
| usmash | 1 | 12 | -13 | 22 | sourspot |
| usmash | 2 | 11 | | | sweetspot (never the first hit on a standing fighter) |
| usmash | 3 | 12 | | | sweetspot (never the first hit on a standing fighter) |
| dsmash | 0 | 7 | -5 | 35 | sourspot |
| dsmash | 1 | 8 | | | sourspot (never the first hit on a standing fighter) |
| dsmash | 2 | 7 | 36 | 39 | sweetspot |
| dsmash | 3 | 8 | | | sweetspot (never the first hit on a standing fighter) |
| dsmash | 4 | 14 | -30 | -6 | back, sourspot |
| dsmash | 5 | 14 | -39 | -31 | back, sweetspot |
| nair | 0 | 5 | 22 | 24 |  |
| nair | 1 | 6 | | |  (never the first hit on a standing fighter) |
| nair | 2 | 7 | 0 | 32 |  |
| nair | 3 | 9 | -36 | -1 | late |
| nair | 4 | 10 | | | late (never the first hit on a standing fighter) |
| nair | 5 | 5 | | | sweetspot (never the first hit on a standing fighter) |
| nair | 6 | 6 | | | sweetspot (never the first hit on a standing fighter) |
| nair | 7 | 7 | 33 | 35 | sweetspot |
| nair | 8 | 9 | -40 | -37 | late, sweetspot |
| nair | 9 | 10 | -42 | -41 | late, sweetspot |
| fair | 0 | 6 | -4 | 19 |  |
| fair | 1 | 8 | -6 | 40 |  |
| fair | 2 | 6 | | | sweetspot (never the first hit on a standing fighter) |
| fair | 3 | 8 | 41 | 45 | sweetspot |
| bair | 0 | 8 | -36 | -1 | sourspot |
| bair | 1 | 8 | -48 | -37 | meteor, sweetspot |
| bair | 2 | 10 | | | late (never the first hit on a standing fighter) |
| bair | 3 | 11 | 0 | 2 | late |
| uair | 0 | 5 | | |  (never the first hit on a standing fighter) |
| uair | 1 | 6 | | |  (never the first hit on a standing fighter) |
| uair | 2 | 8 | | |  (never the first hit on a standing fighter) |
| uair | 3 | 5 | | | sweetspot (never the first hit on a standing fighter) |
| uair | 4 | 6 | | | sweetspot (never the first hit on a standing fighter) |
| uair | 5 | 8 | | | sweetspot (never the first hit on a standing fighter) |
| dair | 0 | 11 | | |  (never the first hit on a standing fighter) |
| dair | 1 | 12 | | |  (never the first hit on a standing fighter) |
| dair | 2 | 13 | -8 | 2 |  |
| dair | 3 | 14 | -11 | 3 |  |
| dair | 4 | 11 | | | meteor, sweetspot (never the first hit on a standing fighter) |
| dair | 5 | 12 | | | meteor, sweetspot (never the first hit on a standing fighter) |
| getup_attack | 0 | 18 | -47 | 9 | back |
| getup_attack | 1 | 23 | 10 | 46 |  |

## Ronin: lowest KO % on a Gladiator at centre stage

The opponent stands at the stage's centre with no stick input; the hitbox lands from the middle of its reach. "none" = no KO up to 300 %. A KO off the bottom does not count.

| Move | Hitbox | From (px) | Damage | KO % | Note |
|---|---|---|---|---|---|
| jab1 | 0 | 14 | 2.0 | none |  |
| jab1 | 2 | 43 | 2.0 | none |  |
| jab1 | 3 | 52 | 2.0 | none |  |
| jab2 | 0 | 16 | 2.0 | none |  |
| jab2 | 2 | 45 | 2.0 | none |  |
| jab3 | 0 | 26 | 4.5 | none |  |
| jab3 | 1 | 57 | 6.0 | 163 | sweetspot |
| ftilt | 0 | 28 | 8.0 | none |  |
| ftilt | 1 | 54 | 11.5 | 150 | sweetspot |
| utilt | 1 | 5 | 5.0 | none | late |
| utilt | 0 | 21 | 6.0 | none |  |
| dtilt | 0 | 17 | 5.5 | none |  |
| dtilt | 1 | 37 | 8.5 | 189 | sweetspot |
| dash_attack | 0 | 55 | 8.0 | 236 |  |
| dash_attack | 1 | 82 | 11.0 | 150 | sweetspot |
| fsmash | 0 | 26 | 12.0 | 138 | sourspot |
| fsmash | 2 | 57 | 16.0 | 105 | sweetspot |
| fsmash | 3 | 61 | 16.0 | 105 | sweetspot |
| usmash | 1 | 4 | 10.0 | none | sourspot |
| usmash | 0 | 2 | 10.0 | 152 | sourspot |
| dsmash | 5 | -35 | 13.5 | 115 | back, sweetspot |
| dsmash | 4 | -18 | 9.5 | 133 | back, sourspot |
| dsmash | 0 | 15 | 8.5 | 148 | sourspot |
| dsmash | 2 | 37 | 12.5 | 125 | sweetspot |
| nair | 9 | -41 | 7.5 | 193 | late, sweetspot |
| nair | 8 | -38 | 7.5 | 193 | late, sweetspot |
| nair | 3 | -18 | 5.0 | none | late |
| nair | 2 | 16 | 6.0 | none |  |
| nair | 0 | 23 | 6.0 | none |  |
| nair | 7 | 34 | 8.5 | 173 | sweetspot |
| fair | 1 | 17 | 7.5 | none |  |
| fair | 0 | 7 | 7.5 | 250 |  |
| fair | 3 | 43 | 11.0 | 140 | sweetspot |
| bair | 1 | -42 | 11.0 | 236 | meteor, sweetspot |
| bair | 0 | -18 | 8.0 | 219 | sourspot |
| bair | 3 | 1 | 6.0 | 278 | late |
| dair | 3 | -4 | 9.5 | none |  |
| dair | 2 | -3 | 9.5 | 232 |  |
| getup_attack | 0 | -19 | 7.0 | 201 | back |
| getup_attack | 1 | 28 | 7.0 | 201 |  |

## Ronin: on hit, frames the attacker is free before the Gladiator can attack

Ground moves, each hitbox from the nearest distance at which it lands. KO = the hit KO'd. A minus is fine as long as the opponent was sent too far to reach him (that is the test; a real problem is marked PUNISHED). The forward smash's first column is at 10 %: 0 and 5 % wait for the owner's decision (MVP §14 target 4).

| Move | Hitbox | 0 % | 30 % | 60 % | 100 % | 150 % |
|---|---|---|---|---|---|---|
| jab1 | 0 | -3 | -3 | -2 | -2 | -1 |
| jab1 | 2 | -3 | -3 | -2 | -2 | -1 |
| jab1 | 3 | -2 | -2 | -1 | -1 | +0 |
| jab2 | 0 | -3 | -3 | -2 | -2 | -1 |
| jab2 | 2 | -3 | -3 | -2 | -2 | -1 |
| jab3 | 0 | -4 | -2 | +1 | +3 | +6 |
| jab3 | 1 | +0 | +3 | +7 | +10 | +12 |
| ftilt | 0 | -1 | +3 | +6 | +9 | +13 |
| ftilt | 1 | +0 | +7 | +11 | +16 | +19 |
| utilt | 1 | +0 | +3 | +7 | +11 | +14 |
| utilt | 0 | +0 | +4 | +8 | +12 | +14 |
| dtilt | 0 | +3 | +5 | +8 | +11 | +16 |
| dtilt | 1 | +5 | +11 | +16 | +19 | +23 |
| dash_attack | 0 | +3 | +8 | +10 | +12 | +14 |
| dash_attack | 1 | +3 | +8 | +11 | +14 | +18 |
| fsmash | 0 | -3 | -1 | +2 | +5 | +8 |
| fsmash | 2 | -6 | -3 | +3 | +7 | KO |
| fsmash | 3 | -5 | -2 | +4 | +8 | KO |
| usmash | 1 | -4 | +1 | +4 | +7 | +10 |
| usmash | 0 | -4 | +1 | +4 | +7 | +10 |
| dsmash | 5 | -4 | +4 | +8 | +12 | KO |
| dsmash | 4 | +2 | +5 | +9 | +11 | KO |
| dsmash | 0 | -5 | -3 | -1 | +2 | +6 |
| dsmash | 2 | -11 | -4 | -1 | +4 | +9 |
| getup_attack | 0 | +7 | +9 | +10 | +12 | +14 |
| getup_attack | 1 | +12 | +14 | +15 | +17 | +19 |

## Ronin: on shield

Frames a defender who drops his shield is free before the attacker (5 or more: a jab punishes).

| Move | Hitbox | Frames |
|---|---|---|
| jab1 | 0 | -1 |
| jab1 | 1 | -2 |
| jab1 | 2 | -1 |
| jab1 | 3 | -2 |
| jab2 | 0 | -1 |
| jab2 | 1 | -2 |
| jab2 | 2 | -1 |
| jab2 | 3 | -2 |
| jab3 | 0 | 11 |
| jab3 | 1 | 9 |
| ftilt | 0 | 2 |
| ftilt | 1 | -1 |
| utilt | 0 | 8 |
| utilt | 1 | 7 |
| utilt | 2 | 6 |
| utilt | 3 | 4 |
| dtilt | 0 | -4 |
| dtilt | 1 | -7 |
| dash_attack | 0 | 13 |
| dash_attack | 1 | 10 |
| fsmash | 0 | 17 |
| fsmash | 1 | 16 |
| fsmash | 2 | 15 |
| fsmash | 3 | 14 |
| usmash | 0 | 27 |
| usmash | 1 | 26 |
| usmash | 2 | 25 |
| usmash | 3 | 24 |
| dsmash | 0 | 29 |
| dsmash | 1 | 28 |
| dsmash | 2 | 27 |
| dsmash | 3 | 26 |
| dsmash | 4 | 22 |
| dsmash | 5 | 19 |

## Ronin: jab chain and short-hop aerials on a Gladiator

- **FAIL** short-hop fair on a fighter at 40 px touches on 1 frames (target 2 needs 2)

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
| jab3 | 0 | 5 | 3 | 36 |  |
| jab3 | 1 | 6 | -1 | 2 |  |
| jab3 | 2 | 5 | 37 | 41 |  |
| jab3 | 3 | 6 | | |  (never the first hit on a standing fighter) |
| ftilt | 0 | 8 | 10 | 38 |  |
| ftilt | 1 | 10 | | |  (never the first hit on a standing fighter) |
| ftilt | 2 | 8 | -4 | 9 |  |
| ftilt | 3 | 10 | | |  (never the first hit on a standing fighter) |
| utilt | 0 | 6 | -4 | 24 |  |
| utilt | 1 | 8 | -5 | -5 |  |
| utilt | 2 | 10 | -10 | -6 |  |
| utilt | 3 | 6 | 25 | 28 |  |
| utilt | 4 | 8 | | |  (never the first hit on a standing fighter) |
| dtilt | 0 | 6 | 0 | 26 |  |
| dtilt | 1 | 8 | -4 | -1 |  |
| dtilt | 2 | 6 | 27 | 30 |  |
| dtilt | 3 | 8 | 31 | 31 |  |
| dash_attack | 0 | 12 | 34 | 69 |  |
| dash_attack | 1 | 14 | | | late (never the first hit on a standing fighter) |
| fsmash | 0 | 14 | 5 | 35 | sweetspot |
| fsmash | 1 | 16 | | | sweetspot (never the first hit on a standing fighter) |
| fsmash | 2 | 14 | -7 | 4 | sourspot |
| fsmash | 3 | 16 | -9 | -8 | sourspot |
| usmash | 0 | 11 | -12 | 8 | sweetspot |
| usmash | 1 | 12 | 25 | 28 | sweetspot |
| usmash | 2 | 14 | | | sweetspot (never the first hit on a standing fighter) |
| usmash | 3 | 11 | -16 | 24 | sourspot |
| usmash | 4 | 12 | 29 | 30 | sourspot |
| dsmash | 0 | 8 | 3 | 33 |  |
| dsmash | 1 | 16 | -32 | 0 | back |
| dsmash | 2 | 18 | -36 | -33 | back |
| nair | 0 | 5 | -15 | 23 |  |
| nair | 1 | 6 | -22 | -16 |  |
| nair | 2 | 8 | -23 | -23 |  |
| nair | 3 | 9 | | | late (never the first hit on a standing fighter) |
| nair | 4 | 10 | | | late (never the first hit on a standing fighter) |
| nair | 5 | 12 | | | late (never the first hit on a standing fighter) |
| nair | 6 | 14 | | | late (never the first hit on a standing fighter) |
| nair | 7 | 16 | | | late (never the first hit on a standing fighter) |
| nair | 8 | 18 | | | late (never the first hit on a standing fighter) |
| nair | 9 | 20 | | | late (never the first hit on a standing fighter) |
| fair | 0 | 7 | -2 | 34 |  |
| fair | 1 | 8 | -3 | -3 |  |
| fair | 2 | 9 | 35 | 38 |  |
| fair | 3 | 10 | | |  (never the first hit on a standing fighter) |
| fair | 4 | 7 | -4 | -4 |  |
| bair | 0 | 8 | | |  (never the first hit on a standing fighter) |
| bair | 1 | 8 | -29 | 6 |  |
| bair | 2 | 8 | -34 | -30 |  |
| uair | 0 | 6 | | |  (never the first hit on a standing fighter) |
| uair | 1 | 8 | | |  (never the first hit on a standing fighter) |
| uair | 2 | 10 | | |  (never the first hit on a standing fighter) |
| dair | 0 | 12 | | | meteor (never the first hit on a standing fighter) |
| dair | 1 | 14 | | |  (never the first hit on a standing fighter) |
| dair | 2 | 15 | -11 | 1 |  |
| getup_attack | 0 | 18 | -41 | 8 | back |
| getup_attack | 1 | 23 | 9 | 33 |  |

## Gladiator: lowest KO % on a Ronin at centre stage

The opponent stands at the stage's centre with no stick input; the hitbox lands from the middle of its reach. "none" = no KO up to 300 %. A KO off the bottom does not count.

| Move | Hitbox | From (px) | Damage | KO % | Note |
|---|---|---|---|---|---|
| jab1 | 0 | 12 | 2.5 | none |  |
| jab1 | 1 | 32 | 2.5 | none |  |
| jab2 | 0 | 13 | 2.5 | none |  |
| jab2 | 1 | 34 | 2.5 | none |  |
| jab3 | 1 | 0 | 5.0 | 275 |  |
| jab3 | 0 | 19 | 5.0 | 275 |  |
| jab3 | 2 | 39 | 5.0 | 275 |  |
| ftilt | 2 | 2 | 9.0 | 191 |  |
| ftilt | 0 | 24 | 9.0 | 191 |  |
| utilt | 2 | -8 | 6.5 | 242 |  |
| utilt | 1 | -5 | 6.5 | 242 |  |
| utilt | 0 | 10 | 6.5 | 242 |  |
| utilt | 3 | 26 | 6.5 | 242 |  |
| dtilt | 1 | -2 | 6.0 | none |  |
| dtilt | 0 | 13 | 6.0 | none |  |
| dtilt | 2 | 28 | 6.0 | none |  |
| dtilt | 3 | 31 | 6.0 | none |  |
| dash_attack | 0 | 51 | 9.0 | 223 |  |
| fsmash | 3 | -8 | 12.0 | 167 | sourspot |
| fsmash | 2 | -1 | 12.0 | 167 | sourspot |
| fsmash | 0 | 20 | 15.0 | 107 | sweetspot |
| usmash | 3 | 4 | 11.0 | none | sourspot |
| usmash | 0 | -2 | 13.0 | 117 | sweetspot |
| usmash | 1 | 26 | 13.0 | 117 | sweetspot |
| usmash | 4 | 29 | 11.0 | 146 | sourspot |
| dsmash | 2 | -34 | 12.0 | 131 | back |
| dsmash | 1 | -16 | 12.0 | 131 | back |
| dsmash | 0 | 18 | 11.0 | 137 |  |
| nair | 2 | -23 | 8.0 | 214 |  |
| nair | 1 | -19 | 8.0 | 214 |  |
| nair | 0 | 4 | 8.0 | 214 |  |
| fair | 4 | -4 | 9.5 | 167 |  |
| fair | 1 | -3 | 9.5 | 167 |  |
| fair | 0 | 16 | 9.5 | 167 |  |
| fair | 2 | 36 | 9.5 | 167 |  |
| bair | 2 | -32 | 11.0 | 128 |  |
| bair | 1 | -11 | 11.0 | 128 |  |
| dair | 2 | -5 | 9.0 | 223 |  |
| getup_attack | 0 | -16 | 7.0 | 190 | back |
| getup_attack | 1 | 21 | 7.0 | 190 |  |

## Gladiator: on hit, frames the attacker is free before the Ronin can attack

Ground moves, each hitbox from the nearest distance at which it lands. KO = the hit KO'd. A minus is fine as long as the opponent was sent too far to reach him (that is the test; a real problem is marked PUNISHED). The forward smash's first column is at 10 %: 0 and 5 % wait for the owner's decision (MVP §14 target 4).

| Move | Hitbox | 0 % | 30 % | 60 % | 100 % | 150 % |
|---|---|---|---|---|---|---|
| jab1 | 0 | -3 | -3 | -2 | -1 | +0 |
| jab1 | 1 | -3 | -3 | -2 | -1 | +0 |
| jab2 | 0 | -3 | -3 | -2 | -1 | +0 |
| jab2 | 1 | -3 | -3 | -2 | -1 | +0 |
| jab3 | 1 | +0 | +4 | +7 | +9 | +12 |
| jab3 | 0 | -1 | +3 | +6 | +8 | +11 |
| jab3 | 2 | -1 | +3 | +6 | +8 | +11 |
| ftilt | 2 | +3 | +9 | +12 | +17 | +21 |
| ftilt | 0 | +3 | +9 | +12 | +17 | +21 |
| utilt | 2 | +10 | +15 | +19 | +22 | +25 |
| utilt | 1 | +8 | +13 | +17 | +20 | +23 |
| utilt | 0 | +6 | +11 | +15 | +18 | +21 |
| utilt | 3 | +6 | +11 | +15 | +18 | +21 |
| dtilt | 1 | +10 | +14 | +18 | +23 | +26 |
| dtilt | 0 | +8 | +12 | +16 | +21 | +24 |
| dtilt | 2 | +8 | +12 | +16 | +21 | +24 |
| dtilt | 3 | +10 | +14 | +18 | +23 | +26 |
| dash_attack | 0 | +7 | +11 | +13 | +16 | +18 |
| fsmash | 3 | -1 | +3 | +5 | +9 | +12 |
| fsmash | 2 | -3 | +1 | +3 | +7 | +10 |
| fsmash | 0 | -3 | +1 | +7 | +11 | KO |
| usmash | 3 | -5 | +4 | +8 | +13 | KO |
| usmash | 0 | -5 | +4 | +8 | +13 | KO |
| usmash | 1 | -4 | +5 | +9 | +14 | KO |
| usmash | 4 | -4 | +4 | +7 | +11 | KO |
| dsmash | 2 | +2 | +6 | +11 | +14 | KO |
| dsmash | 1 | +0 | +4 | +7 | +12 | +16 |
| dsmash | 0 | **PUNISHED** (-8) | -4 | -1 | +2 | +7 |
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
| jab3 | 1 | 6 |
| jab3 | 2 | 7 |
| jab3 | 3 | 6 |
| ftilt | 0 | 4 |
| ftilt | 1 | 2 |
| ftilt | 2 | 4 |
| ftilt | 3 | 2 |
| utilt | 0 | 8 |
| utilt | 1 | 6 |
| utilt | 2 | 4 |
| utilt | 3 | 8 |
| utilt | 4 | 6 |
| dtilt | 0 | -6 |
| dtilt | 1 | -8 |
| dtilt | 2 | -6 |
| dtilt | 3 | -8 |
| dash_attack | 0 | 12 |
| dash_attack | 1 | 12 |
| fsmash | 0 | 14 |
| fsmash | 1 | 12 |
| fsmash | 2 | 16 |
| fsmash | 3 | 14 |
| usmash | 0 | 26 |
| usmash | 1 | 25 |
| usmash | 2 | 23 |
| usmash | 3 | 27 |
| usmash | 4 | 26 |
| dsmash | 0 | 27 |
| dsmash | 1 | 18 |
| dsmash | 2 | 16 |

## Gladiator: jab chain and short-hop aerials on a Ronin

Held Attack lands jab1, jab2, jab3 from 0 to 32 px at 0, 60, 120 and 180 % (36 cases). A rising short-hop nair, fair and bair each touch a standing fighter on 2 frames or more.

## CPU matches: Ronin against Gladiator

3 lives, the game's own CPU on both sides, 40 matches a row. "Spaced" = that fighter's CPU also attacks from his tip range (49 to 59 px for ronin) with a forward tilt, or a forward smash at 80 % or more.

| CPUs | ronin wins | gladiator wins | Draws or time | Avg length (s) | ronin: % dealt a match | gladiator: % dealt a match | ronin: avg KO % | gladiator: avg KO % | ronin tip hits |
|---|---|---|---|---|---|---|---|---|---|
| both plain | 7 | 33 | 0 | 133 | 353 | 391 | 147 | 135 | 125 of 2282 |
| spaced ronin | 19 | 21 | 0 | 126 | 378 | 335 | 142 | 132 | 157 of 2266 |


CHECK FAILED 5
