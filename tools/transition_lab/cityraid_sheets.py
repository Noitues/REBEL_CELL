"""Draws the board sheets of the group "cityraid" from the lab's stills: cityraid_sheets.py <folder of stills> [sheet ...].
Panels and marks as in board_sheet.py."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import board_sheet as m  # noqa: E402

Y, C, R, W = m.Y, m.C, m.R, m.W
m.KEY = "white dashed ring = the eye    arrows = motion    (drawn over stills of tools/transition_lab/cityraid_joined; F2: cityraid_lab)"

SHEETS = {
    "F1_raid_at_hand": ("F1 THE RAID IS AT HAND, 3.0 s, later 1.6", 3, [
        ("F1_0.0", None, "1 THE LINE FILLS", "0.0-0.3", "Their dashes are known since the run was picked. Heat runs into the raid's mark.", [("eye", 616, 32, 60)]),
        ("F1_0.4", None, "2 IT IS REACHED", "0.3-0.6", "One knock at the mark. Lamps out, city down a step, the wanted quarter stays lit.", [("eye", 616, 32, 75), ("arrow", 604, 100, 520, 600, R)]),
        ("F1_1.1", None, "3 NOW IT IS REAL", "0.75-1.35", "The dashes fill in, from them to us.", [("eye", 590, 630, 60), ("arrow", 500, 690, 640, 668, R)]),
        ("F1_1.5", None, "4 THIS PLACE", "1.35-1.55", "The crosshair closes on the site; it gets its name.", [("eye", 692, 610, 85)]),
        ("F1_2.2", None, "5 THEIR ORDER", "1.7-2.2", "It lands where it will lie in the raid, and never moves again. Stamp last.", [("eye", 100, 190, 130), ("arrow", 600, 560, 230, 300, W)]),
        ("F1_3.0", None, "6 YOUR MOVE", "2.5, waits", "The verb hangs where JACK IN hung. Panels and market still open.", [("eye", 1140, 670, 110)]),
    ]),
    "F2_city_to_posts": ("F2 TO THE POSTS: THE TILT, 1.5 s, every raid", 3, [
        ("F2_0.0", None, "1 PRESS", "0.0", "Verb peels, photos drop into their coins, the Heat line lifts.", [("eye", 692, 610, 85), ("arrow", 760, 110, 760, 30, W)]),
        ("F2_0.3", None, "2 THE CITY TIPS", "0.0-1.1", "Under way in the first frame. The raided site goes straight up the picture.", [("eye", 706, 520, 85), ("arrow", 840, 610, 850, 430, W)]),
        ("F2_0.5", None, "3 ITS LIGHT GOES ON", "0.05-0.85", "From the site outwards, block by block: masses sink, houses rise, the plan's streets go on.", [("eye", 712, 450, 95), ("arrow", 800, 400, 930, 330, C), ("arrow", 620, 400, 500, 330, C)]),
        ("F2_0.75", None, "4 THE LINE FINDS THE STREETS", "0.1-0.9", "The one stroke of the city lies down into the streets they will really walk.", [("eye", 640, 470, 120)]),
        ("F2_1.5", None, "5 THE TABLE", "1.1-1.5", "Still. Same site, streets, line and order. The masses have become houses.", [("eye", 724, 285, 85)]),
        ("today_0.0", None, "TODAY: WHERE IT STARTS", "for comparison", "The raid's own middle, 1.5 x wide: the city jumps, the far side has no houses.", []),
    ]),
    "F6_raid_over": ("F6 RAID OVER: BACK TO THE CITY, 2.9 s with everything, 1.1 with nothing", 4, [
        ("F6_0.0", None, "1 ONE MARK IS LEFT", "0.0", "Last frame of leave_board. The red cross.", [("eye", 724, 285, 85)]),
        ("F6_0.3", None, "2 THE TILT BACK", "0.0-0.65", "Down beside the site. The plan fades, houses sink, masses rise.", [("eye", 688, 330, 85)]),
        ("F6_0.65", None, "3 BESIDE IT", "0.65", "Still. It is ours for one last moment.", [("eye", 660, 390, 95)]),
        ("F6_1.0", None, "4 IT GOES DARK", "0.7-1.25", "FOUND: it dies back street by street, the outer ones first; who was taken goes out with it.", [("eye", 660, 390, 95)]),
        ("F6_1.6", None, "5 THE DRAW-BACK", "1.25-2.1", "A hole in our lights. The HQ's bars break on the way, if it lost any.", [("eye", 675, 490, 85), ("arrow", 620, 420, 520, 230, W)]),
        ("F6_2.2", None, "6 THEY COME HOME", "2.1-2.8", "Padlocks off. Whoever is left walks back into the hand; who was taken lies there crossed.", [("eye", 330, 610, 110), ("arrow", 640, 480, 420, 600, W)]),
        ("F6_2.9", None, "7 YOUR MOVE", "2.9", "Lamps on. The lost site has one too: it can be tried again.", [("eye", 250, 645, 120)]),
        ("F6b_1.6", None, "ALL BURNED", "the other way", "No cross: fire glows on inside our yellow loop. At the end everybody is home, the HQ whole.", [("eye", 662, 480, 95)]),
    ]),
    "F7_straight_to_raid": ("F7 STRAIGHT FROM THE RUN INTO THE RAID AT HAND, 4.1 s, later 2.2", 3, [
        ("F7_0.0", None, "1 BACK FROM THE RUN", "0.0", "E1 lands at REST. Their dashes are still there: we were warned.", [("eye", 675, 130, 85)]),
        ("F7_0.6", None, "2 WHAT THE RUN WON", "0.35-0.85", "Near it for a moment: its lights go on. New lamps and levels wait until the raid is over.", [("eye", 660, 390, 120)]),
        ("F7_1.1", None, "3 IT IS OURS", "0.85-1.1", "All of it, and who took it is locked there. A press skips to the end.", [("eye", 660, 390, 120)]),
        ("F7_1.5", None, "4 WHAT IT COST", "1.1-1.5", "Back to the whole city; the run's Heat runs into the mark. From here on it is F1.", [("eye", 630, 36, 75)]),
        ("F7_2.6", None, "5 AND WHO COMES", "1.85-2.65", "Dashes fill, crosshair, name.", [("eye", 600, 620, 110)]),
        ("F7_4.1", None, "6 YOUR MOVE", "3.6, waits", "The same picture as at the end of F1.", [("eye", 1140, 650, 110)]),
    ]),
}

src = Path(sys.argv[1])
for name in sys.argv[2:] or SHEETS:
    title, cols, panels = SHEETS[name]
    m.sheet(src, name, title, cols, panels)
