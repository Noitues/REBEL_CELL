"""Unit tests for the playtest tooling's rules (slice T1): gate profiles, escalation, accounting, parity pairing.

    python tools/playtest/test_playtest_tools.py

No API calls, no game: dry runs and pure functions only. Run by tests/unit/test_playtest_tools.gd.
"""

from __future__ import annotations

import argparse
import json
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import games  # noqa: E402
import gate  # noqa: E402
import harness  # noqa: E402
import parity  # noqa: E402
import roll_testers  # noqa: E402
import run_batch  # noqa: E402


def args(**kw) -> argparse.Namespace:
    d = dict(at="route:to_netrun", llm_sweep=False, state_budget=12.0, combat_escalation=False, audit_all=False)
    d.update(kw)
    return argparse.Namespace(**d)


def tiers(plan: dict) -> dict[str, int]:
    out: dict[str, int] = {}
    for r in plan["testers"]:
        out[r["tier"]] = out.get(r["tier"], 0) + 1
    return out


class GateProfiles(unittest.TestCase):
    def test_testers_per_profile(self) -> None:
        want = {
            "flow": {"novice": 2, "intermediate": 1},
            "combat": {"novice": 2, "intermediate": 2},
            "access": {"novice": 1, "intermediate": 1},
            "city": {"novice": 3, "intermediate": 1},
            "balance": {"expert": 1},
            "milestone": {"novice": 2, "intermediate": 2, "expert": 1},
        }
        self.assertEqual(sorted(want), sorted(gate.PROFILES))
        for name, w in want.items():
            self.assertEqual(tiers(gate.make_plan(name, args())), w, name)

    def test_no_expert_at_ordinary_gates_and_no_motion_anywhere(self) -> None:
        for name in gate.PROFILES:
            plan = gate.make_plan(name, args())
            for r in plan["testers"]:
                self.assertNotEqual(r["kind"], "motion", name)
                self.assertNotEqual(r["focus"], "animation_feel", name)
                if name in ("flow", "combat", "access", "city"):
                    self.assertNotEqual(r["tier"], "expert", name)

    def test_starts(self) -> None:
        city = gate.make_plan("city", args())
        novices = [r for r in city["testers"] if r["tier"] == "novice"]
        self.assertTrue(all(r["start"] == "title" for r in novices))
        flow = gate.make_plan("flow", args(at="title"))
        self.assertTrue(all(r["start"] == "title" for r in flow["testers"]))
        flow = gate.make_plan("flow", args())
        self.assertTrue(all(r["start"] == "route " + games.route_name("to_netrun", games.DEFAULT_GAME) for r in flow["testers"]))  # dry run: the default game's name; no b_ route is recorded, a real run falls back to the title
        bal = gate.make_plan("balance", args())
        self.assertEqual(bal["testers"][0]["start"], "route " + games.route_name("to_netrun", games.DEFAULT_GAME))  # S10: no v2 save library, a save: start plays the netrun route

    def test_caps_and_budget(self) -> None:
        for name in gate.PROFILES:
            plan = gate.make_plan(name, args())
            self.assertAlmostEqual(plan["caps_total"], sum(r["cap"] for r in plan["testers"]), places=2)
            self.assertGreaterEqual(plan["screen_budget"], plan["caps_total"])  # every tester's cap fits
        self.assertEqual(gate.make_plan("balance", args())["testers"][0]["minutes"], 30)

    def test_llm_sweep_is_opt_in_in_every_profile(self) -> None:
        for name, prof in gate.PROFILES.items():
            off = gate.make_plan(name, args(llm_sweep=False))["state_runs"]
            on = gate.make_plan(name, args(llm_sweep=True))["state_runs"]
            if prof["state"] == "none" or not (gate.TOOLS / "state_agent.py").exists():  # S10: no state agent on game-v2
                self.assertEqual((off, on), ([], []), name)
            else:
                self.assertEqual(off, ["heuristic"], name)
                self.assertEqual(on, ["heuristic", "llm"], name)
        flow_h = gate.make_plan("flow", args(llm_sweep=False))
        self.assertEqual(flow_h["state_est"].get("heuristic", 0.0), 0.0)
        self.assertNotIn("llm", flow_h["state_est"])
        self.assertLess(flow_h["est_typical"], 4.0)
        milestone = gate.make_plan("milestone", args(llm_sweep=False))
        self.assertEqual(milestone["state_runs"], [] if not (gate.TOOLS / "state_agent.py").exists() else ["heuristic"])
        self.assertEqual(milestone["state_cap"].get("llm", 0.0), 0.0)

    def test_dry_run_prints_without_running(self) -> None:
        text = gate.print_plan(gate.make_plan("combat", args()))
        self.assertNotIn("keyboard_only", text, "GA1: testers play through game moves, no keyboard persona")
        self.assertIn("Estimated spend", text)

    def test_llm_sweep_flag_exists_and_default_profile_is_milestone(self) -> None:
        self.assertEqual(gate.DEFAULT_PROFILE, "milestone")
        src = (Path(gate.__file__)).read_text(encoding="utf-8")
        self.assertIn('"--llm-sweep", action="store_true"', src)
        self.assertNotIn("--state-mode", src)

    def test_access_profile_pins_focus_and_keyboard_persona(self) -> None:
        roster = json.loads(roll_testers.ROSTER.read_text(encoding="utf-8"))
        plan = roll_testers.parse_mix(gate.PROFILES["access"]["mix"], roster)
        self.assertEqual(plan, [("novice", "", "readability_accessibility"),
                                ("intermediate", "", "readability_accessibility")])


