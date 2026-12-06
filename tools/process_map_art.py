#!/usr/bin/env python3
"""Map Art Pipeline Queue & Post-Processor for DauPhaMMO.

Processes images generated via Chrome Gemini MCP into game-ready assets:
- 42 Seamless 256x256 Pixel-Art ground tiles (moody high-contrast Xianxia palette)
- 33 HD Pixel-Art props (26 existing props + 7 new portals/signs/2.5D border cliffs)
- 5 Hand-painted Volume Maps (960x540) for World Map [M]

Usage:
    python -B tools/process_map_art.py --init-queue
    python -B tools/process_map_art.py --status
    python -B tools/process_map_art.py --process <job_id> <raw_image_path>
    python -B tools/process_map_art.py --verify-only
"""

from __future__ import annotations

import argparse
import json
import math
import sys
from pathlib import Path
from typing import Any

from PIL import Image, ImageChops, ImageEnhance

ROOT = Path(__file__).resolve().parent.parent
STAGING_DIR = ROOT / "tools" / "_staging"
RAW_DIR = STAGING_DIR / "map_raw"
QUEUE_PATH = STAGING_DIR / "map_art_queue.json"

TILES_DIR = ROOT / "assets" / "sprites" / "tiles"
PROPS_DIR = ROOT / "assets" / "sprites" / "props"
UI_DIR = ROOT / "assets" / "sprites" / "ui"

# Prompt bases locked during /grill-me:
TILE_STYLE_BASE = (
    "Top-down 2.5D RPG game ground texture tile, 32-bit HD pixel art style like Octopath Traveler and Sea of Stars, "
    "seamless tileable texture filling 100% edge to edge with NO border, NO frame, NO text, NO characters, NO UI. "
    "Rich dark moody Xianxia fantasy contrast, crisp pixel shading, muted deep tones so glowing lanterns and spells stand out cleanly. "
    "Square 1:1 composition: "
)

PROP_STYLE_BASE = (
    "Single isolated 2.5D RPG game prop sprite in crisp 32-bit HD pixel art (3/4 isometric perspective, dark crisp pixel outlines, "
    "rich moody Xianxia shading, NO text, NO UI, NO shadow on the floor). "
    "Placed centered on a 100% pure flat solid neon magenta (#FF00FF) background with sharp unblurred edges: "
)

TILE_BRIGHT_STYLE_BASE = (
    "Generate a seamless tileable 2D RPG ground texture image in crisp BRIGHT SUNLIT 32-bit HD pixel art (Octopath Traveler / Sea of Stars style), "
    "balanced 45% to 60% bright clear luminance, vibrant readable colors, warm daylight highlights, NO dark muddy shadows, NO black regions, "
    "uniform edge-to-edge lighting with NO border, NO frame, NO text, NO characters. Square 1:1 composition: "
)

PROP_ROOTCLEAN_STYLE_BASE = (
    "Generate a single isolated 2.5D RPG prop sprite image in crisp BRIGHT SUNLIT 32-bit HD pixel art (3/4 isometric perspective, crisp outlines, "
    "vibrant daytime shading, NO square grass patch or diamond dirt slab attached to bottom, clean natural root/stone base resting directly on transparent edge). "
    "Placed centered on a 100% pure flat solid neon magenta (#FF00FF) background with sharp unblurred edges, NO floor cast shadow, NO text: "
)

WORLD_MAP_STYLE_BASE = (
    "Hand-painted fantasy cartography illustration for a dark Xianxia cultivation RPG world map, 16:9 landscape, "
    "rich moody atmospheric colors with subtle mist, inked mountain ridges and glowing landmarks, matching classic painted RPG atlas style. "
    "NO text labels, NO UI buttons, NO map pins: "
)

TILE_CALM_MATTE_BASE = (
    "Generate a seamless tileable top-down 2D RPG ground texture image in a CALM, MONOTONOUS, LOW-DETAIL matte style "
    "(like Tactics Ogre / Octopath Traveler quiet background floor): flat even pastel-muted luminance around 48-62%, "
    "VERY LOW contrast variation, subdued low saturation, tiny subtle grain only, NO bold bricks with black mortar lines, "
    "NO bright colorful leaves/orange clutter/rocks, NO high-contrast shadows, NO borders, NO frames, NO text, NO characters. "
    "Square 1:1 calm uniform ground: "
)

HERO_STRUCTURE_STYLE_BASE = (
    "Generate a single isolated large 2.5D isometric Xianxia RPG architectural or landscape hero asset sprite in crisp 32-bit HD pixel art, "
    "3/4 top-down game perspective, clean harmonious daylight shading with crisp dark outer silhouette outline and NO square grass/dirt base slab attached, "
    "NO floor cast shadow, NO text, NO UI. Centered cleanly on a 100% pure flat solid neon magenta (#FF00FF) background: "
)


