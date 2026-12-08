"""Prompts for the Higgsfield pose-reference sheets (PLAN §2.4): three labelled key-pose sheets per warrior,
made from the warrior's own reference image, for the animators to match the rig to. Prints the batch
requests as JSON; the sheets land in art/reference/poses/<warrior>_<sheet>.png.

  python tools/art/pose_prompts.py > requests.json
"""
import json

WARRIORS = {  # warrior: (reference job, class, design, weapon, off-hand or None, taunt, victory)
    "gladiator": ("ff6c142b-a8ab-4fe7-9ac7-4fe225c5eafe", "short_sword", "the same bronze crested helmet with face grille, quilted arm guard, wide belt, loincloth and greaves", "short sword", "tall curved rectangular shield",
                  "raising his sword high toward an unseen crowd, chest out, shield lowered", "sword thrust skyward, shield on his hip, triumphant"),
    "ronin": ("ab02dc00-5105-4363-ad7b-999d778946a4", "katana", "the same black lacquered armour and horned helmet", "katana", None,
              "calmly sliding the katana back into its scabbard at his hip, head bowed", "standing calm and upright, katana resting on his shoulder"),
    "huscarl": ("9930b0ca-11e5-4ce3-9e7d-b556ba50bc5e", "great_axe", "the same nasal helmet, mail shirt, fur cloak and red beard", "long two-handed axe", None,
                "roaring with the axe held overhead in both hands", "leaning on the upright axe, laughing"),
    "knight": ("8027875f-21a0-4d88-9088-3447bca03baf", "longsword", "the same flat-topped great helm, plate and mail armour and white surcoat", "longsword", None,
               "saluting with the sword hilt raised before his visor, blade pointing up", "planting the sword point-down in front of him, both hands on the pommel"),
    "hoplite": ("03a9fa8a-8fbe-462d-82d9-eee5cd746dfd", "spear", "the same crested bronze helmet, bronze cuirass, leather skirt and greaves", "long spear", "round bronze shield",
                "striking the spear shaft against his shield", "spear raised high, shield held forward, chin up"),
    "shinobi": ("84398033-94d0-4e9c-88a0-5a70586b6be0", "short_sword", "the same dark hooded wrappings and mask", "straight short sword", "folding war fan",
                "crouched low, near hand raised in a hand sign at his chest", "standing with the war fan snapped open, sword lowered"),
    "horse_archer": ("fcbb6e7d-93a0-4310-bce1-d3678e4cdb15", "short_sword", "the same fur-trimmed spiked helmet and lamellar coat", "curved sabre", "short recurve bow",
                     "drawing the empty bow toward the sky", "bow raised overhead, sabre lowered, triumphant"),
    "jaguar": ("84233a8d-ae88-4eb4-b5b6-e17ddf293dc7", "mace", "the same quilted gold armour and feathered cat-head helmet", "wooden war club edged with dark stone blades", "round woven shield",
               "crouched low like a prowling cat, club raised, shouting a war cry", "club raised high, shield lifted, proud"),
    "medjay": ("162187a8-d4af-4320-b89c-49e08657b9bb", "short_sword", "the same headband, beaded collar, bracers and white kilt", "bronze sickle-sword (khopesh)", "tall cowhide shield",
               "spinning the sickle-sword in his hand", "sickle-sword raised high, shield planted beside him"),
    "immortal": ("edcabb99-7aa6-4cd9-8cec-0fd9638b3e5e", "spear", "the same head wrap, scale coat and purple robe", "spear with a round counterweight at its butt", "tall woven wicker shield",
                 "tapping the spear's butt on the ground, standing tall", "spear upright, shield beside him, proud"),
    "celtic_champion": ("5aec63e2-7c03-478b-a646-2eb0ae85a27e", "short_sword", "the same spiked hair, mail shirt, belt and checked trousers", "long iron sword", "tall oval wooden shield",
                        "roaring, beating his sword flat against his shield", "sword thrust skyward, shouting"),
    "iklwa": ("875a207a-17f9-432d-8f1a-bbd0f63d9852", "spear", "the same headband, fur arm and leg bands and hide kilt", "short stabbing spear", "tall oval cowhide shield",
              "drumming the spear shaft on his shield", "spear raised high, one knee lifted in a stamp"),
    "varangian": ("06fa892d-01c7-41d6-ab78-b03179af8cac", "great_axe", "the same nasal helmet, scale armour, red trousers and purple cloak", "long two-handed axe", None,
                  "resting the axe on his shoulder, beckoning with his free hand", "axe lifted high overhead in both hands"),
    "janissary": ("e2785086-7d9f-4e7e-8568-329b02f55f86", "short_sword", "the same tall white felt hat, long brown coat, sash and baggy trousers", "curved sabre", None,
                  "saluting with the sabre blade held upright before his face", "sabre raised high, free fist on his hip"),
    "han_swordsman": ("5992f024-adfe-4ae4-8db5-0b4eafec4c54", "short_sword", "the same topknot, lamellar armour and long purple robe", "straight double-edged sword", None,
                      "a flowing flourish, the sword swept behind his back", "sword held upright before him in a formal salute, free hand flat beside the blade"),
}

