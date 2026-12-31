---
name: rc-designer-questions
description: Ask the REBEL_CELL designer for decisions or feedback (decision sheets, rulings, open questions, review requests, morning reports). Use whenever a turn ends with questions for the designer or presents options, renders or a review.
---

# Asking the designer

The designer answered 44 times "I don't understand…" ("Need more information: 8, 11, 14, 21, 22, 23, 26, 35";
"I dont understand what the site marker icons even are"), and twice had to revert a change because feedback was taken
literally without a target state. They reply fastest to numbered sheets with defaults ("1A 2A 3A", "D1… D10").

## Every question
1. **What it is**, in plain words. Never an internal id alone (`BOSS_PHASE_EARLY` means nothing; say what the player sees).
2. **Where the player meets it** (screen, moment).
3. **A picture** if it is visual: a crop or a side-by-side, with the path.
4. **Options A / B / C**, each one line, and **your default** with one line why.
5. What happens if they do not answer (you take the default on <date>).

## A sheet
- At most 7 questions, numbered, the most consequential first. More than 7: split by area into separate sheets.
- One area per sheet (combat, raid, city, look); never mix design and process questions.
- End with the one-line answer format: `1A 2C 3 default 4: <free text>`.

## When you receive feedback
- Restate each numbered item as "target state + what NOT to do" before building, when it is about the look
  ("lighten the city": which surfaces, how much, compared to which plate?). Ask only if two readings remain.
- Log every ruling in `docs/DECISIONS.md` the same turn, with the designer's words.

## Reviews
Show renders as one contact sheet per question (ref | current | proposal), labelled, not a stream of single files.