def _tile_specs() -> list[dict[str, Any]]:
    # Wave 1: 7 core biome base tiles
    w1 = [
        ("courtyard_stone", "ancient dark slate-blue temple courtyard flagstones with subtle moss in crevices and weathered hairline cracks"),
        ("bamboo_grass", "deep nocturnal emerald-moss forest floor with scattered bamboo leaves, dark rich soil patches and soft clover"),
        ("desert_sand", "wind-sculpted dusk golden-ochre desert sand dunes with fine dark pebbles and subtle rippled shadows"),
        ("gia_nam_deep_magma", "cracked dark volcanic basalt obsidian ground with deep glowing orange-red magma fissures in crevices"),
        ("yunlan_marble", "moonlit indigo-white ancient frost-kissed Sect marble courtyard tiles with pale snow dust in corners"),
        ("hac_giac_obsidian", "dark jagged obsidian-violet stone floor with faint arcane amethyst veins and scorched battle marks"),
        ("dai_thien_cosmic_bridge", "ancient celestial deep-indigo jade bridge flagstones inlaid with faint starry silver astronomical lines"),
    ]
    # Wave 2: remaining 35 tiles
    w2 = [
        ("arena_violet", "martial arena dark carved basalt floor inlaid with subtle tarnished bronze-violet geometric runes"),
        ("bac_vuc_storm_slate", "wet dark storm-swept slate stone slabs with shallow rainwater sheen and dark moss edges"),
        ("bo_de_emerald_sanctum", "sacred ancient jade-emerald temple stone tiles laced with glowing emerald spiritual tree roots and moss"),
        ("co_de_palace_floor", "ancient imperial obsidian-gold carved palace floor tiles with weathered royal dragon reliefs"),
        ("co_gioi_golden_plaza", "warm dark bronze and aged sandstone grand clan plaza flagstones with subtle golden dust"),
        ("co_long_void_thunder", "void-cracked dark purple dragon-island flagstones with faint crackling violet thunderstone cracks"),
        ("cuu_tieu_blood_clouds", "ominous dark crimson-slate high-altitude altar stones veiled in swirling dark red mist crevices"),
        ("de_do_palace", "grand imperial capital dark granite pavement with muted amber-gold border trim inlays"),
        ("di_tich_ancient_relic", "overgrown sunken ruins weathered grey-green monolith stones covered in moss and crumbled masonry"),
        ("duoc_gioi_herb_terrace", "terraced dark loam spiritual herb garden soil framed by mossy river stones and tiny jade sprouts"),
        ("gia_nam_courtyard", "academic pavilion warm dark grey-ochre stone pavers with subtle bamboo leaf shadows"),
        ("hoa_tong_blossom_jade", "serene dark jade courtyard flagstones dusted with soft scattered plum blossom petals"),
        ("hoang_tuyen_abyss_stone", "netherworld yellow-springs damp dark charcoal rock floor with ghostly pale-teal lichen cracks"),
        ("lac_than_frost_poison", "corrupted frost-poison wasteland dark slate ice ground with eerie toxic teal mineral veins"),
        ("mang_hoang_ancient_jungle", "primordial dark jungle root-entangled earth with damp fern soil and mossy sunken stones"),
        ("nhan_dien_bone_fortress", "grim dark iron-black fortress stone pavement etched with weathered bone-ash cracks"),
        ("noi_vien_jade", "inner academy polished deep sea-jade floor slabs with subtle silver-grey mineral veining"),
        ("o_than_wedding_plaza", "festive nocturnal dark stone town plaza lightly scattered with crimson silk confetti petals"),
        ("oasis_turquoise", "desert oasis damp dark sandstone pebbles beside shallow glowing deep-turquoise mineral spring ripples"),
        ("sandstone_plaza", "weathered desert-city terracotta sandstone blocks with wind-blown amber sand in joints"),
        ("stepping_path", "dark mossy soil footpath with rounded worn grey-slate stepping stones and small pebbles"),
        ("tang_thien_shattered_ridge", "shattered high-mountain dark granite cliff rock fractured by deep abyssal cracks"),
        ("thanh_dan_white_marble", "moonlit alchemist guild cool pale-ash marble slabs with clean recessed dark mortar seams"),
        ("thien_mo_ancient_tomb", "ancient sealed tomb dark ashlar granite floor covered in dust and faded bronze seal scratches"),
        ("thien_nhai_wormhole", "astral rift deep cosmic midnight-black stone cracked with faint cyan spatial-fold energy"),
        ("thien_phan_magma", "molten pagoda scorched iron-black grate and basalt stones glowing warmly from deep magma underneath"),
        ("thien_phu_grand_citadel", "fortress citadel heavy dark iron-slate pavers with subtle weathered bronze seam inlays"),
        ("thien_son_blood_pool", "misty mountain stone bank stained with deep dark crimson mineral veins and wet obsidian sheen"),
        ("tinh_van_star_pavilion", "starry mountain pavilion deep midnight-navy slate flagstones flecked with subtle silver star-dust"),
        ("tinh_vuc_starfield", "deep astral void floor of dark cosmic obsidian stone dotted with subtle distant nebula dust"),
        ("viem_minh_siege_wall", "battlefield scorched dark basalt rampart stone with soot marks and cracked cobblestone joints"),
        ("volcanic_basalt", "rough cooled dark charcoal volcanic basalt rock ground with warm subtle ember soot in cracks"),
        ("vong_hon_mist_stone", "soul-valley damp dark blue-grey gravestone cobbles veiled in creeping moss wisps"),
        ("xuat_van_poison_marsh", "dark murky swamp mud and cracked peat earth with subtle bubbling violet-green toxic puddles"),
        ("yeu_hoa_lotus_sea", "charred volcanic crystal bed with dark crimson-rose glowing lotus-flame magma cracks"),
    ]
    w4 = [
        ("river_water", "deep emerald-jade mountain river water surface with gentle dark teal ripples and subtle moonlight reflections, uniform all-over water texture"),
        ("river_lava", "dark glowing molten crimson-orange river magma crusted with small cooled obsidian islands, uniform all-over lava flow pattern"),
        ("wood_bridge", "top-down rustic weathered dark bamboo and timber suspension bridge planks bound with hemp rope, repeating wooden slats"),
        ("stone_bridge", "top-down carved ancient Chinese slate-jade stone arch bridge flagstones with recessed dark mortar lines"),
    ]
    out: list[dict[str, Any]] = []
    for tid, desc in w1:
        out.append({
            "id": f"tile_{tid}",
            "wave": 1,
            "kind": "tile",
            "target": f"assets/sprites/tiles/{tid}.png",
            "w": 256,
            "h": 256,
            "prompt": TILE_STYLE_BASE + desc,
            "status": "pending",
        })
    for tid, desc in w2:
        out.append({
            "id": f"tile_{tid}",
            "wave": 2,
            "kind": "tile",
            "target": f"assets/sprites/tiles/{tid}.png",
            "w": 256,
            "h": 256,
            "prompt": TILE_STYLE_BASE + desc,
            "status": "pending",
        })
    for tid, desc in w4:
        out.append({
            "id": f"tile_{tid}",
            "wave": 4,
            "kind": "tile",
            "target": f"assets/sprites/tiles/{tid}.png",
            "w": 256,
            "h": 256,
            "prompt": TILE_STYLE_BASE + desc,
            "status": "pending",
        })

    # Wave 5: 42 Bright High-Readability Tiles + 1 Depth Bank Wall Tile (= 43 tile jobs in Wave 5)
    w5_tiles = [
        # 6 Hero Daylight Core Tiles
        ("courtyard_stone", "sunlit warm beige-silver ancient Xianxia temple courtyard flagstones with crisp light mortar seams and delicate pale jade moss"),
        ("bamboo_grass", "vibrant sunlit fresh emerald-green mountain bamboo meadow grass with soft golden afternoon dappled highlights, clover and fallen jade leaves"),
        ("o_than_wedding_plaza", "bright warm sunlit cream-limestone and rose-terracotta town plaza flagstones lightly scattered with bright crimson & gold silk petals"),
        ("river_water", "bright sunlit crystal-clear jade-turquoise flowing mountain river water with sparkling aqua surface ripples and sunlit shallow highlights"),
        ("wood_bridge", "bright sunlit warm golden cedar and honey-bamboo wooden bridge deck planks bound with tan hemp rope, clear grain"),
        ("stone_bridge", "bright sunlit carved pale warm limestone-and-jade Chinese arch bridge flagstones with crisp recessed seams"),
        # 1 New 2.5D Depth Transition Tile
        ("river_bank_north", "horizontal 2.5D vertical mossy earthen & warm sandstone river bank cliff wall, top 25% bright emerald grass lip overhanging shaded sunlit stone wall face down into water edge"),
        # 36 Remaining Biome Tiles (Bright Sunlit / High-Readability Vivid Detail)
        ("stepping_path", "sunlit warm golden-ochre garden dirt footpath inlaid with smooth light beige-grey rounded stepping flagstones and tiny fresh grass sprigs"),
        ("gia_nam_courtyard", "bright sunlit warm sandstone and honey-ochre academy courtyard pavers with crisp clean stone seams"),
        ("noi_vien_jade", "bright luminous pale sea-jade and celadon polished courtyard slabs with delicate white marble veining"),
        ("de_do_palace", "grand sunlit imperial capital cream-marble and warm gold-trimmed royal palace floor tiles"),
        ("hoa_tong_blossom_jade", "bright sunlit pale celadon-jade garden stones dusted with vivid soft-pink plum blossom petals"),
        ("duoc_gioi_herb_terrace", "sunlit rich warm terracotta garden soil terraced with pale stone pavers and bright vibrant green herb sprouts"),
        ("thien_phu_grand_citadel", "bright sunlit silver-grey granite fortress plaza stones with polished bronze geometric trim"),
        ("co_gioi_golden_plaza", "radiant sunlit antique gold and warm limestone clan square tiles glowing cleanly"),
        ("bo_de_emerald_sanctum", "luminous sunlit emerald-jade sanctuary stone tiles glowing softly with golden-green spirit veins"),
        ("mang_hoang_ancient_jungle", "sunlit dappled tropical jade-moss forest earth with warm golden ferns, bright foliage litter and smooth mossy stones"),
        ("di_tich_ancient_relic", "sunlit weathered warm sage-limestone ancient temple ruins covered with bright green creeping moss vines"),
        ("oasis_turquoise", "bright sunlit desert oasis golden wet sand pebbles beside sparkling bright turquoise lagoon water ripples"),
        ("river_lava", "vivid luminous bright orange-gold molten flowing river lava crusted with medium charcoal-bronze magma rocks, glowing intensely without black void"),
        ("gia_nam_deep_magma", "high-contrast weathered warm slate-bronze volcanic stone cracked with vivid bright amber-orange glowing magma veins"),
        ("thien_phan_magma", "bright industrial bronze-slate temple floor grates with luminous bright golden-orange molten fire glow beneath"),
        ("volcanic_basalt", "readable medium-grey warm volcanic rock pavers with glowing coral-orange ember fissures and dusty ash highlights"),
        ("yeu_hoa_lotus_sea", "vivid radiant rose-crimson and warm gold crystalline floor veined with glowing pink lotus-flame energy"),
        ("cuu_tieu_blood_clouds", "vivid dramatic slate-violet cloud-etched sky-palace floor threaded with bright glowing ruby energy ribbons"),
        ("thien_son_blood_pool", "readable medium-grey wet mountain slate laced with bright glowing scarlet mineral streams"),
        ("hac_giac_obsidian", "readable violet-slate battleground flagstones inlaid with bright luminous amethyst crystals and clean chiseled joints"),
        ("viem_minh_siege_wall", "bright crisp weathered warm grey fortress cobbles and sandstone rampart paving with subtle battle scorch lines"),
        ("arena_violet", "vivid twilight-indigo carved martial arena floor inlaid with glowing bright gold and violet rune rings"),
        ("bac_vuc_storm_slate", "bright cool rain-washed silver-blue slate flagstones reflecting soft sky light with pale moss seams"),
        ("lac_than_frost_poison", "luminous pale ice-blue frost stone cracked with vivid bright emerald-cyan glowing mineral veins"),
        ("xuat_van_poison_marsh", "readable olive-sage swamp moss stones with bright vivid lime-jade mineral pools and glowing spore patches"),
        ("vong_hon_mist_stone", "clear cool silver-indigo mountain temple cobbles with soft glowing pale-cyan spirit mist veins"),
        ("hoang_tuyen_abyss_stone", "readable cool teal-slate underground canyon rock floor threaded with bright pale-aqua spirit veins"),
        ("nhan_dien_bone_fortress", "crisp pale ash-grey and warm bone-toned fortress stone tiles with clean carved geometric joints"),
        ("thien_mo_ancient_tomb", "readable warm weathered sandstone-grey ancient tomb floor tiles inlaid with bright antique gold seal lines"),
        ("tang_thien_shattered_ridge", "bright crisp mountain silver-granite ridge rocks cracked with luminous azure mountain qi fissures"),
        ("co_de_palace_floor", "radiant sunlit antique gold and ivory carved royal palace marble tiles with dragon reliefs"),
        ("dai_thien_cosmic_bridge", "bright luminous celadon-indigo celestial bridge flagstones inlaid with glowing bright gold-silver starlight lines"),
        ("co_long_void_thunder", "vivid indigo-silver dragon temple flagstones pulsing with bright sky-blue and gold lightning veins"),
        ("tinh_van_star_pavilion", "luminous royal-blue slate flagstones sparkling with bright pale-gold constellation inlays"),
        ("tinh_vuc_starfield", "vivid indigo-amethyst astral marble courtyard inlaid with glowing turquoise nebula stone veins"),
        ("thien_nhai_wormhole", "bright azure-indigo carved portal plaza stones lit by radiant cyan spatial runes"),
    ]
    for tid, desc in w5_tiles:
        out.append({
            "id": f"w5_tile_{tid}",
            "wave": 5,
            "kind": "tile",
            "bright_mode": True,
            "horiz_only": (tid == "river_bank_north"),
            "target": f"assets/sprites/tiles/{tid}.png",
            "w": 256,
            "h": 64 if (tid == "river_bank_north") else 256,
            "prompt": TILE_BRIGHT_STYLE_BASE + desc,
            "status": "pending",
        })

    # Wave 6: ALL 46 calm monotonous low-detail ground/path/water/bridge tiles (zero black grout, zero busy clutter, zero + seam!)
    w6_tiles = [
        ("courtyard_stone", "calm pale warm beige-grey smoothed limestone courtyard tiles with ultra-faint thin light-grey joints, very subtle dusty patina, minimal detail"),
        ("bamboo_grass", "calm muted sage-olive meadow grass turf with uniform soft velvet blades, low contrast, no bright flowers or dark soil holes"),
        ("desert_sand", "calm pale warm beige-taupe flat desert sand with very faint soft wind ripples, low contrast, uniform matte sand"),
        ("sandstone_plaza", "calm muted pale ochre-sandstone worn smooth plaza slabs with faint soft dusty seams, low contrast"),
        ("yunlan_marble", "calm muted pale mist-grey marble courtyard floor slabs with ultra-faint silver hairline veins, uniform calm surface"),
        ("thanh_dan_white_marble", "calm pale dove-grey and soft jade-white smooth stone paving with delicate thin medium-grey joints (NO dark black lines), quiet understated floor"),
        ("mang_hoang_ancient_jungle", "calm muted deep olive-moss forest turf with subtle damp green moss texture only, NO orange leaves, NO bright twigs, low contrast so dark monsters stand out"),
        ("stepping_path", "calm muted pale dusty-tan packed earth footpath with sparse tiny flattened beige pebbles blended softly into soil, low contrast"),
        ("o_than_wedding_plaza", "calm muted warm cream-sandstone town square tiles with faint warm rosy dust tint, very subtle joints, low detail"),
        ("gia_nam_courtyard", "calm pale sandstone-beige academy courtyard pavers with faint hairline seams, uniform quiet stone"),
        ("noi_vien_jade", "calm muted pale celadon-grey matte stone floor slabs with barely visible smooth seams, low contrast"),
        ("de_do_palace", "calm muted warm ivory-grey capital square stone pavers with thin faint beige seams, low detail"),
        ("hoa_tong_blossom_jade", "calm muted soft pale sage-jade garden paving with subtle gentle texture, almost plain clean floor"),
        ("duoc_gioi_herb_terrace", "calm muted earthy sage-loam garden ground with soft uniform soil grain, very low contrast, no loud bright leaves"),
        ("thien_phu_grand_citadel", "calm muted cool silver-grey dressed fortress floor slabs with thin medium-grey seams, quiet matte texture"),
        ("co_gioi_golden_plaza", "calm muted pale champagne-sandstone clan plaza floor, uniform matte tone, minimal detail"),
        ("bo_de_emerald_sanctum", "calm muted dusty sea-green sanctuary stone floor with faint soft moss tint, low contrast"),
        ("di_tich_ancient_relic", "calm muted weathered pale moss-grey ancient stone paving, uniform subdued tones, minimal cracks"),
        ("oasis_turquoise", "calm muted pale warm sandbank silt with subtle soft moisture sheen, uniform low-detail desert ground"),
        ("gia_nam_deep_magma", "calm muted warm charcoal-ash volcanic stone floor with soft subtle amber-rust tint in hairline cracks, medium-dark matte grey so characters pop"),
        ("thien_phan_magma", "calm muted warm ash-slate volcanic stone tiles with subtle dim bronze sheen in seams, low contrast"),
        ("volcanic_basalt", "calm muted dusty grey-brown basalt stone floor with faint matte mineral grain, uniform medium tone"),
        ("yeu_hoa_lotus_sea", "calm muted dusty rose-slate smooth volcanic crystal floor with faint subtle pink tint, very low contrast"),
        ("cuu_tieu_blood_clouds", "calm muted dusty mauve-slate mist floor with soft subtle overcast clouds pattern, low detail"),
        ("thien_son_blood_pool", "calm muted cool wet grey mountain slate with very faint muted burgundy mineral stains, uniform quiet rock"),
        ("hac_giac_obsidian", "calm muted cool violet-slate flat stone paving with faint thin seams, NO harsh black shadows, characters stand out clearly"),
        ("viem_minh_siege_wall", "calm muted weathered warm medium-grey battlefield stone cobbles, soft joints, low contrast"),
        ("arena_violet", "calm muted dusty lavender-grey smooth martial arena stone floor, minimal detail, even matte lighting"),
        ("bac_vuc_storm_slate", "calm muted cool overcast grey-blue slate flagstones, uniform matte stone"),
        ("lac_than_frost_poison", "calm muted pale frost-grey smooth ice-stone surface with faint cool cyan hue, very low contrast"),
        ("xuat_van_poison_marsh", "calm muted dusty sage-olive damp peat moss ground, uniform matte swamp turf without bright neon puddles"),
        ("vong_hon_mist_stone", "calm muted cool pale mist-slate temple cobbles, thin light joints, low contrast"),
        ("hoang_tuyen_abyss_stone", "calm muted teal-slate flat underground stone floor, subtle grain, no harsh contrast"),
        ("nhan_dien_bone_fortress", "calm muted warm pale ash-stone fortress pavers, thin medium-grey joints, minimal detail"),
        ("thien_mo_ancient_tomb", "calm muted dusty sandstone-grey smooth tomb floor slabs, subtle grain, very quiet floor"),
        ("tang_thien_shattered_ridge", "calm muted cool light-grey mountain granite floor with very fine subtle lines, low contrast"),
        ("co_de_palace_floor", "calm muted pale parchment-beige ancient palace flagstones with delicate soft joints, low contrast"),
        ("dai_thien_cosmic_bridge", "calm muted cool slate-blue flat stone bridge floor with very faint silver dust tint, low detail"),
        ("co_long_void_thunder", "calm muted dusty slate-indigo ancient temple pavers, soft grain, minimal contrast"),
        ("tinh_van_star_pavilion", "calm muted cool blue-grey stone pavilion floor, smooth uniform matte texture"),
        ("tinh_vuc_starfield", "calm muted twilight blue-slate stone courtyard floor with faint misty grain, low contrast"),
        ("thien_nhai_wormhole", "calm muted soft teal-indigo smooth stone floor, even tone, minimal detail"),
        ("river_water", "calm muted soft jade-teal mountain river surface with gentle subtle water ripples, natural understated water texture"),
        ("river_lava", "calm muted warm terracotta-orange flowing magma river with soft matte warm ember sheen, even tone"),
        ("wood_bridge", "top-down calm muted weathered brown timber bridge planks with subtle wood grain and faint rope bindings"),
        ("stone_bridge", "top-down calm muted medium pale-grey dressed stone bridge pavers with thin subtle mortar joints"),
    ]
    for tid, desc in w6_tiles:
        out.append({
            "id": f"w6_tile_{tid}",
            "wave": 6,
            "kind": "tile",
            "calm_mode": True,
            "target": f"assets/sprites/tiles/{tid}.png",
            "w": 256,
            "h": 256,
            "prompt": TILE_CALM_MATTE_BASE + desc,
            "status": "pending",
        })
    return out


