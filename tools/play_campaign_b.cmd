@echo off
rem G3 playtest launcher (S8d): opens Campaign B (scenes/b/b_game.tscn) in a window without touching project.godot.
rem Double-click it, or run it from a terminal. Godot 4.7 must be on PATH. See docs/handoff/G3_PLAYTEST.md.
godot --path "%~dp0.." res://scenes/b/b_game.tscn %*
