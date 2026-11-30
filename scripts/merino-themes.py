# Builds the merino theme family (light + dark) for the TUI apps JC sees from the
# Rex iOS app: Claude Code, pi and hunk. The source is the app's Merino Light and
# Merino Dark, in merino-themes.json next to this: their 16 ANSI colours
# (captured 11-30 by ~/.local/bin/rex-theme-hook) plus bg/fg/cursor, which the
# app doesn't send (estimates; correct them there and rerun). Every file is laid
# out like its zenbones-<mode> twin; each colour is an ANSI slot or a blend of
# bg toward fg or toward a hue. rex-theme-hook switches to merino while the
# phone is on a pane (`theme --family merino <mode>`).
#   python3 -I scripts/merino-themes.py   (writes into dotstorage/)
import json
import os
import sys

HERE = os.path.dirname(os.path.realpath(__file__))
spec = json.load(open(os.path.join(HERE, "merino-themes.json")))
out = os.path.join(HERE, "..", "dotstorage")


def rgb(h):
    h = h.lstrip("#")
    return [int(h[i:i + 2], 16) for i in (0, 2, 4)]


def hexc(c):
    return "#" + "".join(f"{max(0, min(255, round(x))):02x}" for x in c)


def mix(a, b, t):
    """t of the way from a to b"""
    a, b = rgb(a), rgb(b)
    return hexc([x + (y - x) * t for x, y in zip(a, b)])


def tokens(mode):
    s = spec[mode]
    a = s["ansi"]
    bg, fg = s["bg"], s["fg"]
    dark = mode == "dark"
    t = {
        "bg": bg, "fg": fg, "cursor": s.get("cursor") or a[4],
        # hues: dark mode reads better on the bright slots, light on the normal ones
        "red": a[1], "green": a[2], "yellow": a[3], "blue": a[4], "magenta": a[5], "cyan": a[6],
        "red2": a[9], "green2": a[10], "yellow2": a[11], "blue2": a[12], "magenta2": a[13], "cyan2": a[14],
        # surfaces and text tiers, bg toward fg
        "panel": mix(bg, fg, 0.05), "panelAlt": mix(bg, fg, 0.09), "float": mix(bg, fg, 0.12),
        "border": mix(bg, fg, 0.18), "lineNr": mix(bg, fg, 0.35), "comment": mix(bg, fg, 0.45),
        "status": mix(bg, fg, 0.55), "muted": mix(bg, fg, 0.62), "subtle": mix(bg, fg, 0.40),
        "identifier": mix(bg, fg, 0.80), "strong": mix(fg, "#ffffff" if dark else "#000000", 0.25),
    }
    t["accent"] = t["blue2"] if dark else t["blue"]
    t["accentShimmer"] = mix(t["accent"], fg, 0.25)
    t["selection"] = mix(bg, t["blue"], 0.22 if dark else 0.14)
    for name, hue in (("Add", "green"), ("Del", "red"), ("Chg", "blue"), ("Mag", "magenta"), ("Yel", "yellow")):
        t["bg" + name] = mix(bg, t[hue], 0.14 if dark else 0.12)
        t["bg" + name + "Dim"] = mix(bg, t[hue], 0.09 if dark else 0.07)
        t["bg" + name + "Word"] = mix(bg, t[hue], 0.30 if dark else 0.25)
    return t


def write(rel, text):
    p = os.path.join(out, rel)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    open(p, "w").write(text)


