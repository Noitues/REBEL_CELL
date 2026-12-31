# How fast does the game run on your computer?

One command, nothing to press. First Godot reads in the files that are new (the first time this can take ten minutes or more), then the game plays by
itself for about five minutes and four pictures are watched for a minute each: the **city**, a **street**, a **fight** and the **raid board**.

Close the game, the Godot editor and other heavy programs. Open a terminal in the project's folder (the one with `project.godot`) and give this one line:

    python tools/card_minute.py

(If it cannot find Godot: `python tools/card_minute.py --godot "C:/path/to/Godot.exe"`.) It makes no sound.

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
