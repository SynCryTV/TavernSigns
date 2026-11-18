local _, addon = ...

-- AnimationData IDs joined from EmotesText and Emotes for Retail 12.1.5 and Forever 1.60.1.

-- Sit, sleep, stand and kneel are stance commands and use their equivalent model animations.

local retail = {
    [0] = "STAND",
    [60] = "FOLLOW HEALME JOKE OOM SING TALK THANK WAIT YW",
    [61] = "DRINK EAT TOAST",
    [64] = "GASP TALKEX WHOA",
    [65] = "BOGGLE CONFUSED CURIOUS LOST OOPS PONDER PUZZLE SHRUG TALKQ",
    [66] = "BOW CURTSEY",
    [67] = "BYE GREET HAIL HELLO WAVE WELCOME",
    [68] = "ALLIANCE CHEER CONGRATULATE FORTHEALLIANCE FORTHEHORDE HORDE HUZZAH VICTORY",
    [69] = "DANCE",
    [70] = "CACKLE CHUCKLE GIGGLE GLOAT GUFFAW LAUGH ROFL",
    [71] = "LAYDOWN SLEEP",
    [72] = "SIT",
    [73] = "ANGRY INSULT RASP RUDE",
    [74] = "ATTACKMYTARGET GROWL ROAR",
    [75] = "PRAY",
    [76] = "KISS",
    [77] = "CRY FAIL MOURN VIOLIN",
    [78] = "CHICKEN QUACK TAUNT",
    [79] = "BEG GROVEL MERCY PLEAD SURRENDER",
    [80] = "APPLAUD CLAP COMMEND GOLFCLAP IMPRESSED",
    [81] = "FLEE HELPME SHOUT",
    [82] = "FLEX",
    [83] = "BASHFUL BLUSH FLIRT SHY",
    [84] = "BLAME BOOP CHARGE INCOMING OBJECT OPENFIRE POINT",
    [94] = "MOUNTSPECIAL",
    [95] = "BOOT",
    [113] = "SALUTE",
    [115] = "KNEEL",
    [185] = "MAGNIFICENT NOD",
    [186] = "DISAGREE DOUBT NO",
    [195] = "TRAIN",
    [225] = "COWER SCARED",
    [506] = "SNIFF",
    [520] = "READ",
    [1260] = "LEAN",
}

local foreverOverrides = {
    [-1] = "ALLIANCE BOOT COWER FORTHEALLIANCE FORTHEHORDE HORDE HUZZAH IMPRESSED LEAN MAGNIFICENT MOUNTSPECIAL QUACK READ SCARED SNIFF",
    [60] = "WELCOME",
    [64] = "CONGRATULATE",
    [81] = "INCOMING",
}

