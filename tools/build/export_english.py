#!/usr/bin/env python3
"""D6: every English line of the game in one table for a native reader (docs/testers/).
usage: python3 tools/build/export_english.py. The key column says where a
correction belongs."""
import csv
import pathlib

ROOT = pathlib.Path(__file__).resolve().parents[2] / "the-last-hearth"
SKIP = ("TESTROOM_", "MENU_WATCH_BOT", "LANGUAGE_NAME", "KEY_MOUSE_")
WHERE = (
    ("ACH_", "Achievement"), ("ADVICE_", "Old Miner, advice after three falls in one room"), ("BLESSING_", "Whisper of the Flame (one-run bonus)"),
    ("BOND_", "Guest, friendship talk"), ("BUFF_", "Dish effect"), ("CALL_", "Someone calling a name down the stairs (finale)"),
    ("CALLING_", "Maren shouting in a fight"), ("CELLAR_", "Cellar (late game)"), ("CREDITS_", "Credits"), ("DEMO_", "End of the demo screen"),
    ("DIALOGUE_", "Guest or button in a talk"), ("DOC_", "Paper found below"), ("ECHO_", "Voice from upstairs (finale)"),
    ("EMBER_", "Memory inside a skill"), ("ENDING_", "Ending"), ("ENEMY_", "Enemy name"), ("FIN_", "Weapon finisher"), ("FOREMAN_", "Boss line"),
    ("FORGE_", "Forge panel"), ("HEARTH_", "Hearth panel"), ("HINT_", "First-time hint"), ("HOLLOW_LINE", "Said by a relit Hollow"),
    ("INN_", "Guest rooms"), ("INTRO_", "Opening"), ("ITEM_", "Item"), ("LETTER_", "Letter by the hearth"), ("MAREN_", "Maren thinking aloud"),
    ("MEM_", "Maren's memory"), ("MEMORY_", "Last words of a relit boss"), ("MINIBOSS_", "Boss name"), ("NAME_WALL", "Name Wall"),
    ("PROMPT_", "Prompt next to a thing"), ("QUEST_", "Quest"), ("REACTION_", "Skill combination"), ("RELIC_", "Keepsake"), ("RUINS_", "Written in the Ruins"),
    ("SETTINGS_", "Settings"), ("SKILL_", "Skill"), ("SPECIAL_", "Weapon special"), ("STAFF_", "Staff"), ("TALK_", "Guests talking to each other"),
    ("TOAST_", "Short message"), ("WORKER_", "Relit person"), ("YSOLDE_", "After the ending"),
)


def main():
    with open(ROOT / "localization/translations.csv", encoding="utf-8", newline="") as file:
        rows = list(csv.reader(file))[1:]
    out = ROOT / "docs/testers/english_review.csv"
    out.parent.mkdir(parents=True, exist_ok=True)
    count = 0
    with open(out, "w", encoding="utf-8-sig", newline="") as file:
        table = csv.writer(file)
        table.writerow(["key (do not change)", "where it is seen", "English in the game", "your correction", "your remark"])
        for key, english, *_ in rows:
            if key.startswith(SKIP) or not english.strip():
                continue
            where = next((name for start, name in WHERE if key.startswith(start)), "Menu or panel")
            table.writerow([key, where, english, "", ""])
            count += 1
    print(count, "lines ->", out)


main()
