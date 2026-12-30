"""Draws the board sheets of the group "cityraid" from the lab's stills: cityraid_sheets.py <folder of stills> [sheet ...].
Panels and marks as in tools/city_view_lab/make_sheets.py."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "city_view_lab"))
import make_sheets as m  # noqa: E402

Y, C, R, W = m.Y, m.C, m.R, m.W
m.KEY = "white dashed ring = the eye    arrows = motion    (drawn over stills of tools/transition_lab/cityraid_lab)"

SHEETS = {
    "F1_raid_at_hand": ("F1 THE RAID IS AT HAND, 3.0 s, later 1.6", 3, [
        ("F1_0.0", None, "1 THE LINE FILLS", "0.0-0.3", "Their dashes are known since the run was picked. Heat runs into the raid's mark.", [("eye", 616, 32, 60)]),
        ("F1_0.4", None, "2 IT IS REACHED", "0.3-0.6", "One knock at the mark. Lamps out, city down a step, room for their start.", [("eye", 616, 32, 75), ("arrow", 604, 100, 520, 600, R)]),
        ("F1_1.1", None, "3 NOW IT IS REAL", "0.75-1.35", "The dashes fill in, from them to us.", [("eye", 590, 630, 60), ("arrow", 500, 690, 640, 668, R)]),
        ("F1_1.5", None, "4 THIS PLACE", "1.35-1.55", "The crosshair closes on the site; it gets its name.", [("eye", 692, 610, 85)]),
        ("F1_2.2", None, "5 THEIR ORDER", "1.7-2.2", "It lands where it will lie in the raid, and never moves again. Stamp last.", [("eye", 100, 190, 130), ("arrow", 600, 560, 230, 300, W)]),
        ("F1_3.0", None, "6 YOUR MOVE", "2.5, waits", "The verb hangs where JACK IN hung. Panels and market still open.", [("eye", 1140, 670, 110)]),
    ]),
    "F2_city_to_posts": ("F2 TO THE POSTS: THE TILT, 1.5 s, every raid", 3, [
        ("F2_0.0", None, "1 PRESS", "0.0", "Verb peels, photos drop into their coins, the Heat line lifts.", [("eye", 692, 610, 85), ("arrow", 760, 110, 760, 30, W)]),
        ("F2_0.3", None, "2 THE CITY TIPS", "0.0-1.1", "Under way in the first frame. The raided site goes straight up the picture.", [("eye", 706, 520, 85), ("arrow", 840, 610, 850, 430, W)]),
        ("F2_0.5", None, "3 ITS LIGHT GOES ON", "0.1-0.95", "From the site outwards, block by block: masses sink, houses rise, the plan's streets go on.", [("eye", 712, 450, 95), ("arrow", 800, 400, 930, 330, C), ("arrow", 620, 400, 500, 330, C)]),
        ("F2_0.75", None, "4 THE LINE FINDS THE STREETS", "0.1-0.9", "The one stroke of the city lies down into the streets they will really walk.", [("eye", 640, 470, 120)]),
        ("F2_1.5", None, "5 THE TABLE", "1.1-1.5", "Still. Same site, streets, line and order. The masses have become houses.", [("eye", 724, 285, 85)]),
        ("today_0.0", None, "TODAY: WHERE IT STARTS", "for comparison", "The raid's own middle, 1.5 x wide: the city jumps, the far side has no houses.", []),
    ]),
    "F6_raid_over": ("F6 RAID OVER: BACK TO THE CITY, 3.4 s with everything, 1.1 with nothing", 4, [
        ("F6_0.0", None, "1 ONE MARK IS LEFT", "0.0", "Last frame of leave_board. The red cross.", [("eye", 724, 285, 85)]),
        ("F6_0.5", None, "2 THE TILT BACK", "0.0-1.1", "F2 backwards. Houses sink, masses rise, our lights come home.", [("eye", 706, 420, 85), ("arrow", 330, 260, 480, 380, C), ("arrow", 1060, 260, 900, 380, C)]),
        ("F6_1.1", None, "3 HOME", "1.1", "REST of the new ground. Still, from here on.", [("eye", 704, 670, 85)]),
        ("F6_1.45", None, "4 IT GOES DARK", "1.2-1.7", "FOUND: the quarter loses its power; who was taken goes out with it.", [("eye", 704, 660, 95)]),
        ("F6_2.0", None, "5 THE HQ PAID", "1.75-2.05", "Its bars break, one after the other. Only if it lost any.", [("eye", 578, 470, 70), ("arrow", 700, 620, 600, 510, W)]),
        ("F6_2.45", None, "6 THEY COME HOME", "2.1-2.7", "Padlocks off. Whoever is left walks back into the hand.", [("eye", 330, 610, 110), ("arrow", 640, 480, 420, 600, W)]),
        ("F6_3.4", None, "7 YOUR MOVE", "2.7-3.4", "Lamps on. The lost site has one too: it can be tried again.", [("eye", 250, 645, 120)]),
        ("F6b_3.0", None, "ALL BURNED", "the other end", "No cross: fire that still glows, our yellow loop, everybody home, HQ whole.", [("eye", 704, 660, 95)]),
    ]),
    "F7_straight_to_raid": ("F7 STRAIGHT FROM THE RUN INTO THE RAID AT HAND, 3.6 s, later 2.2", 3, [
        ("F7_0.0", None, "1 BACK FROM THE RUN", "0.0", "E1 lands at REST. Their dashes are still there: we were warned.", [("eye", 705, 105, 75)]),
        ("F7_0.4", None, "2 WHAT THE RUN WON", "0.15-0.55", "Only that: the site's lights. New lamps and levels wait until the raid is over.", [("eye", 705, 105, 95)]),
        ("F7_0.8", None, "3 WHAT IT COST", "0.6-0.9", "Its Heat runs into the mark. From here on it is F1.", [("eye", 616, 32, 75), ("arrow", 790, 130, 660, 60, W)]),
        ("F7_1.7", None, "4 AND WHO COMES", "1.35-2.15", "Dashes fill, crosshair, name.", [("eye", 640, 620, 95)]),
        ("F7_3.6", None, "5 YOUR MOVE", "3.1, waits", "The same picture as at the end of F1.", [("eye", 1140, 670, 110)]),
    ]),
}

src = Path(sys.argv[1])
for name in sys.argv[2:] or SHEETS:
    title, cols, panels = SHEETS[name]
    m.sheet(src, name, title, cols, panels)