local iconGroups = {
    inv_misc_book_09 = "ALL INTRODUCE READ TALK TALKEX TALKQ YW",
    inv_misc_spyglass_03 = "SUGGESTED SEARCH PEER GAZE LOOK STARE EYE CURIOUS SUSPICIOUS SHIFTY",
    inv_misc_gem_pearl_05 = "FAVORITES",
    inv_jewelry_ring_03 = "APOLOGIZE TRUCE PROMISE AGREE COMMEND PRAISE CONGRATULATE WELCOME THANK",
    inv_misc_gift_01 = "THANKS OFFER GOODLUCK LUCK BRAVO VICTORY PROUD DING HUZZAH MAGNIFICENT IMPRESSED",
    inv_misc_bell_01 = "HAIL HELLO GREET BYE BECKON BRB FOLLOW SIGNAL GO GOING HURRY WAIT",
    inv_gauntlets_04 = "HIGHFIVE CLAP APPLAUD GOLFCLAP PAT TICKLE HOLDHAND SLAP POKE PINCH SMACK FIDGET TWIDDLE RUFFLE",
    inv_helmet_03 = "SALUTE BOW CURTSEY KNEEL YIELD SURRENDER STAND READY RAISE",
    inv_misc_flower_02 = "SOCIAL LOVE FLIRT CHARM KISS SEXY HUG CUDDLE SMILE BLUSH BASHFUL SHY",
    inv_valentineschocolate01 = "FEELING COMFORT SOOTHE HAPPY GRIN",
    inv_drink_03 = "DRINK CHUG THIRSTY TOAST BURP",
    inv_misc_food_15 = "EAT HUNGRY DROOL LICK",
    inv_misc_note_01 = "OTHER TEXTEMOTES ABSENT BLANK OBJECT",
    inv_misc_questionmark = "AMAZE AWE SURPRISED GASP DOUBT IDEA PONDER PUZZLE THINK BOGGLE NOSEPICK WHOA",
    inv_misc_map_01 = "LOST MAP",
    inv_misc_bag_08 = "BACKPACK",
    inv_misc_coin_01 = "BEG GROVEL PLEAD PITY MERCY",
    inv_misc_herb_19 = "CALM PRAY BREATH",
    inv_potion_76 = "OOM",
    inv_misc_rune_01 = "SNEAK SILENCE SHOO SNUB VETO DISAGREE NO NOD",
    inv_misc_horn_01 = "VOICE SHOUT WHISTLE WARN TRAIN SING CHEER INCOMING OPENFIRE ATTACKMYTARGET STOPATTACK CHARGE HELPME HEALME",
    inv_misc_monsterscales_03 = "GROWL ROAR SNARL HISS BITE SPIT",
    inv_misc_monsterclaw_04 = "POUNCE SCRATCH PET PURR MEOW BOOP",
    inv_egg_03 = "CHICKEN QUACK",
    spell_nature_polymorph = "MOO BARK",
    spell_holy_greaterheal = "HEAL",
    spell_holy_holysmite = "ENCOURAGE",
    spell_holy_sealofsacrifice = "CRY MOURN SIGH REGRET SAD POUT",
    spell_shadow_possession = "HEADACHE FAIL WINCE BADFEELING GROAN",
    spell_shadow_mindsteal = "NERVOUS PANIC SCARED COWER SHUDDER FAINT",
    spell_frost_frostnova = "COLD SHIVER",
    spell_nature_natureswrath = "STINK FART SWEAT SNEEZE COUGH SNIFF SNORT HICCUP RASP SQUEAL SNIP",
    spell_nature_sleep = "SIT SLEEP TIRED YAWN LAYDOWN LEAN FLOP BORED",
    spell_shadow_charm = "GLOAT MOCK SMIRK WINK TEASE INSULT JEALOUS BLAME SCOFF SCOLD SCOWL GLARE GLOWER ANGRY FROWN SERIOUS",
    spell_shadow_impphaseshift = "COVEREARS LISTEN MUTTER WHINE MOAN",
    spell_arcane_blink = "BLINK",
    ability_rogue_sprint = "ACTION FLEE BOUNCE DUCK",
    ability_rogue_feint = "ANIMATED FLEX CROSSARMS SHRUG CONFUSED CRINGE FACEPALM EMBARRASS OOPS EYEBROW ROLLEYES",
    ability_rogue_kidneyshot = "BONK PUNCH SHAKEFIST SNAP",
    ability_warrior_battleshout = "THREATEN CHALLENGE ENEMY REVENGE RUDE MOON BRANDISH TAUNT",
    ability_warrior_charge = "ARM BOOT",
    ability_warrior_bloodbath = "BLEED",
    ability_hunter_beastcall = "MOUNTSPECIAL",
    ability_racial_bearform = "SHAKE",
    ability_rogue_distract = "POINT TAP CRACK",
    spell_holy_renew = "MASSAGE PULSE WORK",
    spell_holy_dizzy = "DANCE SHIMMY FORTHEALLIANCE FORTHEHORDE ALLIANCE HORDE",
    inv_misc_drum_01 = "VIOLIN JOKE JK CACKLE CHUCKLE GIGGLE GUFFAW LAUGH ROFL SNICKER",
    inv_gauntlets_05 = "WAVE",
}

local function indexGroups(result, groups)
    for value, tokens in pairs(groups) do
        for token in tokens:gmatch("%S+") do
            result[token] = value
        end
    end
end

function addon:LoadEmoteData()
    local animation, icons = {}, {}
    indexGroups(animation, retail)
    local _, _, _, interface = GetBuildInfo()
    if interface < 100000 then
        indexGroups(animation, foreverOverrides)
    end
    indexGroups(icons, iconGroups)
    return animation, icons
end
