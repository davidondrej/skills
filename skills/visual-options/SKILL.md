---
name: visual-options
description: Show several different ways to solve a problem as rendered before/after images, each compared with how it works today. Use when the user asks for options, ways, approaches, or designs to handle something and wants to see them. Not for app UI looks; use `designs`.
---

# Visual options

People decide faster from pictures. Show 4 clearly different options (or the number asked for), one image each: today on the left in red, the option on the right in green.

## Workflow

1. **Know today first.** Read the code or data until you can say how it works now, with real numbers.
2. **Pick options that pull different levers:** where, who, when, how fast, how much, or not at all.
   - Two options on the same lever are one option. Drop one.
3. **Write each option** before drawing: a 1–3 word name, the idea in one sentence, a headline and one big number for each side, and one honest catch.
4. **Draw** with `options.py` (below). One drawing per side, chosen by what changes:
   - flow: boxes and arrows
   - share or count: a `grid` of squares
   - time: a bar on a seconds axis
   - size: blocks to scale
5. **Check.** Open every PNG with the Read tool. Fix overlaps, clipped text, and empty space (`height`). Re-render until clean. Never show an image you haven't looked at.
6. **Answer** in the format below.

## Draw

Write one short script in a scratch folder and run it. Each drawing is SVG on a 540 × 250 canvas.

```python
import os, sys
sys.path.insert(0, os.path.expanduser("~/.agents/skills/visual-options/scripts"))
from options import *  # option, side, render, box, text, arrow, grid, RED GREEN BLUE AMBER INK SUB MUTE

line = "".join(box(120 + i * 46, 140, 36, 36) for i in range(7))
tills = box(30, 60, 60, 130, "none", stroke=SUB) + text(60, 48, "tills", SUB, 14, 600, "middle")
today = side("One line for everyone",
             tills + line + arrow("M114,158 L96,158") + box(442, 140, 36, 36, INK) + text(460, 198, "you", INK, 14, 600, "middle"),
             "9 min", "Example: the wait for a one-item order at lunch.")
after = side("Small orders get their own lane",
             tills + line + arrow("M114,158 L96,158") + box(120, 70, 36, 36, INK) + arrow("M114,88 L96,88", GREEN)
             + text(170, 93, "you are next", GREEN, 14, 600),
             "2 min", "Example: the same order in the fast lane.")
render([option("A", "Fast lane", "Small orders skip the long queue.", today, after,
               "Big orders wait about a minute longer.")], os.environ.get("ROOM_THREAD_STORAGE", "/tmp") + "/visual-options")
```

`render` prints the PNG paths. Run `python3 -c "import options; help(options)"` in `~/.agents/skills/visual-options/scripts` for every helper.

## Rules

- **Real numbers only.** Mark estimates "(my estimate)" and invented scenarios "Example".
- **One idea per side:** one drawing, one big number, a caption of about 12 words. Text is at least 13 px.
- **Color carries meaning.** Red is today's problem. Green is the option. Blue is ordinary things. Amber is the cause of trouble. White is the subject.
- **The catch is honest:** the cost, what it does not fix, or that it is not built.
- Plain English. Say "storage", not "NBD device".
- This is a proposal. Change no code unless asked.

## Answer

```markdown
## Four ways to <goal>

### A · <Name>

![A: <name>](/abs/path/option-a-<name>.png)

- <what it does, one sentence>
    - <its number or its catch>

## My pick

- <letter> now, then <letter>.
    - <why, one sentence>
```

No tables, no emojis. Each image once.