GROUND = {  # class: 12 panels of sheet A
    "short_sword": ["IDLE: ready stance, knees bent, blade low and forward, near hand up in guard",
                    "JAB 1: a quick short stab straight forward at chest height",
                    "JAB 2: a quick strike forward with the near hand (shield bash or punch), blade pulled back",
                    "JAB 3: a strong finishing upward slash, front foot stepping in",
                    "F-TILT WINDUP: blade drawn back beside the rear hip, weight on the back foot, shoulders turned away",
                    "F-TILT STRIKE: a lunging stab forward at full reach, front knee bent, back leg straight",
                    "U-TILT: an upward arcing slash over his head from front to back",
                    "D-TILT: crouching low, a quick stab forward at ankle height",
                    "DASH ATTACK: running charge, leaning forward, near side leading, blade ready",
                    "F-SMASH CHARGE: deep coiled wind-up, blade raised high behind his head, weight on the back foot",
                    "F-SMASH STRIKE: a huge stepping overhead slash ending low in front, body fully committed forward",
                    "U-SMASH STRIKE: a powerful thrust straight up above his head, rising on his toes"],
    "katana": ["IDLE: relaxed ready stance, knees bent, katana held low in front",
               "JAB 1: a quick short thrust straight forward at chest height",
               "JAB 2: a quick rising backhand cut across the body",
               "JAB 3: a strong finishing forward slash, front foot stepping in",
               "F-TILT WINDUP: katana drawn back over the rear shoulder, weight on the back foot",
               "F-TILT STRIKE: a level slash forward at full reach, weight on the front foot",
               "U-TILT: an arcing slash over his head from front to back",
               "D-TILT: crouching low and sweeping the blade forward along the ground",
               "DASH ATTACK: running lunge forward, blade thrust ahead",
               "F-SMASH CHARGE: deep coiled wind-up, katana raised high behind his head, weight far back",
               "F-SMASH STRIKE: huge downward chop in front of him, body fully committed forward, front knee deeply bent",
               "U-SMASH STRIKE: powerful upward slash straight above his head, rising onto his toes"],
    "longsword": ["IDLE: ready stance, longsword held in both hands, point forward and low",
                  "JAB 1: a quick short thrust forward",
                  "JAB 2: a quick diagonal cut downward",
                  "JAB 3: a strong horizontal sweep forward, front foot stepping in",
                  "F-TILT WINDUP: sword drawn back over the rear shoulder, weight back",
                  "F-TILT STRIKE: a wide level sweep forward at full reach",
                  "U-TILT: a huge arcing cut from front to back over his head",
                  "D-TILT: crouching, a long low thrust at ankle height",
                  "DASH ATTACK: running, a rising diagonal slash forward",
                  "F-SMASH CHARGE: sword raised high behind his head in both hands, body coiled",
                  "F-SMASH STRIKE: huge overhead chop ending low in front, front knee deeply bent",
                  "U-SMASH STRIKE: sweeping the sword in a wide arc straight overhead"],
    "great_axe": ["IDLE: heavy stance, axe held across his body in both hands, head low",
                  "JAB 1: a short shove forward with the haft",
                  "JAB 2: a quick short chop downward",
                  "JAB 3: a heavy rising swing",
                  "F-TILT WINDUP: axe pulled back beside his rear hip, body twisted away",
                  "F-TILT STRIKE: a heavy horizontal swing forward at full reach",
                  "U-TILT: heaving the axe in an arc over his head",
                  "D-TILT: crouching, sweeping the axe low along the ground",
                  "DASH ATTACK: running, swinging the axe in a big low arc",
                  "F-SMASH CHARGE: axe raised high behind his head in both hands, back arched",
                  "F-SMASH STRIKE: massive overhead chop driving the axe head down into the ground in front",
                  "U-SMASH STRIKE: swinging the axe straight up overhead with his whole body"],
    "spear": ["IDLE: spear held at shoulder height pointing forward, shield in front",
              "JAB 1: a quick short thrust forward at chest height",
              "JAB 2: a second quick thrust, slightly lower",
              "JAB 3: a long finishing lunge thrust",
              "F-TILT WINDUP: spear drawn back, weight on the back foot",
              "F-TILT STRIKE: a full lunging thrust forward at full reach",
              "U-TILT: thrusting the spear straight up above his head",
              "D-TILT: crouching low, thrusting the spear forward along the ground",
              "DASH ATTACK: running charge with the spear levelled forward",
              "F-SMASH CHARGE: spear pulled far back, body coiled, shield forward",
              "F-SMASH STRIKE: a huge lunging thrust at full stretch, back leg straight",
              "U-SMASH STRIKE: thrusting the spear straight up, rising onto his toes"],
    "mace": ["IDLE: heavy stance, club held ready beside his shoulder, shield in front",
             "JAB 1: a quick short bash forward",
             "JAB 2: a shove forward with the shield",
             "JAB 3: a heavy rising swing",
             "F-TILT WINDUP: club pulled back beside his head, weight back",
             "F-TILT STRIKE: a heavy forward swing at chest height",
             "U-TILT: an overhead arc from front to back",
             "D-TILT: crouching, a low swing at the shins",
             "DASH ATTACK: running, the club swinging low and forward",
             "F-SMASH CHARGE: club raised high behind his head, body coiled",
             "F-SMASH STRIKE: a huge overhead slam into the ground in front",
             "U-SMASH STRIKE: swinging the club straight up overhead"],
}