def _world_map_specs() -> list[dict[str, Any]]:
    vols = [
        ("world_map_vol1", "Gia Ma Empire region: golden desert dunes on west, ancient fortified towns, misty dark pine mountain range on east, snow-capped sword sect peak, dark ocean borders"),
        ("world_map_vol2", "Canaan Academy & Black Corner Region: lush forested valley with stone academy towers and a towering dark volcanic lava spire surrounded by lawless obsidian peaks"),
        ("world_map_vol3", "Central Plains (Zhongzhou): sweeping rivers, grand white-jade Pill Tower ringed by glowing clouds, astral star-pavilion mountains, and blood-mist peak"),
        ("world_map_vol4", "Ancient Relics & Bodhi Wasteland: floating purple lightning dragon islands, sunken stone ruin temples, and a colossal glowing emerald Ancient Bodhi Tree in wild jungle"),
        ("world_map_vol5", "Emperor Realm & Great Thousand World: grand golden-crimson alliance citadel facing dark purple Soul Realm abyss, fiery ancient tomb crater, and starry cosmic portal bridge"),
    ]
    return [
        {
            "id": vid,
            "wave": 1,
            "kind": "world_map",
            "target": f"assets/sprites/ui/{vid}.png",
            "w": 960,
            "h": 540,
            "prompt": WORLD_MAP_STYLE_BASE + desc,
            "status": "pending",
        }
        for vid, desc in vols
    ]


