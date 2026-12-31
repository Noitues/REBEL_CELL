# How fast does the game run on your computer?

One command, about five minutes, nothing to press. It plays the game by itself and watches four pictures for a minute each: the **city**, a **street**, a
**fight** and the **raid board**.

Close the game and other heavy programs. Open a terminal in the project's folder and give this one line:

    python tools/run_windowed.py --allow-main-checkout --timeout 900 --log card_minute.log -- --resolution 1920x1080 res://tools/transition_lab/card_minute.tscn

(If it cannot find `godot`: add `--godot "C:/path/to/Godot.exe"` before `--timeout`.) It makes no sound.

Then **`card_minute.txt`** lies in the project's folder. That is the file to send. It names the graphics card, the processor and the system, and nothing else
about you or the computer.

## Reading it

| column | what it says |
|---|---|
| a second | pictures a second, on the whole. 60 is smooth, under 30 is not |
| usual | milliseconds for one picture; half are faster. 16.6 is 60 a second |
| slow | one picture in a hundred is slower than this |
| longest | the slowest single picture |
| jerks | how many took over 33 ms: these the eye can see |
| card, 3D | how much of it the graphics card needs for the 3D picture |
| draws, video MB | how many things are drawn, how much memory of the card is used |

If a row is slow, try the same with `-- --edges=2x` or `-- --edges=2x --picture=70` at the end of the line: the same choices as in Options, Display.

The four pictures stand still, apart from what moves in them by itself. How the **flights** between them run is measured by the longer command in `WORLD_COST.md`.