AIR = {  # sheet B, with {w} = weapon
    "default": ["U-SMASH CHARGE: crouched low, {w} held low by his side, ready to spring up",
                "D-SMASH CHARGE: low wide stance, {w} held across his body",
                "D-SMASH FRONT: a low sweep along the ground in front of him, legs wide",
                "D-SMASH BACK: the same low stance, sweeping along the ground behind him",
                "N-AIR: in mid-air, a tucked spin with the {w} extended around him",
                "F-AIR: in mid-air, a downward arcing strike in front of him, knees tucked",
                "B-AIR: in mid-air, body still facing right, striking backward behind him",
                "U-AIR: in mid-air, striking upward above his head, legs dangling",
                "D-AIR: in mid-air, stabbing or smashing straight down below his feet, knees pulled up",
                "GRAB: lunging forward, near-side hand reaching out to seize something at chest height",
                "PUMMEL: near-side hand clenched at chest height as if holding a collar, striking with the weapon's pommel",
                "THROW: hurling something heavy forward and away, body twisting"],
}
AIR["spear"] = AIR["default"][:1] + ["D-SMASH CHARGE: spear raised overhead in a throwing grip, aiming down at the ground ahead",
                                     "D-SMASH THROW: hurling the spear down hard into the ground in front of him, the spear leaving his hand",
                                     "D-SMASH BACK: sweeping the spear's butt along the ground behind him"] + AIR["default"][4:]