def _prop_specs() -> list[dict[str, Any]]:
    # Wave 1: 7 new architectural/border/portal assets
    w1_props = [
        ("portal_runic_arch", 160, 176, "bottom", "ancient Xianxia carved dark basalt stone teleport archway with glowing cyan-gold spatial vortex swirling inside the arch"),
        ("sign_post_jade", 88, 112, "bottom", "traditional Chinese dark lacquered wooden directional signpost pillar with a carved glowing jade hanging plaque"),
        ("border_cliff_forest", 220, 140, "bottom", "wide 2.5D mossy granite mountain crag ridge crowned with gnarled dark pine trees and ferns for map edge backdrop"),
        ("border_cliff_desert", 220, 140, "bottom", "wide 2.5D weathered ochre sandstone canyon rock ridge with wind-carved ledges and dry desert scrub"),
        ("border_cliff_volcanic", 220, 140, "bottom", "wide 2.5D jagged dark volcanic basalt cliff ridge with glowing orange magma veins in deep cracks"),
        ("border_cliff_glacial", 220, 140, "bottom", "wide 2.5D frozen indigo-stone cliff ridge capped with snowdrifts and sharp translucent ice icicles"),
        ("border_cliff_abyss", 220, 140, "bottom", "wide 2.5D ruined dark obsidian monolith cliff ridge sprouting sharp glowing violet-amethyst crystals"),
    ]
    # Wave 3: 26 existing props upgraded to crisp HD pixel art matching current dimensions
    w3_props = [
        ("grand_hall_gate", 220, 196, "bottom", "ornate traditional Chinese crimson-pillared and dark blue-tiled grand ceremonial sect archway gate with carved stone plinths"),
        ("prop_alchemy_house", 216, 196, "bottom", "traditional two-story Chinese dark wood & indigo curved-roof alchemist pavilion with warm glowing paper windows and red lanterns"),
        ("prop_xianxia_pavilion", 196, 196, "bottom", "octagonal Xianxia martial pavilion with dark jade-slate upturned eaves, vermilion pillars and stone steps"),
        ("prop_market_stall", 148, 140, "bottom", "traditional Xianxia street merchant stall with dark cloth awning, glowing warm lantern, medicine jars and scrolls"),
        ("prop_sect_banner", 96, 160, "bottom", "tall weathered dark bronze war banner pole flying a tattered crimson-and-gold Xianxia sect standard"),
        ("prop_stone_fence", 160, 104, "bottom", "carved dark grey stone courtyard balustrade wall with auspicious cloud pillar finials and mossy base"),
        ("ancient_pine", 168, 168, "bottom", "gnarled ancient Xianxia cliffside pine tree with dark twisted bark and layered deep-emerald needle canopies"),
        ("bamboo_cluster", 96, 144, "bottom", "dense cluster of tall slender jade-green bamboo stalks with dark mossy soil clump at base"),
        ("mountain_boulder", 132, 116, "bottom", "weathered jagged dark mountain boulder with subtle moss patches and sharp chiseled facets"),
        ("stone_lantern", 72, 112, "bottom", "traditional carved dark stone garden lantern tower with a warm glowing amber flame inside its window"),
        ("forge_cauldron", 104, 124, "bottom", "heavy ancient three-legged bronze alchemy tripod cauldron engraved with dragon patterns and glowing embers at the vent"),
        ("ancient_altar", 112, 128, "bottom", "carved dark obsidian ritual stone pedestal altar glowing with a cyan floating spiritual rune orb"),
        ("soul_tower", 96, 140, "bottom", "sinister dark iron and violet-stone mini soul pagoda monument pulsing with eerie purple spirit mist"),
        ("lava_crystal", 104, 116, "bottom", "cluster of jagged dark volcanic rock shards around a blazing crimson-orange fire crystal"),
        ("ice_pillar", 96, 136, "bottom", "crystalline translucent cyan-blue glacial ice spire rising from dark frost-covered rock"),
        ("poison_totem", 96, 132, "bottom", "weathered stone serpent totem pillar glowing with toxic emerald-green venom veins"),
        ("star_obelisk", 96, 140, "bottom", "tall slender midnight-slate astral stone obelisk inlaid with glowing violet-silver constellations"),
        ("blood_pool_altar", 112, 112, "bottom", "dark gothic crimson stone ritual basin brimming with glowing dark-red spirit blood"),
        ("dragon_core_orb", 104, 124, "bottom", "ornate bronze dragon claws cradling a radiant golden-amber spiritual dragon core orb on stone plinth"),
        ("testing_stele", 96, 140, "bottom", "ancient towering black-stone talent testing stele monument engraved with glowing golden runic inscriptions"),
        ("chest_closed", 76, 72, "bottom", "ornate dark bronze and gold-trimmed Xianxia treasure chest closed with a jade lock clasp"),
        ("chest_open", 76, 72, "bottom", "ornate dark bronze and gold-trimmed Xianxia treasure chest open revealing a soft golden glow inside"),
        ("decal_wildflowers", 96, 84, "center", "flat top-down ground cluster of small wild mountain herbs, dark grass blades and tiny pale blossoms"),
        ("decal_mossy_stones", 112, 88, "center", "flat top-down ground scatter of small dark flat stepping pebbles and velvet green moss tufts"),
        ("decal_fallen_petals", 104, 88, "center", "flat top-down delicate swirl of fallen plum and lotus petals scattered sparsely"),
        ("decal_rune_circle", 128, 96, "center", "flat top-down weathered golden-jade ancient Daoist magic formation circle etched cleanly"),
    ]
    # Wave 4: 7 blocking terrain / river / fortress props + 4 pixel weather particles
    w4_props = [
        ("bamboo_thicket", 168, 160, "bottom", "dense lush grove cluster of 6 tall thick jade-green bamboo stalks and overlapping leafy canopies rooted in dark mossy earth"),
        ("city_wall_h", 200, 124, "bottom", "horizontal segment of ancient Chinese fortified grey-slate stone city rampart wall with crenelated battlements and subtle moss"),
        ("city_wall_v", 96, 176, "bottom", "vertical isometric segment of ancient Chinese fortified grey-slate stone city rampart wall with carved stone battlements"),
        ("waterfall_cliff", 200, 184, "bottom", "tall 2.5D mossy dark mountain rock cliff face with a glowing cascading white-cyan waterfall pouring into foamy mist pool at base"),
        ("river_reeds", 104, 92, "bottom", "natural riverside cluster of swaying emerald cattail reeds, river pebbles and damp mossy water grass"),
        ("lotus_pad", 96, 76, "center", "top-down cluster of dark emerald floating lily pads with one glowing soft pink Xianxia lotus flower"),
        ("ancient_dead_tree", 152, 164, "bottom", "twisted ancient leafless dead spirit tree with gnarled dark obsidian-grey bark and crooked skeletal branches"),
    ]
    w4_vfx = [
        ("leaf_bamboo", 32, 32, "center", "tiny single isolated bright jade-green pointed bamboo leaf crisp pixel-art icon"),
        ("leaf_autumn", 32, 32, "center", "tiny single isolated warm crimson-amber maple autumn leaf crisp pixel-art icon"),
        ("petal_blossom", 32, 32, "center", "tiny single isolated delicate pale-pink plum blossom flower petal crisp pixel-art icon"),
        ("snowflake_pixel", 32, 32, "center", "tiny single isolated glowing icy-white six-pointed crystal snowflake crisp pixel-art icon"),
    ]
    # Wave 5: 5 New Depth/Transition Props + 16 Root-Clean Bright Props (= 21 prop jobs + 43 tiles = 64 Wave 5 total)
    w5_props = [
        # 5 New Depth & Transition Assets
        ("bridge_abutment", 192, 128, "bottom", "sunlit carved warm pale-limestone and golden cedar bridge approach ramp with 4 broad stone steps leading gently up, clean flat bottom edge on magenta"),
        ("stone_terrace_step", 224, 128, "bottom", "wide sunlit carved pale warm granite Chinese temple plaza step platform with beveled front stair risers, clean straight bottom edge"),
        ("vista_mountains", 512, 192, "bottom", "wide panoramic sunlit Xianxia layered distant jade-teal mountain peaks silhouette veiled in soft bright morning clouds along bottom mist, clean flat solid neon magenta sky"),
        ("fg_bamboo_canopy", 224, 192, "top", "overhanging sunlit bright jade-green bamboo leaves and delicate arching slender green twigs draping from upper edge only, NO ground base"),
        ("shore_foam_pebbles", 160, 112, "center", "curved crescent shoreline cluster of smooth warm wet river pebbles, bright emerald moss tufts and delicate white water foam ripples, NO square dirt slab"),
        # 16 Root-Clean Bright Props (NO diamond grass slab at bottom!)
        ("bamboo_thicket", 176, 176, "bottom", "lush sunlit bright emerald-green grove cluster of 6 tall bamboo stalks and sunlit leafy canopies tapering cleanly to exposed bamboo roots at bottom, NO grass patch"),
        ("bamboo_cluster", 128, 144, "bottom", "bright sunlit cluster of slender vivid jade-green bamboo stalks with vibrant foliage leaves, clean exposed root bases ONLY, NO dirt slab"),
        ("ancient_pine", 168, 176, "bottom", "sunlit Xianxia cliffside ancient pine tree with warm russet-brown bark and vibrant layered emerald needle canopies, clean exposed roots ONLY, NO grass slab"),
        ("river_reeds", 112, 96, "bottom", "bright sunlit riverside cluster of vivid green cattail reeds and blades rising directly from thin natural reed bases, NO square mud slab"),
        ("lotus_pad", 96, 76, "center", "top-down vibrant emerald-green floating lily pads with glowing bright pink and white lotus blossom petals floating directly on water edge"),
        ("mountain_boulder", 136, 112, "bottom", "bright sunlit weathered warm light-grey granite boulder with vibrant green moss accents on top facets, clean rock bottom outline, NO grass patch"),
        ("cliff_rock_face", 192, 160, "bottom", "tall sunlit 2.5D warm grey-ochre mountain cliff rock formation with vibrant green moss ledges and layered strata, clean jagged stone base"),
        ("border_cliff_forest", 200, 152, "bottom", "wide sunlit 2.5D granite mountain ridge crowned with vibrant sunlit pine trees and bright moss bushes, clean jagged cliff bottom edge"),
        ("prop_alchemy_house", 208, 184, "bottom", "bright sunlit two-story traditional Chinese warm timber and azure-tiled alchemist house with open carved eaves and crisp stone foundation plinth, NO grass yard"),
        ("prop_xianxia_pavilion", 208, 184, "bottom", "bright sunlit octagonal Chinese crimson-and-jade pavilion with gleaming turquoise roof tiles and clean carved white stone base stairs, NO grass pad"),
        ("prop_market_stall", 168, 144, "bottom", "bright sunlit Xianxia street merchant stall with warm cream-and-vermilion striped awning, glowing paper lantern and colorful potion jars, clean wooden posts"),
        ("prop_stone_fence", 160, 96, "bottom", "bright sunlit carved pale-limestone traditional courtyard balustrade railing with lotus finials and clean flat stone curb base"),
        ("stone_lantern", 96, 128, "bottom", "sunlit carved pale grey stone garden lantern tower with warm amber flame glow and clean octagonal pedestal base"),
        ("sign_post_jade", 96, 128, "bottom", "sunlit warm cedar wooden signpost post with gleaming bright jade-green hanging directional plaque, clean wooden post base"),
        ("grand_hall_gate", 208, 184, "bottom", "majestic sunlit crimson-pillared and turquoise-gold roofed Chinese sect archway gate with carved white stone plinths, clean stone base"),
        ("city_wall_v", 104, 176, "bottom", "vertical isometric segment of bright sunlit pale-grey stone fortified Chinese city rampart watchtower with battlements and clean stone plinth"),
    ]
    out: list[dict[str, Any]] = []
    for pid, w, h, align, desc in w1_props:
        out.append({
            "id": f"prop_{pid}",
            "wave": 1,
            "kind": "prop",
            "target": f"assets/sprites/props/{pid}.png",
            "w": w,
            "h": h,
            "align": align,
            "prompt": PROP_STYLE_BASE + desc,
            "status": "pending",
        })
    for pid, w, h, align, desc in w3_props:
        out.append({
            "id": f"prop_{pid}",
            "wave": 3,
            "kind": "prop",
            "target": f"assets/sprites/props/{pid}.png",
            "w": w,
            "h": h,
            "align": align,
            "prompt": PROP_STYLE_BASE + desc,
            "status": "pending",
        })
    for pid, w, h, align, desc in w4_props:
        out.append({
            "id": f"prop_{pid}",
            "wave": 4,
            "kind": "prop",
            "target": f"assets/sprites/props/{pid}.png",
            "w": w,
            "h": h,
            "align": align,
            "prompt": PROP_STYLE_BASE + desc,
            "status": "pending",
        })
    for vid, w, h, align, desc in w4_vfx:
        out.append({
            "id": f"vfx_{vid}",
            "wave": 4,
            "kind": "prop",
            "target": f"assets/sprites/vfx/{vid}.png",
            "w": w,
            "h": h,
            "align": align,
            "prompt": PROP_STYLE_BASE + desc,
            "status": "pending",
        })
    w6_props = [
        ("mountain_peak_tall", 384, 384, "bottom", "majestic tall 2.5D Xianxia layered mountain crag peak with weathered grey-tan rocky cliffs, sunlit pine trees perched on ledges, soft misty wisps and jagged stone base"),
        ("mountain_ridge_wide", 512, 320, "bottom", "wide horizontal 2.5D mountain cliff ridge formation with stepped granite rock faces, muted olive-green shrubs along upper ridge, and clean rocky foothill edge"),
        ("citadel_main_keep", 512, 384, "bottom", "grand multi-tiered Chinese Xianxia citadel main hall palace keep with sweeping slate-blue and jade tiled roofs, weathered limestone fortress base, crimson columns and wide double doors"),
        ("fortress_watchtower", 256, 320, "bottom", "stately 2.5D fortified Chinese stone corner watchtower bastion with crenelated battlements, pale granite walls and dark teal tiled lookout pavilion roof"),
        ("forest_canopy_cluster", 384, 320, "bottom", "dense layered 2.5D forest grove cluster of tall ancient mountain pines and lush green bamboo canopies growing together as a deep woodland mass, clean natural trunk base"),
        ("stone_plinth_edge", 256, 64, "bottom", "horizontal seamless 2.5D vertical stone terrace retaining wall plinth edge made of weathered grey-beige dressed limestone blocks and light moss cracks"),
        ("calm_stone_canal_border", 256, 64, "bottom", "horizontal seamless top-down pale grey dressed stone ornamental canal coping curb border with crisp clean architectural edge"),
        ("city_wall_h", 200, 124, "bottom", "ORTHO_STRAIGHT_WALL"),
    ]
    w7_props = [
        ("bamboo_grove_cluster", 384, 320, "bottom", "organic cohesive multi-stalk 2.5D Xianxia emerald bamboo grove cluster (pure bamboo stalks, culms, young shoots and lush green bamboo foliage tapering naturally at edges into soft dark soil base — strictly NO pine trees, NO boulders, NO square patch)"),
        ("rock_outcrop_cluster", 320, 224, "bottom", "organic multi-boulder 2.5D mountain limestone rock outcrop cluster combining 3-4 asymmetrical weathered grey-tan boulders and small stones nestled tightly together with subtle olive moss along crevices, smooth natural base silhouette"),
        ("volcanic_rock_outcrop", 320, 224, "bottom", "organic multi-boulder 2.5D dark obsidian volcanic basalt rock outcrop cluster of 3-4 jagged charcoal-grey volcanic stones with faint warm ember cracks at base, strictly NO green moss, NO plants, clean crisp silhouette"),
        ("forest_undergrowth_clump", 256, 160, "bottom", "standalone horizontal cluster of muted forest-green ferns, low wild moss bushes and forest shrubbery ONLY, fully intact rounded leafy top silhouette, strictly NO tree trunks, NO wooden stumps, NO bark, NO square grass slab"),
    ]
    for pid, w, h, align, desc in w5_props:
        out.append({
            "id": f"w5_prop_{pid}",
            "wave": 5,
            "kind": "prop",
            "bright_mode": True,
            "target": f"assets/sprites/props/{pid}.png",
            "w": w,
            "h": h,
            "align": align,
            "prompt": PROP_ROOTCLEAN_STYLE_BASE + desc,
            "status": "pending",
        })
    for pid, w, h, align, desc in w6_props:
        prompt_text = (
            "Generate a single 2D/2.5D top-down RPG fortified stone city wall segment facing STRICTLY STRAIGHT HORIZONTALLY (0-degree dead-level flat bottom edge and straight flat horizontal top crenellation parallel to screen width, ABSOLUTELY NO diagonal slant, NO 30-degree isometric angle, NO zig-zag). Front-facing weathered pale grey limestone rampart wall with square crenelated battlements across the top and clean rectangular cut left/right ends so repeating it horizontally forms one continuous straight horizontal fortress wall, crisp 32-bit HD pixel art, soft daylight shading. 100% pure flat solid neon magenta (#FF00FF) background ONLY above and beside the wall, NO floor cast shadow, NO text."
            if desc == "ORTHO_STRAIGHT_WALL"
            else HERO_STRUCTURE_STYLE_BASE + desc
        )
        out.append({
            "id": f"w6_prop_{pid}",
            "wave": 6,
            "kind": "prop",
            "calm_mode": True,
            "target": f"assets/sprites/props/{pid}.png",
            "w": w,
            "h": h,
            "align": align,
            "prompt": prompt_text,
            "status": "pending",
        })
    for pid, w, h, align, desc in w7_props:
        out.append({
            "id": f"w7_prop_{pid}",
            "wave": 7,
            "kind": "prop",
            "calm_mode": True,
            "target": f"assets/sprites/props/{pid}.png",
            "w": w,
            "h": h,
            "align": align,
            "prompt": HERO_STRUCTURE_STYLE_BASE + desc,
            "status": "pending",
        })
    return out


