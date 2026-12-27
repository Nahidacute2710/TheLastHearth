#!/usr/bin/env python3
"""D6: the two saves the trailer and the store screenshots are filmed from, made out of real bot saves.
film_day: day 12, before today's guests, the larder full. film_late: day 27 with every trace of the
Cellar and the ending taken out, so that nothing on the screen can give the story away."""
import json
import pathlib

SAVES = pathlib.Path(__file__).resolve().parents[2] / "the-last-hearth/tests/fixtures/saves"
LATE_WORDS = ("cellar_", "ending_", "rite_", "seen_H", "chest_h", "link_H", "puzzle_h", "doc_cellar", "recipe_name_soup")


def load(name):
    return json.loads((SAVES / f"{name}.json").read_text())


def store(name, save):
    (SAVES / f"{name}.json").write_text(json.dumps(save, indent="\t", ensure_ascii=False) + "\n")


def guests_come_today(state):
    state["customer_served_day"] = {who: min(day, state["day"] - 1) for who, day in state["customer_served_day"].items()}


def main():
    save = load("d5_midgame")
    state = save["game_state"]
    guests_come_today(state)
    state["stash"] = [{"id": i, "count": n} for i, n in (("cave_mushroom", 34), ("glow_moss", 9), ("ember_coal", 21), ("bat_wing", 8))]
    store("film_day", save)

    save = load("d5_finished")
    state = save["game_state"]
    guests_come_today(state)
    state["hearth_level"] = 7
    state["world_flags"] = {k: v for k, v in state["world_flags"].items() if not k.startswith(LATE_WORDS)}
    state["story_flags"] = [f for f in state["story_flags"] if "cellar" not in f and "breath" not in f]
    state["stash"] += [{"id": i, "count": n} for i, n in (("cave_mushroom", 20), ("ash_wolf_meat", 12), ("ash_rye", 15), ("night_berry", 14))]
    store("film_late", save)


main()