FLOW = ["JAB 3 WINDUP: weapon pulled back for the finishing blow, weight on the back foot",
        "F-TILT FOLLOW-THROUGH: the weapon carried past the target, body still turning, recovering balance",
        "U-TILT WINDUP: crouched slightly, weapon low in front, about to sweep up",
        "U-TILT FOLLOW-THROUGH: the weapon swung up and over behind him, back arched",
        "DASH ATTACK WINDUP: running hard, weapon pulled back",
        "DASH ATTACK FOLLOW-THROUGH: skidding to a stop, the weapon extended past the target",
        "F-SMASH FOLLOW-THROUGH: after the big blow, weapon carried through low, body twisted and committed",
        "U-SMASH FOLLOW-THROUGH: weapon carried back over his head, body arched",
        "D-SMASH FOLLOW-THROUGH: rising from the low sweep, weapon returning to the front",
        "F-AIR WINDUP: in mid-air, weapon raised high above and behind him",
        "B-AIR WINDUP: in mid-air, body still facing right, looking back over his shoulder, weapon cocked",
        "U-AIR WINDUP: in mid-air, weapon held low, about to swing up",
        "D-AIR WINDUP: in mid-air, weapon raised overhead, about to strike straight down",
        "BACK THROW: hurling something behind him over his shoulder",
        "UP THROW: heaving something straight up overhead with both arms",
        "DOWN THROW: slamming something down at his feet"]

GUARD = ["SPOT DODGE: sidestepping in place, body twisted away, leaning back", "AIR DODGE: in mid-air, body curled and twisted away",
         "LEDGE CLIMB: pulling himself up over an unseen ledge", "LEDGE ROLL: rolling forward up onto the ledge",
         "HELPLESS FALL: falling limp and exhausted, arms loose", "DIZZY: stunned and swaying after his guard broke, weapon drooping",
         "TEETER: wobbling at the edge of a cliff, arms windmilling", "GRABBED: held from the front and struggling, body bent back",
         "SPECIAL THROW WINDUP: drawing his near arm back to hurl a small object", "SPECIAL THROW RELEASE: near arm whipped forward releasing the object",
         "SPECIAL DASH STRIKE: rocketing forward in a low charge, weapon leading", "SPECIAL COUNTER STANCE: calm guard, weapon held ready to parry",
         "SPECIAL COUNTER STRIKE: a sudden riposte straight after parrying", "SPECIAL CHARGE: gathering power, crouched and tense, weapon drawn back",
         "SPECIAL LEAP: rocketing upward, weapon raised above his head", "SPECIAL POWER UP: a fierce shout with fists clenched, body tensed"]

MOVE = ["WALK: mid-stride, front foot planted", "RUN: full sprint, body leaning forward, back foot off the ground",
        "SKID TURN: skidding to a stop, leaning back, front heel digging in", "JUMP SQUAT: crouched deep, about to leap",
        "JUMP: rising through the air, knees tucked", "DOUBLE JUMP: mid-air somersault, body curled",
        "FALL: falling, legs apart, arms out for balance", "LANDING: landing hard, knees deeply bent",
        "CROUCH: crouching low and guarded", "SHIELD: braced and blocking, guard raised in front",
        "DODGE ROLL: tucked roll forward", "HIT: flinching backward from a blow to the chest",
        "TUMBLE: knocked through the air, spinning helplessly", "LEDGE HANG: hanging by one hand from an unseen ledge above, legs dangling"]


STYLE = {  # each warrior's own fighting style (owner, 2026-12-07: "own style and flare for each one's moveset")
    "gladiator": "an arena showman: confident and flashy, quick stabbing combos, shield bashes, flourishes that play to the crowd",
    "ronin": "an iaido master: still and precise, explosive single cuts from low stances, drawing motions, no wasted movement",
    "huscarl": "a berserker: heavy and wild, full-body axe swings whose momentum carries him, roaring",
    "knight": "a trained knight: disciplined fencing guards, powerful two-handed cuts, half-sword thrusts, the weight of plate armour",
    "hoplite": "a phalanx fighter: compact and braced, shield always forward, short powerful overhand spear thrusts from a low stance",
    "shinobi": "acrobatic and sly: low crouching stances, reverse-grip sword slashes, flips and spins, the war fan used to block and slap",
    "horse_archer": "a nimble steppe raider: light on his feet, quick sabre cuts, strikes with the bow limb, leaning and twisting as if still in the saddle",
    "jaguar": "feral and explosive: low prowling crouches, pouncing leaps, wide raking club swings like a big cat's claws",
    "medjay": "a fast desert guard: hooking cuts with the sickle-sword, spinning steps, shoves with the tall shield",
    "immortal": "a disciplined royal guard: upright posture, precise drilled spear thrusts, strikes with both ends of the spear, braced behind the shield",
    "celtic_champion": "a wild champion: huge two-step swings, leaping overhead chops, shield punches, all power and fury",
    "iklwa": "a close-quarters fighter: hooks the guard aside with the shield edge, then short underarm stabs, always stepping forward",
    "varangian": "an imperial bodyguard: heavy, measured and controlled, the axe often resting on his shoulder, wide stance, decisive chops",
    "janissary": "an elite fencer: sweeping curved-sabre arcs, quick footwork, free hand held back for balance, figure-eight cuts",
    "han_swordsman": "an elegant classical swordsman: flowing one-handed forms, a two-finger sword gesture with the free hand, light precise thrusts, long balanced stances",
}

