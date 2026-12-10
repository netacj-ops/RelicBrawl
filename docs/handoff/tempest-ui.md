# Bloodlines: The Tempest, the UI: hand-off

Branch `ui-tempest`; master is merged in. The look is the owner's direction B, made calm ("more subtle"; "yes to all").

- **Theme:** `art/ui/tempest_theme.tres` is the project theme (project.godot `[gui] theme/custom`). Its default font is Alegreya (`theme/custom_font`, also `ThemeDB.fallback_font`). It covers Buttons, focus, LineEdit, CheckButton and panels: quiet text on a dark plum plate, with a gold frame and left rule on focus and hover.
- **`view/tempest.gd` (class Tempest):**
  - fonts: `BODY` (Alegreya) and `HEAD` (Cinzel Bold, `art/ui/tempest_head.tres`)
  - the palette: INK, PANEL, CREAM, MUTED, BRONZE, GOLD, EMBER
  - `backdrop()`: the causeway at dusk with light pixelfx rain
  - `logo()`, `heading()`, and `Rain`, the scrolling rain control
- **Title:** `view/title_screen.gd`. It sits over the menu at the start of a run (`main._open_title`). Any key, click or pad button fades it off in 0.25 s.
  - The Gladiator and the Ronin play their real idles, graded into the dusk.
  - Rain, a rare faint swell of light in the far clouds, and PRESS START breathing over 2.4 s.
- **Menu, Controls:** `Menu.panel(..., art=true)` draws the backdrop. An empty title draws the logo. The pause panel keeps the fight showing under a plum shade.
- **Stage select, fighter select:** the backdrop dimmed, Cinzel headings, bronze frames and gold for the cursor. The stage thumbnails are the new stages' `thumb.png`.
- **HUD:** the damage cards are dusk plates with a bronze rule and a player-colour edge, with the damage in Cinzel. The winner banner (the results) and the online lobby banner use the same band, in Cinzel.
- **Screenshots:** `godot --path . -s res://tools/art/ui/ui_shots.gd -- out=<folder>` saves every screen from the real game.
- **Tests:** all 432 pass. One test was updated for the new pyramid layers (`test_stages.gd`, its rain is layer 1 now).
- **Fonts:** Cinzel and Alegreya, from Google Fonts, OFL; the licence sits beside each in `art/ui/fonts/`. **pixelfx:** MIT, `art/ui/fx/pixelfx_CREDITS.txt`.

## Every screen and overlay, and its theme (checked from the running game with tools/art/ui/ui_shots.gd)

| Screen or overlay | Where | Themed |
|---|---|---|
| Title (logo, both fighters, PRESS START) | view/title_screen.gd | yes |
| Main menu | view/menu.gd | yes |
| Controls (rebinding) | view/controls_screen.gd | yes |
| Fighter select | view/fighter_select.gd | yes: centred cards sized to the players in the fight, each fighter's idle, names in Cinzel, a colour slot per player, a gold cursor that breathes |
| Stage select | view/stage_select.gd | yes: the new maps first, the swamp last; the thumbnails are the platform and landmark, at the painting's own light |
| Fight HUD (damage cards, stocks, off-screen arrows) | view/hud.gd | yes |
| Gamepad join line | view/hud.gd | yes: small and quiet; the key list and dev keys show only with the F1 overlay |
| Short messages (pad joined, link copied, stick jump) | view/hud.gd `show_message` | yes: a small framed plate |
| Pause | view/menu.gd (pause panel) | yes |
| Online lobby, online ending, error and disconnect lines | view/hud.gd `banner` → `_card` | yes: a framed card over the dimmed fight, the first line in Cinzel between thin rules |
| Results and rematch | view/results_screen.gd | yes: a second after the last KO; the winner large in his victory pose, his name in his colour, places with stocks and falls, Again and Choose a stage (online: Leave) as themed buttons |
| Data-file load errors, F1 overlay, F4 tuning panel | view/hud.gd, tuning panel | dev only; left plain on purpose |

There are no countdown, GO or KO callouts in the game yet. When they're added, draw them with Tempest.HEAD and the palette.

## Depth pass (2026-12-10)

The owner: "enhance the UI it looks kinda flat and bland".

- Theme: buttons and fields are bevelled plates (`art/ui/orn/btn_*.png`, `field.png`); focus adds a soft gold glow; panels are the bronze filigree frame (`frame_l.png`).
- `Tempest`: `frame_box()`, `stone()`, `divider()`, `gild()` (gilt shader on every `heading()`), `Embers` (in every `backdrop()`), and `FocusSweep`, a light band over the focused button, added once by `main.gd` on layer 55.
- Menu and pause sit in the framed panel with the divider under the title.
- Fighter select: filigree cards and tiles, a sunk portrait well, a breathing gold glow on the cursor, stone and embers.
- Stage select: the frame's outline (`frame_o.png`) over the preview, a gold glow on the chosen tile, lit tile edges.
- HUD: meters are filigree plates with a bevel, a warm glow that grows with damage, a white flash and an ember edge on each hit (on top of the shake), and gem stocks. The lobby card and message plates are framed.
- Results: a framed plate, a gilt VICTORY with the divider, a warm light pool behind the winner, and a staggered fade-in of the rows and buttons.
- Art: `tools/art/ui/ornament_art.py`. Motion sample: `tools/art/ui/motion_shots.gd`.

## Roster fighter select (2026-12-10)

The owner: "the choose your fighter should look like the smash roster". Its layout, in the Tempest style:

- A row of 8 square tiles: the fighters' painted portraits (`art/ui/portraits/`), locked "?" slots, and Random last. A new fighter takes the next slot once he has a portrait (`tools/art/ui/portrait_art.py`); without one, his tile is plain.
- Coins: each player's coin glides over the tiles, floats while he chooses, and drops with a ring when he picks. CPU coins are grey.
- Four seat cards: each card is in its player's colour, with the fighter drawn 3x and standing out over the card's top edge, the fighter's name in gilt, and the player's name tag. A chip shows P1 or CPU and HMN with the device. Empty seats pulse "Press to join".
- READY TO FIGHT sweeps across when everyone has picked; a click on it goes on, as Attack, Enter and Start do.
- There are no CPU levels or HMN/CPU toggles yet: the game has no CPU level setting, and main.gd decides who the CPU plays.
- `tools/net/two_tab_test.mjs` clicks the Gladiator's new tile position. Sample: `tools/art/ui/roster_shots.gd`.