class Escalation(unittest.TestCase):
    def d(self, kind: str, esc: bool = False) -> dict:
        return {"kind": kind, "escalate": esc}

    def test_combat_turn_start_does_not_escalate_by_default(self) -> None:
        self.assertFalse(harness.should_escalate(self.d("combat_turn_start"), True, False, False))
        self.assertFalse(harness.should_escalate(self.d("combat_turn_start", True), True, False, False))
        self.assertFalse(harness.should_escalate(self.d("combat_mid_turn", True), True, False, False))

    def test_non_combat_decisions_and_flags_escalate(self) -> None:
        for kind in ("reward_choice", "shop", "map_choice", "event_choice", "raid_setup", "hq_or_city"):
            self.assertTrue(harness.should_escalate(self.d(kind), True, False, False), kind)
        self.assertFalse(harness.should_escalate(self.d("reward_choice"), False, False, False))  # not a fresh screen
        self.assertTrue(harness.should_escalate(self.d("menu", True), False, False, False))  # the actor asked
        self.assertFalse(harness.should_escalate(self.d("menu"), True, False, False))

    def test_watchdog_always_escalates_and_flag_restores_combat(self) -> None:
        self.assertTrue(harness.should_escalate(self.d("combat_turn_start"), False, True, False))
        self.assertTrue(harness.should_escalate(self.d("combat_turn_start"), True, False, True))
        self.assertTrue(harness.should_escalate(self.d("combat_mid_turn", True), False, False, True))

    def test_rules_text_drops_the_combat_escalation_hint(self) -> None:
        self.assertIn(harness.COMBAT_ESCALATION_LINE, harness.RULES)
        self.assertNotIn(harness.COMBAT_ESCALATION_LINE, harness.RULES.replace(harness.COMBAT_ESCALATION_LINE, ""))