for mode in ("dark", "light"):
    t = tokens(mode)
    Mode = mode.capitalize()
    dark = mode == "dark"
    hi = (lambda k: t[k + "2"]) if dark else (lambda k: t[k])   # the hue as text
    sh = (lambda k: t[k]) if dark else (lambda k: t[k + "2"])   # its shimmer

    # Claude Code (~/.claude/themes/merino-<mode>.json; `theme` copies it to merino.json)
    claude = {
        "name": f"Merino {Mode}", "base": mode,
        "overrides": {
            "text": t["fg"], "inverseText": t["bg"], "inactive": t["muted"], "inactiveShimmer": t["status"],
            "subtle": t["comment"], "background": t["selection"], "selectionBg": t["selection"],
            "claude": hi("yellow"), "claudeShimmer": sh("yellow"), "success": hi("green"), "error": hi("red"),
            "warning": hi("yellow"), "warningShimmer": sh("yellow"),
            "permission": hi("blue"), "permissionShimmer": sh("blue"), "suggestion": hi("blue"), "remember": hi("blue"),
            "ide": hi("blue"), "professionalBlue": hi("blue"),
            "claudeBlue_FOR_SYSTEM_SPINNER": hi("blue"), "claudeBlueShimmer_FOR_SYSTEM_SPINNER": sh("blue"),
            "planMode": hi("cyan"), "fastMode": hi("cyan"), "fastModeShimmer": sh("cyan"),
            "autoAccept": hi("magenta"), "autoAcceptShimmer": sh("magenta"), "skill": hi("magenta"),
            "merged": hi("magenta"), "bashBorder": hi("magenta"), "effortUltra": hi("magenta"),
            "briefLabelYou": t["muted"], "briefLabelClaude": hi("yellow"),
            "red_FOR_SUBAGENTS_ONLY": hi("red"), "orange_FOR_SUBAGENTS_ONLY": hi("yellow"),
            "yellow_FOR_SUBAGENTS_ONLY": sh("yellow"), "green_FOR_SUBAGENTS_ONLY": hi("green"),
            "cyan_FOR_SUBAGENTS_ONLY": hi("cyan"), "blue_FOR_SUBAGENTS_ONLY": hi("blue"),
            "purple_FOR_SUBAGENTS_ONLY": hi("magenta"), "pink_FOR_SUBAGENTS_ONLY": sh("magenta"),
            "promptBorder": t["border"], "promptBorderShimmer": t["lineNr"],
            "rate_limit_fill": hi("blue"), "rate_limit_empty": t["bgChg"],
            "diffAdded": t["bgAdd"], "diffRemoved": t["bgDel"], "diffAddedDimmed": t["bgAddDim"],
            "diffRemovedDimmed": t["bgDelDim"], "diffAddedWord": t["bgAddWord"], "diffRemovedWord": t["bgDelWord"],
            "userMessageBackground": t["panel"], "userMessageBackgroundHover": t["panelAlt"],
            "composerSidebarBackground": t["panel"], "bashMessageBackgroundColor": t["bgMag"],
            "memoryBackgroundColor": t["bgChg"],
        },
    }
    write(f".claude/themes/merino-{mode}.json", json.dumps(claude, indent=2) + "\n")

    # pi (~/.pi/agent/themes/merino-<mode>.json): same vars and roles as zenbones'
    pi = json.load(open(os.path.expanduser(f"~/.dotfiles/dotstorage/.pi/agent/themes/zenbones-{mode}.json")))
    pi["name"] = f"merino-{mode}"
    pi["vars"] = {
        "bg": t["bg"], "bgFloat": t["float"], "bgCursor": t["panel"], "fg": t["fg"], "fgWarm": hi("blue"),
        "status": t["status"], "comment": t["comment"], "lineNr": t["lineNr"], "identifier": t["identifier"],
        "constant": hi("cyan"), "type": hi("magenta"), "delimiter": t["muted"],
        "rose": hi("red"), "leaf": hi("green"), "wood": hi("yellow"), "water": hi("blue"), "blossom": hi("magenta"),
        "visual": t["selection"], "insert": t["bgChg"], "command": t["bgMag"], "replace": t["bgDel"],
        "leap": t["bgYel"], "diffAdd": t["bgAdd"], "diffChange": t["bgChg"], "diffDelete": t["bgDel"],
        "search": t["bgMagWord"],
    }
    # zenbones-light calls its accent var fgCustom; keep every role pointing at a var that exists
    pi["colors"] = {k: ("fgWarm" if v == "fgCustom" else v) for k, v in pi["colors"].items()}
    pi["export"] = {"pageBg": t["bg"], "cardBg": t["panel"], "infoBg": t["panelAlt"]}
    write(f".pi/agent/themes/merino-{mode}.json", json.dumps(pi, indent=2) + "\n")

    # hunk (~/.config/hunk/merino-<mode>.toml, pasted under config.toml's marker by `theme`)
    h = {
        "background": t["bg"], "text": t["fg"], "muted": t["lineNr"], "panel": t["panel"], "panelAlt": t["panelAlt"],
        "border": t["border"], "accent": hi("blue"), "accentMuted": t["lineNr"],
        "addedBg": t["bgAdd"], "removedBg": t["bgDel"], "movedAddedBg": t["bgChg"], "movedRemovedBg": t["bgMag"],
        "contextBg": t["bg"], "addedContentBg": t["bgAddWord"], "removedContentBg": t["bgDelWord"],
        "contextContentBg": t["panel"], "addedSignColor": hi("green"), "removedSignColor": hi("red"),
        "lineNumberBg": t["bg"], "lineNumberFg": t["lineNr"], "selectedHunk": t["selection"],
        "badgeAdded": hi("green"), "badgeRemoved": hi("red"), "badgeNeutral": t["muted"],
        "fileNew": hi("green"), "fileDeleted": hi("red"), "fileRenamed": hi("blue"), "fileModified": hi("yellow"),
        "fileUntracked": t["muted"], "noteBorder": hi("magenta"), "noteBackground": t["panelAlt"],
        "noteTitleBackground": t["float"], "noteTitleText": t["fg"],
    }
    syn = {
        "default": t["fg"], "keyword": hi("red"), "string": hi("cyan"), "comment": t["comment"], "number": hi("blue"),
        "function": hi("magenta"), "property": t["identifier"], "type": hi("yellow"), "variable": t["identifier"],
        "operator": t["fg"], "punctuation": t["muted"],
    }
    lines = [f"# Merino {Mode} — hunk palette, appended to config.toml by the `theme` command.",
             "# Built from the Rex iOS app's Merino theme by scripts/merino-themes.py; edit that, not this.",
             "[custom_theme]", f'base = "{"midnight" if dark else "paper"}"', f'label = "Merino {Mode}"']
    lines += [f'{k} = "{v}"' for k, v in h.items()]
    lines += ["", "[custom_theme.syntax]"] + [f'{k} = "{v}"' for k, v in syn.items()]
    write(f".config/hunk/merino-{mode}.toml", "\n".join(lines) + "\n")
print("wrote", out)