SIGNATURE = {  # move label -> this warrior's own version, replacing the class default
    "shinobi": {"JAB 1": "a quick reverse-grip slash", "JAB 2": "a snap forward with the folded war fan", "JAB 3": "a spinning reverse-grip slash",
                "DASH ATTACK": "a low sliding slash along the ground", "F-SMASH CHARGE": "crouched low, sword in reverse grip behind him, fan open in front",
                "F-SMASH STRIKE": "a low lunging spin-slash", "U-SMASH STRIKE": "a handspring, slashing upward with his feet in the air",
                "N-AIR": "a cartwheel spin with the sword extended", "D-AIR": "diving straight down sword-first"},
    "horse_archer": {"JAB 2": "a quick jab forward with the end of the bow", "U-TILT": "swinging the bow upward over his head",
                     "F-SMASH STRIKE": "a wide sabre cut with a deep twisting lean", "D-SMASH FRONT": "spinning low, the sabre sweeping in front",
                     "D-SMASH BACK": "spinning low, the bow sweeping behind"},
    "jaguar": {"IDLE": "crouched low like a prowling cat, club ready", "D-TILT": "a low raking swipe of the club", "DASH ATTACK": "a leaping pounce with the club raised",
               "F-SMASH STRIKE": "a pouncing leap ending in a crushing overhead blow", "U-SMASH STRIKE": "springing up from a crouch with an uppercut swing of the club"},
    "medjay": {"JAB 3": "a hooking cut pulling the curved blade back toward himself", "F-TILT STRIKE": "a reaching hook cut with the curved blade",
               "U-TILT": "a spinning upward hook over his head", "F-SMASH STRIKE": "a spinning backhand hook cut"},
    "immortal": {"JAB 2": "a jab with the round counterweight at the butt of the spear", "U-TILT": "spinning the spear vertically over his head",
                 "D-SMASH BACK": "striking behind him with the spear's counterweight"},
    "celtic_champion": {"JAB 2": "a punch with the shield boss", "F-SMASH CHARGE": "sword raised overhead, roaring",
                        "F-SMASH STRIKE": "a leaping overhead chop crashing down", "DASH ATTACK": "a charging shoulder ram behind the shield"},
    "iklwa": {"JAB 1": "hooking forward with the shield's edge", "JAB 2": "a short underarm stab", "F-SMASH STRIKE": "shield thrust aside, a lunging underarm stab",
              "DASH ATTACK": "a charging shield ram"},
    "varangian": {"IDLE": "axe resting on his shoulder, wide steady stance", "JAB 1": "a short punch with the end of the axe haft",
                  "F-SMASH STRIKE": "a huge diagonal chop from the shoulder"},
    "janissary": {"JAB 3": "a figure-eight slash", "F-TILT STRIKE": "a sweeping drawing cut across his body", "N-AIR": "a twirling double cut"},
    "han_swordsman": {"IDLE": "long balanced stance, sword forward, free hand raised in a two-finger sword gesture", "JAB 1": "a light precise thrust",
                      "U-TILT": "a flowing circular cut over his head", "F-SMASH STRIKE": "a long lunging thrust in a deep front stance"},
}

GRIP = {"two": "He holds the {w} with both hands: his far-side hand (the arm further from the viewer) at the top of the grip and his near-side hand just below it.",
        "one": "He always holds the {w} in his far-side hand (the arm further from the viewer) and the {o} in his near-side hand.",
        "free": "He always holds the {w} in his far-side hand (the arm further from the viewer); his near-side hand is free."}