class Accounting(unittest.TestCase):
    def test_judge_cost_counted_once(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            old = run_batch.SESSIONS
            run_batch.SESSIONS = Path(tmp)
            try:
                for name, usd in (("a", 1.0), ("b", 2.5), ("judge", 0.75)):
                    (Path(tmp) / "PB-T" / name).mkdir(parents=True)
                    (Path(tmp) / "PB-T" / name / "cost.json").write_text(json.dumps({"usd": usd}))
                self.assertAlmostEqual(run_batch.spent("PB-T"), 3.5)
                self.assertAlmostEqual(run_batch.judge_spent("PB-T"), 0.75)
                self.assertAlmostEqual(run_batch.batch_total("PB-T"), 4.25)
            finally:
                run_batch.SESSIONS = old


class ParityPairing(unittest.TestCase):
    def truth(self, replay: str, n: int) -> list[dict]:
        return [{"replay": replay, "turn": t} for t in range(1, n + 1)]

    def steps(self, fights: list[int], end_ms: list[int] | None = None, header: bool = True) -> list[dict]:
        rows, k = [], 0
        for f, turns in enumerate(fights):
            for t in range(1, turns + 1):
                rows.append({"kind": "combat_turn_start", "shot": "s%d.png" % k, "turn": t if header else 0, "sends": False,
                             "epoch_ms": (end_ms[f] - 1000) if end_ms else 0})
                rows.append({"kind": "combat_mid_turn", "shot": "m%d.png" % k, "turn": t if header else 0, "sends": True,
                             "epoch_ms": (end_ms[f] - 500) if end_ms else 0})
                k += 1
            rows.append({"kind": "combat_result", "shot": "r%d.png" % f, "turn": 0, "sends": False,
                         "epoch_ms": end_ms[f] if end_ms else 0})
        return rows

    def test_pairs_by_order_when_times_and_headers_are_useless(self) -> None:
        by = {"replay_100_1.json": self.truth("replay_100_1.json", 3), "replay_200_2.json": self.truth("replay_200_2.json", 2)}
        pairs, unpaired = parity.pair_turns(by, self.steps([3, 2], header=False))
        self.assertEqual(len(pairs), 5)
        self.assertEqual(unpaired, 0)
        self.assertEqual(pairs[0]["shot"], "s0.png")

    def test_extra_earlier_step_fight_falls_off_the_front(self) -> None:
        by = {"replay_100_1.json": self.truth("replay_100_1.json", 2)}
        pairs, _ = parity.pair_turns(by, self.steps([4, 2], header=False))
        self.assertEqual([p["shot"] for p in pairs], ["s4.png", "s5.png"])

    def test_end_time_picks_the_fight(self) -> None:
        by = {"replay_5000_1.json": self.truth("replay_5000_1.json", 2)}
        pairs, _ = parity.pair_turns(by, self.steps([2, 2], end_ms=[5000, 90000]))
        self.assertEqual([p["shot"] for p in pairs], ["s0.png", "s1.png"])

    def test_turn_header_pairs_when_counts_differ(self) -> None:
        by = {"replay_100_1.json": self.truth("replay_100_1.json", 3)}
        steps = [r for r in self.steps([3]) if not (r["shot"] == "s1.png")]  # one turn start was never screenshotted
        steps = [r for r in steps if r["shot"] != "m1.png"]
        pairs, _ = parity.pair_turns(by, steps)
        self.assertEqual(sorted(p["shot"] for p in pairs), ["s0.png", "s2.png"])

    def test_no_screenshots_pairs_nothing(self) -> None:
        by = {"replay_100_1.json": self.truth("replay_100_1.json", 3)}
        pairs, unpaired = parity.pair_turns(by, [])
        self.assertEqual((pairs, unpaired), ([], 1))


class MixAndStarts(unittest.TestCase):
    def test_start_specs(self) -> None:
        t = {"tier": "intermediate", "persona": "", "focus": "raids"}
        self.assertEqual(run_batch.start_for(t, None, {"intermediate": "title"}), ("", ""))
        # S10: v2 is the only game, so route names carry the v2_ prefix and a save: start plays the netrun route.
        self.assertEqual(run_batch.start_for(t, None, {"intermediate": "route:to_netrun"}, "v2"), ("v2_to_netrun", ""))
        self.assertEqual(run_batch.start_for(t, None, {"intermediate": "save:heat>=25"}, "v2"), ("v2_to_netrun", ""))
        self.assertEqual(run_batch.start_for(t, None, {"keyboard_only": "title", "default": "route:x"}, "v2"), ("v2_x", ""))

    def test_limits(self) -> None:
        self.assertEqual(run_batch.parse_limits("expert=30:3.0,novice=40:1"), {"expert": (30, 3.0), "novice": (40, 1.0)})


class GameV2(unittest.TestCase):
    """--game v2 (games.py): the roster overlay, route names, brief, rules text; main stays as it was."""

    def roster(self) -> dict:
        return json.loads(roll_testers.ROSTER.read_text(encoding="utf-8"))

    def test_b_is_the_default_game_and_v2_is_kept(self) -> None:
        self.assertEqual(games.DEFAULT_GAME, "b")
        self.assertEqual(sorted(games.GAMES), ["b", "v2"])
        with self.assertRaises(SystemExit):
            games.check(games.V1_GAME)

    def test_v2_roster_has_no_wheel_left_in_what_a_tester_reads(self) -> None:
        v2 = games.apply_roster(self.roster(), "v2")
        ids = [f["id"] for f in v2["focuses"]]
        self.assertNotIn("wheel_combat", ids)
        self.assertIn("waves_combat", ids)
        self.assertEqual(len(ids), len(set(ids)))
        for tier in v2["tiers"].values():
            self.assertEqual(tier["wheel_closeup"], [])
            for word in ("wheel", "needle", "Perfect", "SEND IT"):
                self.assertNotIn(word, tier["coaching"])
        for q in v2["quirks"]:
            self.assertNotIn("UNDO", q)
        # every mix key the gate profiles use must still resolve against the v2 roster
        roll_testers.parse_mix("novice=1,intermediate=1:raids", v2)
        for name, prof in gate.PROFILES.items():
            roll_testers.parse_mix(prof["mix"], v2)  # GA1: no profile names a persona the v2 overlay dropped
        self.assertNotIn("keyboard_only", [p["id"] for p in v2["personas"]], "GA1: the keyboard-first persona is dropped")

    def test_route_names_and_the_key_routes_exist(self) -> None:
        self.assertEqual(games.route_name("to_netrun", "v2"), "v2_to_netrun")
        self.assertEqual(games.route_name("v2_continue", "v2"), "v2_continue")
        import routes

        for name in ("v2_new_campaign", "v2_to_netrun", "v2_continue"):
            r = routes.load(name, "0" * 40)  # any build: key routes carry no checkpoint frames
            self.assertIsNotNone(r, name)
            self.assertTrue(r["steps"], name)
            self.assertTrue(all("expect" not in s for s in r["steps"]), name)

    def test_start_for_follows_the_game(self) -> None:
        t = {"tier": "intermediate", "persona": "", "focus": "raids"}
        self.assertEqual(run_batch.start_for(t, None, {"intermediate": "route:to_netrun"}, "v2"), ("v2_to_netrun", ""))
        self.assertEqual(run_batch.start_for(t, None, {"intermediate": "save:heat>=25"}, "v2"), ("v2_to_netrun", ""))
        self.assertEqual(run_batch.start_for(t, None, {"intermediate": "title"}, "v2"), ("", ""))
        self.assertEqual(run_batch.start_for(t, "0" * 40, None, "v2"), ("v2_to_netrun", ""))  # auto: a key route needs no build
        novice = {"tier": "novice", "persona": "", "focus": "raids"}
        self.assertEqual(run_batch.start_for(novice, "0" * 40, None, "v2"), ("", ""))  # novices play the opening
        plan = run_batch.plan_for([dict(t, handle="h")], None, None, 0,{"intermediate": "route:to_netrun"}, None, "v2")
        self.assertEqual((plan[0]["game"], plan[0]["route"]), ("v2", "v2_to_netrun"))

    def test_brief_names_the_game_template_and_vocabulary(self) -> None:
        raw = self.roster()
        v2 = games.apply_roster(raw, "v2")
        persona, focus = v2["personas"][0], v2["focuses"][-1]
        text = roll_testers.brief_text("PB-T", "h", persona, focus, ["q"], "a" * 40, Path("s"), Path("r.md"), 1.0, "v2",
                                       games.vocabulary(raw, "v2"))
        self.assertIn("game-v2 @ aaaaaaaa", text)
        self.assertIn("CLAUDE_PLAYTEST_FEEDBACK_V2.md", text)
        self.assertIn("Adjuster", text)
        self.assertIn("INFECTED", text)
        default = roll_testers.brief_text("PB-T", "h", persona, focus, ["q"], "a" * 40, Path("s"), Path("r.md"), 1.0)
        self.assertIn("campaign-b @ aaaaaaaa", default, "PTB1: Campaign B is the default game")

    def test_v2_template_keeps_the_summary_keys(self) -> None:
        keys = lambda p: [l.split(":")[0] for l in p.read_text(encoding="utf-8").split("SUMMARY", 1)[1].splitlines() if ":" in l]
        self.assertEqual(keys(games.template_path("v2")), keys(games.TEMPLATES / "CLAUDE_PLAYTEST_FEEDBACK.md"))

    def test_fight_note_regex_accepts_notes_without_perfects(self) -> None:
        import aggregate
        for note, hp in (("FIGHT won turns=5 hp_lost=7 pretty fun", 7), ("FIGHT lost turns=3 hp_lost=20 perfects=0", 20)):
            m = aggregate.FIGHT.search(note)
            self.assertIsNotNone(m)
            self.assertEqual(int(m.group(3)), hp)

    def test_rules_text_for_v2_drops_the_perfects(self) -> None:
        v2 = games.rules_text(harness.RULES, "v2")
        self.assertNotIn("SEND IT", v2)
        self.assertNotIn("Perfect", v2, "PF1: no Perfect anywhere in what a v2 tester reads")
        self.assertNotIn("perfects=", harness.RAW_RULES)
        self.assertIn("FIGHT won|lost turns=N hp_lost=N,", v2)
        self.assertNotIn("Shift+Z", v2, "GA1: the tester's rules name no keys")
        self.assertIn("Shift+Z", games.rules_text(harness.RAW_RULES, "v2"), "the raw (probe) rules keep the fight's keys")


class GameB(unittest.TestCase):
    """PTB1: --game b (Campaign B, the default): roster overlay, brief, template, rules text, playbook."""

    def roster(self) -> dict:
        return json.loads(roll_testers.ROSTER.read_text(encoding="utf-8"))

    def test_b_roster_names_no_v2_words_and_every_profile_mix_resolves(self) -> None:
        b = games.apply_roster(self.roster(), "b")
        ids = [f["id"] for f in b["focuses"]]
        self.assertEqual(len(ids), len(set(ids)))
        self.assertNotIn("wheel_combat", ids)
        self.assertIn("four_wedge", ids)
        text = json.dumps(b["focuses"]) + json.dumps(b["tiers"])
        for word in ("Tide", "Adjuster", "INFECTED", "DOSE", "SET step", "Schematics", "Server Rack", "Firmware", "Daemon", "netrun", "Cycles"):
            self.assertNotIn(word, text, word)
        roll_testers.parse_mix("novice=1", b)
        self.assertNotIn("keyboard_only", [p["id"] for p in b["personas"]])

    def test_brief_template_playbook_and_start(self) -> None:
        raw = self.roster()
        b = games.apply_roster(raw, "b")
        persona = dict(b["personas"][0], tutorial="skip")
        text = roll_testers.brief_text("PB-T", "h", persona, b["focuses"][-1], ["q"], "a" * 40, Path("s"), Path("r.md"), 1.0, "b",
                                       games.vocabulary(raw, "b"))
        self.assertIn("campaign-b @ aaaaaaaa", text)
        self.assertIn("CLAUDE_PLAYTEST_FEEDBACK_B.md", text)
        self.assertIn("SKIP move", text)
        self.assertNotIn("TUTORIAL on the title", text)
        self.assertTrue(games.template_path("b").exists())
        self.assertTrue(games.playbook_path("b").exists())
        keys = lambda p: [l.split(":")[0] for l in p.read_text(encoding="utf-8").split("SUMMARY", 1)[1].splitlines() if ":" in l]
        self.assertEqual(keys(games.template_path("b")), keys(games.TEMPLATES / "CLAUDE_PLAYTEST_FEEDBACK.md"))
        self.assertEqual(games.game_args("b"), [])
        novice = {"tier": "novice", "persona": "", "focus": "raids"}
        self.assertEqual(run_batch.start_for(novice, "0" * 40, None, "b"), ("", ""))  # no recorded route: the title

    def test_rules_text_for_b_explains_the_game_in_plain_words(self) -> None:
        text = games.rules_text(harness.RULES, "b")
        for word in ("four wedges", "SEND IT", "forecast", "STREET", "MAINFRAME", "six operatives", "separate integrity", "BRIEF", "PLAYBACK"):
            self.assertIn(word, text, word)
        self.assertNotIn("Perfect", text)
        self.assertIn("the move `menu`", text)
        self.assertNotIn("the move `pause`", text)
        self.assertNotIn("Shift+Z", text, "GA1: the tester's rules name no keys")


class GameMoves(unittest.TestCase):
    """GA1 (designer 2026-11-01): testers act through game moves only; clicks and keys are our own probes' (--raw-input)."""

    def test_the_tester_schema_has_only_act_and_wait(self) -> None:
        sch = harness.decision_schema(True)
        item = sch["properties"]["actions"]["items"]
        self.assertEqual(item["properties"]["type"]["enum"], ["act", "wait"])
        self.assertEqual(sorted(item["properties"]), ["args", "id", "seconds", "type"], "no x, y, keys, text or amount")
        self.assertIn("zoom", sch["properties"], "zoom stays (reading a screen region)")
        raw = harness.decision_schema(False)
        self.assertIn("click", raw["properties"]["actions"]["items"]["properties"]["type"]["enum"])
        self.assertNotIn("id", raw["properties"]["actions"]["items"]["properties"], "the raw schema is untouched")

    def test_the_tester_rules_name_no_input(self) -> None:
        for word in ("click the", "Esc or", "keyboard shortcut", "Tab ", "gear icon", "right-click", "menu clicks"):
            self.assertNotIn(word, harness.RULES, word)
        self.assertIn("the move `pause`", harness.RULES)
        self.assertNotIn("Esc or the gear icon", harness.RULES)

    def test_moves_print_ids_words_args_and_previews(self) -> None:
        import blackbox
        text = blackbox.format_moves({"screen": "fight", "moves": [
            {"id": "end:1:0", "name": "END TURN soak BURST | SET +0", "preview": "next turn: HP 10 -> 9 (-1)"},
            {"id": "start", "name": "START", "args": [{"name": "ice", "values": [{"value": 0, "name": "ICE 0"}], "default": 0}]}]})
        self.assertIn("screen: fight", text)
        self.assertIn("end:1:0", text)
        self.assertIn("(next turn: HP 10 -> 9 (-1))", text)
        self.assertIn("[ice: 0=ICE 0; default 0]", text)
        self.assertIn("waiting", blackbox.format_moves({"screen": "raid_tide", "waiting": "raid playout"}))
        self.assertIn("NOTHING CHANGED", blackbox.act_line("x", {"ok": True, "changed": False, "screen": "hq"}))
        self.assertIn("REFUSED: gone", blackbox.act_line("x", {"ok": False, "reason": "gone"}))
        self.assertEqual(harness.parse_args("ice=2 seed=7 junk"), {"ice": "2", "seed": "7"})

    def test_input_commands_need_raw_input(self) -> None:
        import blackbox
        for cmd in ("click", "move", "drag", "key", "type", "scroll", "actions", "do"):
            self.assertIn(cmd, blackbox.INPUT_CMDS)
        for cmd in ("moves", "act", "shot", "wait"):
            self.assertNotIn(cmd, blackbox.INPUT_CMDS)

    def test_action_list_prints_id_kind_words_and_why_not(self) -> None:
        import blackbox
        text = blackbox.format_actions([
            {"id": "end_turn_0", "kind": "button", "label": "END TURN [Space]", "enabled": True, "reason": "", "rect": [1, 2, 3, 4]},
            {"id": "buy_0", "kind": "button", "label": "BUY", "enabled": False, "reason": "Not enough money", "rect": [1, 2, 3, 4]},
        ])
        self.assertIn("end_turn_0", text)
        self.assertIn("END TURN [Space]", text)
        self.assertIn("[cannot press: Not enough money]", text)
        self.assertNotIn("@", text, "no rectangles unless asked for: a tester does not aim")
        self.assertIn("@1,2 3x4", blackbox.format_actions([{"id": "a", "kind": "k", "label": "L", "enabled": True, "rect": [1, 2, 3, 4]}], True))

    def test_the_brief_names_moves_not_clicks(self) -> None:
        raw = json.loads(roll_testers.ROSTER.read_text(encoding="utf-8"))
        v2 = games.apply_roster(raw, "v2")
        text = roll_testers.brief_text("PB-T", "h", v2["personas"][0], v2["focuses"][-1], ["q"], "a" * 40, Path("s"),
                                       Path("r.md"), 1.0, "v2", games.vocabulary(raw, "v2"))
        self.assertIn(" moves ", text)
        self.assertIn(" act ID", text)
        for word in (" click X Y", " key NAME", " do ID", " scroll X Y"):
            self.assertNotIn(word, text)


if __name__ == "__main__":
    unittest.main()
