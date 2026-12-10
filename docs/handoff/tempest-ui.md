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