def init_queue() -> dict[str, Any]:
    STAGING_DIR.mkdir(parents=True, exist_ok=True)
    RAW_DIR.mkdir(parents=True, exist_ok=True)
    existing_status: dict[str, dict[str, Any]] = {}
    if QUEUE_PATH.exists():
        try:
            old = json.loads(QUEUE_PATH.read_text(encoding="utf-8"))
            for j in old.get("jobs", []):
                existing_status[j["id"]] = j
        except Exception:
            pass

    jobs = _tile_specs() + _world_map_specs() + _prop_specs()
    for j in jobs:
        prev = existing_status.get(j["id"])
        if prev and prev.get("status") == "done":
            j["status"] = "done"
            if prev.get("raw"):
                j["raw"] = prev["raw"]

    data = {
        "version": 1,
        "tile_size": [256, 256],
        "waves": {
            "1": "7 Core Biome Tiles + 5 Volume Maps + 7 New Portal/Sign/Cliff Props (19 assets)",
            "2": "Remaining 35 Tiles at 256x256 seamless HD Pixel-Art (35 assets)",
            "3": "26 Upgraded Existing Props at crisp HD Pixel-Art (26 assets)",
            "4": "15 Terrain Blocking/River/Bridge/Waterfall & Weather Particle Assets (15 assets)",
            "5": "64 Bright Sunlit Redraw (42 Tiles + 6 2.5D Depth/Transition + 16 Root-Clean Props)",
            "6": "53 Calm Matte Seamless Tiles (46) + 7 Multi-Tile Hero Structures (3x3..5x6)",
            "7": "4 Organic Multi-Cell Ecological Clusters (bamboo_grove_cluster, rock_outcrop_cluster, volcanic_rock_outcrop, forest_undergrowth_clump)",
        },
        "jobs": jobs,
    }
    QUEUE_PATH.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")
    return data