TWO = {"katana", "longsword", "great_axe"}


def prompt(w, sheet):
    job, cls, design, weapon, off, taunt, victory = WARRIORS[w]
    grip = GRIP["two" if cls in TWO else ("one" if off else "free")].format(w=weapon, o=off)
    if sheet == "ground":
        panels, cols, rows = GROUND[cls], 4, 3
    elif sheet == "air":
        panels, cols, rows = [p.format(w=weapon) for p in AIR.get(cls, AIR["default"])], 4, 3
    elif sheet == "flow":
        panels, cols, rows = FLOW, 4, 4
    elif sheet == "guard":
        panels, cols, rows = GUARD, 4, 4
    else:
        panels, cols, rows = MOVE + [f"TAUNT: {taunt}", f"VICTORY: {victory}"], 4, 4
    sig = SIGNATURE.get(w, {})
    panels = [p.split(":")[0] + ": " + sig[p.split(":")[0]] if p.split(":")[0] in sig else p for p in panels]
    listed = " ".join(f"{i + 1} {p}." for i, p in enumerate(panels))
    return (f"Animation key-pose reference sheet for a 2D side-view platform fighting game. Draw the warrior from the reference image "
            f"{len(panels)} times, one per panel, in a clean grid of {cols} columns and {rows} rows on a plain flat light grey background. "
            f"Keep his exact design in every panel: {design}, the {weapon}" + (f" and the {off}" if off else "") +
            ", the same colours and body proportions, in the same pixel-art style, full body with both feet visible, all figures the same size. "
            "Every panel uses the same camera: a three-quarter side view with the warrior facing right. " + grip +
            f" His fighting style: {STYLE[w]}; every pose shows that style." +
            " Clear, dynamic, readable poses with a strong line of action, weight shift, anticipation and follow-through, like key frames "
            "drawn by a lead animator. Under each figure, its label in small plain capital letters. Panels, left to right, top to bottom: "
            + listed + " Only this one warrior, no effects, no motion lines, no background details, no logo.")


SENT = 13  # requests 1 to 13 went out at 2k before the styles were added (owner's request, 2026-12-07); the rest are 1k so a
# fourth sheet (anticipation and follow-through) per warrior fits the credits ("enough for a high quality look in motion")
SHEETS = ("ground", "air", "move")


def requests(after=0):
    out, i = [], 0
    for w in WARRIORS:
        for sheet in SHEETS:
            i += 1
            if (w, sheet) == ("ronin", "ground") or i <= after:
                continue
            res = "1k"  # the test sheet (job a8e11383) is the Ronin's ground sheet
            out.append({"index": i, "sheet": f"{w}_{sheet}", "params": {"model": "gpt_image_2_6", "quality": "medium", "resolution": res, "aspect_ratio": "16:9",
                                               "medias": [{"value": WARRIORS[w][0], "role": "image_references"}], "prompt": prompt(w, sheet)}})
    for w in WARRIORS:  # the fourth sheet, numbered after the first 45
        i += 1
        out.append({"index": i, "sheet": f"{w}_flow", "params": {"model": "gpt_image_2_6", "quality": "medium", "resolution": "1k", "aspect_ratio": "16:9",
                                                             "medias": [{"value": WARRIORS[w][0], "role": "image_references"}], "prompt": prompt(w, "flow")}})
    for w in WARRIORS:  # the fifth sheet, low quality so every warrior gets one within the credits
        i += 1
        out.append({"index": i, "sheet": f"{w}_guard", "params": {"model": "gpt_image_2_6", "quality": "low", "resolution": "1k", "aspect_ratio": "16:9",
                                                              "medias": [{"value": WARRIORS[w][0], "role": "image_references"}], "prompt": prompt(w, "guard")}})
    return out


if __name__ == "__main__":
    r = requests(after=SENT)
    batches = {f"b{k}": [{"index": x["index"], "params": x["params"]} for x in r[k * 12:(k + 1) * 12]] for k in range((len(r) + 11) // 12)}
    print(json.dumps({"sheets": {x["index"]: x["sheet"] for x in r}, **batches}, ensure_ascii=False))
