# Task: player-facing text audit (no patch)

Find every string the player can see that reads like a rules document rather than a game line.
The game speaks English only: words stand plainly in the code and the content.
No patch: RC_NOTES only, status: ok.

List `- <path>:<line> RULESY "<text>" -> <rewrite under 6 words, imperative or
noun phrase, in the game's voice: terse, capitalised cyberpunk labels (JACK IN, BREACHED,
HOLDS)>`, and `- <path>:<line> TOO_LONG <n> chars for a <label|toast|tooltip>` when a label is over 18
characters or a toast over 60.
End with `- COUNT: <n>`. `- none` when clean.