def _smoothstep(edge0: float, edge1: float, x: float) -> float:
    t = max(0.0, min(1.0, (x - edge0) / max(1e-6, edge1 - edge0)))
    return t * t * (3.0 - 2.0 * t)


def make_seamless_tile(
    img: Image.Image,
    target_w: int = 256,
    target_h: int = 256,
    bright_mode: bool = False,
    horiz_only: bool = False,
    calm_mode: bool = False,
) -> Image.Image:
    """Level uneven illumination, crop Gemini corner watermark cleanly, wrap outer perimeter without center + cross, and enforce calm matte tone."""
    from PIL import ImageFilter, ImageStat
    rgb = img.convert("RGB")
    w, h = rgb.size
    # Trim top-left 88% so bottom-right Gemini sparkle watermark (around 91..99%) is completely excluded
    side = int(min(w, h) * 0.88)
    rgb = rgb.crop((0, 0, side, side))
    base = rgb.resize((target_w, target_h), Image.Resampling.LANCZOS)

    if calm_mode and not horiz_only:
        # Remove global lighting gradients so top/bottom/left/right match seamlessly with zero horizontal/vertical band
        blur_bg = base.filter(ImageFilter.GaussianBlur(radius=42))
        st_m = ImageStat.Stat(base).mean
        b_px = base.load()
        g_px = blur_bg.load()
        lvl = Image.new("RGB", (target_w, target_h))
        l_px = lvl.load()
        m0, m1, m2 = st_m[0], st_m[1], st_m[2]
        for yy in range(target_h):
            for xx in range(target_w):
                r, g, b = b_px[xx, yy]
                br, bg, bb = g_px[xx, yy]
                nr = int(max(0, min(255, round(r - br + m0))))
                ng = int(max(0, min(255, round(g - bg + m1))))
                nb = int(max(0, min(255, round(b - bb + m2))))
                l_px[xx, yy] = (nr, ng, nb)
        base = lvl

    rolled = ImageChops.offset(base, target_w // 2, 0 if horiz_only else (target_h // 2))
    half_w = target_w * 0.5
    half_h = target_h * 0.5
    mask_vals: list[int] = []
    for y in range(target_h):
        v = 0.0 if horiz_only else (abs(y - half_h) / half_h)
        for x in range(target_w):
            u = abs(x - half_w) / half_w
            # d = 0 at untouched center (zero + smear!), d = 1 at outer border (samples 100% seamless rolled interior)
            d = u if horiz_only else max(u, v)
            w_orig = 1.0 - _smoothstep(0.46, 0.96, d)
            mask_vals.append(int(round(w_orig * 255.0)))
    mask_img = Image.new("L", (target_w, target_h))
    mask_img.putdata(mask_vals)

    out_img = Image.composite(base, rolled, mask_img)
    if calm_mode:
        st = ImageStat.Stat(out_img)
        cur_std = sum(st.stddev) / 3.0
        if cur_std > 22.0:
            c_factor = max(0.70, min(0.96, 21.0 / max(cur_std, 1.0)))
            out_img = ImageEnhance.Contrast(out_img).enhance(c_factor)
        out_img = ImageEnhance.Color(out_img).enhance(0.94)
        lut = [int(round(54 + (v / 255.0) ** 0.94 * 184)) for v in range(256)]
        out_img = out_img.point(lut * 3)
    elif bright_mode:
        out_img = ImageEnhance.Contrast(out_img).enhance(1.06)
        out_img = ImageEnhance.Brightness(out_img).enhance(1.08)
        out_img = ImageEnhance.Color(out_img).enhance(1.08)
    else:
        out_img = ImageEnhance.Contrast(out_img).enhance(1.12)
        out_img = ImageEnhance.Brightness(out_img).enhance(0.90)
    return out_img.convert("RGBA")


def key_magenta_prop(img: Image.Image, target_w: int, target_h: int, align: str = "bottom") -> Image.Image:
    """Remove solid magenta backdrop, de-fringe purple edges, crop tight, and fit to target_w x target_h."""
    rgba = img.convert("RGBA")
    w, h = rgba.size
    px = rgba.load()

    # Sample 4 corners safely
    corners = [
        px[min(4, w - 1), min(4, h - 1)][:3],
        px[max(0, w - 5), min(4, h - 1)][:3],
        px[min(4, w - 1), max(0, h - 5)][:3],
        px[max(0, w - 5), max(0, h - 5)][:3],
    ]
    rs = sorted(c[0] for c in corners)
    gs = sorted(c[1] for c in corners)
    bs = sorted(c[2] for c in corners)
    bg_r, bg_g, bg_b = rs[1], gs[1], bs[1]
    is_magenta_bg = (bg_r > 170 and bg_b > 170 and bg_g < 110)

    out_pixels: list[tuple[int, int, int, int]] = []
    if is_magenta_bg:
        for r, g, b, a in rgba.getdata():
            md2 = (r - 255) * (r - 255) + g * g + (b - 255) * (b - 255)
            pink_excess = (r + b) * 0.5 - g
            if md2 < 115 * 115 or (r > 135 and b > 135 and pink_excess > 68.0):
                out_pixels.append((0, 0, 0, 0))
            elif r > 110 and b > 110 and pink_excess > 38.0:
                nr = min(r, g + 24)
                nb = min(b, g + 24)
                out_pixels.append((nr, g, nb, int(a * 0.65)))
            else:
                out_pixels.append((r, g, b, a))
    else:
        for r, g, b, a in rgba.getdata():
            d2 = (r - bg_r) ** 2 + (g - bg_g) ** 2 + (b - bg_b) ** 2
            if d2 < 38 * 38:
                out_pixels.append((0, 0, 0, 0))
            else:
                out_pixels.append((r, g, b, a))

    clean = Image.new("RGBA", (w, h))
    clean.putdata(out_pixels)
    # Clear isolated bottom-right watermark badge (x > 89% and y > 89% if separated by transparent margin)
    clean_px = clean.load()
    wm_x0 = int(w * 0.89)
    wm_y0 = int(h * 0.89)
    for yy in range(wm_y0, h):
        for xx in range(wm_x0, w):
            clean_px[xx, yy] = (0, 0, 0, 0)
    bbox = clean.split()[3].point(lambda v: 255 if v > 20 else 0).getbbox()
    if bbox is None:
        return Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    cropped = clean.crop(bbox)

    cw, ch = cropped.size
    pad_w = max(8, target_w - 6)
    pad_h = max(8, target_h - 6)
    sc = min(pad_w / cw, pad_h / ch)
    nw = max(1, int(round(cw * sc)))
    nh = max(1, int(round(ch * sc)))
    resized = cropped.resize((nw, nh), Image.Resampling.LANCZOS)

    canvas = Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    ox = (target_w - nw) // 2
    oy = 2 if align == "top" else ((target_h - nh - 2) if align == "bottom" else ((target_h - nh) // 2))
    canvas.paste(resized, (ox, max(0, oy)), resized)
    return canvas


def process_world_map(img: Image.Image, target_w: int = 960, target_h: int = 540) -> Image.Image:
    """Cover-fit 16:9 world map painting, trim corner watermark margin, and add dark vignette edges."""
    rgb = img.convert("RGB")
    w, h = rgb.size
    # Trim bottom 8% and right 8% edge lightly so corner sparkle stays completely off-frame
    rgb = rgb.crop((0, 0, int(w * 0.92), int(h * 0.92)))
    w, h = rgb.size
    target_asp = target_w / target_h
    cur_asp = w / h
    if cur_asp > target_asp:
        new_w = int(round(h * target_asp))
        left = (w - new_w) // 2
        rgb = rgb.crop((left, 0, left + new_w, h))
    else:
        new_h = int(round(w / target_asp))
        top = (h - new_h) // 2
        rgb = rgb.crop((0, top, w, top + new_h))
    out = rgb.resize((target_w, target_h), Image.Resampling.LANCZOS)

    vig_vals: list[int] = []
    for y in range(target_h):
        ny = (y / target_h - 0.5) * 2.0
        for x in range(target_w):
            nx = (x / target_w - 0.5) * 2.0
            rad = math.sqrt(nx * nx * 0.85 + ny * ny)
            fade = max(0.0, min(1.0, (rad - 0.65) / 0.65)) * 0.42
            vig_vals.append(int(round(fade * 255.0)))
    vig_alpha = Image.new("L", (target_w, target_h))
    vig_alpha.putdata(vig_vals)
    dark_overlay = Image.new("RGBA", (target_w, target_h), (4, 6, 12, 255))
    dark_overlay.putalpha(vig_alpha)
    return Image.alpha_composite(out.convert("RGBA"), dark_overlay)


def process_job(job_id: str, raw_path: Path) -> bool:
    data = json.loads(QUEUE_PATH.read_text(encoding="utf-8")) if QUEUE_PATH.exists() else init_queue()
    job = next((j for j in data["jobs"] if j["id"] == job_id), None)
    if job is None:
        print(f"[ProcessMapArt] Unknown job_id: {job_id}", file=sys.stderr)
        return False
    if not raw_path.exists():
        print(f"[ProcessMapArt] Missing raw image: {raw_path}", file=sys.stderr)
        return False

    img = Image.open(raw_path)
    kind = job["kind"]
    tw, th = int(job["w"]), int(job["h"])
    out_path = ROOT / job["target"]
    out_path.parent.mkdir(parents=True, exist_ok=True)

    if kind == "tile":
        out = make_seamless_tile(
            img,
            tw,
            th,
            bool(job.get("bright_mode", False)),
            bool(job.get("horiz_only", False)),
            bool(job.get("calm_mode", False)),
        )
    elif kind == "prop":
        out = key_magenta_prop(img, tw, th, job.get("align", "bottom"))
    elif kind == "world_map":
        out = process_world_map(img, tw, th)
    else:
        print(f"[ProcessMapArt] Unknown kind: {kind}", file=sys.stderr)
        return False

    out.save(out_path, format="PNG")
    job["status"] = "done"
    job["raw"] = str(raw_path)
    QUEUE_PATH.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"[ProcessMapArt] OK {job_id} -> {job['target']} ({out.size[0]}x{out.size[1]})")
    return True


def verify_all() -> int:
    data = json.loads(QUEUE_PATH.read_text(encoding="utf-8")) if QUEUE_PATH.exists() else init_queue()
    bad = 0
    done = 0
    for j in data["jobs"]:
        p = ROOT / j["target"]
        if j["status"] == "done":
            done += 1
        if p.exists():
            im = Image.open(p)
            if j["kind"] == "tile" and j["status"] == "done" and im.size != (j["w"], j["h"]):
                print(f"[VERIFY FAIL] {j['id']} size {im.size} != {(j['w'], j['h'])}")
                bad += 1
            elif im.size[0] <= 0 or im.size[1] <= 0:
                print(f"[VERIFY FAIL] {j['id']} empty")
                bad += 1
    print(f"[Verify] Jobs total={len(data['jobs'])} | queue_done={done} | bad={bad}")
    return 1 if bad else 0


def print_status(wave: int | None = None) -> None:
    data = json.loads(QUEUE_PATH.read_text(encoding="utf-8")) if QUEUE_PATH.exists() else init_queue()
    jobs = [j for j in data["jobs"] if wave is None or int(j["wave"]) == wave]
    done = sum(1 for j in jobs if j["status"] == "done")
    print(f"Queue Status ({'All Waves' if wave is None else f'Wave {wave}'}): {done}/{len(jobs)} done")
    for wv in sorted({int(j["wave"]) for j in jobs}):
        sub = [j for j in jobs if int(j["wave"]) == wv]
        sdone = sum(1 for j in sub if j["status"] == "done")
        print(f"  Wave {wv}: {sdone}/{len(sub)} ({data['waves'].get(str(wv), '')})")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--init-queue", action="store_true")
    ap.add_argument("--status", action="store_true")
    ap.add_argument("--wave", type=int, default=None)
    ap.add_argument("--verify-only", action="store_true")
    ap.add_argument("--process", nargs=2, metavar=("JOB_ID", "RAW_PATH"))
    args = ap.parse_args()

    if args.init_queue:
        data = init_queue()
        print(f"[ProcessMapArt] Initialized {len(data['jobs'])} jobs -> {QUEUE_PATH}")
        print_status()
        return 0
    if args.verify_only:
        return verify_all()
    if args.process:
        ok = process_job(args.process[0], Path(args.process[1]))
        return 0 if ok else 2
    print_status(args.wave)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
