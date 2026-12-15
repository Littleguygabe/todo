# Board

An infinite whiteboard for notes, in a minimal Notion-like style.

```bash
docker compose up -d --build
```

Open http://localhost:8080. The board is saved to `data/board.json`. The container restarts with Docker, so it is always there.

It needs no internet connection: the Markdown renderer ([marked](https://github.com/markedjs/marked), MIT) and the [Inter](https://github.com/rsms/inter) font (SIL Open Font License, see `vendor/Inter-LICENSE.txt`) are kept in `vendor/`.

### As a Mac app

```bash
./mac/build.sh && cp -R mac/build/Board.app /Applications/
```

Board.app opens the same `data/board.json` in its own window, with no Docker needed: it runs `server.py` from this folder on a private localhost port and stops it when you quit. It reads `index.html` and `server.py` from here on every launch, so code changes only need a relaunch; rebuild if you move this folder or python3. With the app and the Docker page both open, the one you last clicked or typed in has the board; the other greys out ("In use in the Mac app") and stops saving, and clicking it takes the board back and reloads it with the latest changes.

- **Double-click** empty space to create a note at the cursor (with a note selected, the new one gets an arrow from it), or click it → Create note. Notes are written in Markdown; `- [ ]` makes a tick box you can tick without editing.
- **Double-click** a note, or select it and start typing, to edit it. Tab / Shift+Tab indents. Enter continues the list (Enter on an empty item ends it); Backspace removes the list marker, then one indent level. Click outside or press Esc to finish.
- **Click** a note to select it; **Cmd/Shift+click** to select several (drag one to move them all). Esc deselects.
- **Hold E** with notes selected: a grey preview follows the cursor; click another note to draw arrows to it from every selected note (click again to remove them).
- **Click a `[ ]`** in a note to tick it, along with any tasks nested under it.
- **Click** an edge to select it. **Drag** it to bend it; it springs back when you let go.
- **Drag** an edge's end handle (shown on hover) along its note to move where it attaches, or onto another note to reconnect it.
- **Drag** a note to move it, or its bottom-right corner to resize it. It can't get smaller than its content.
- **Drag** empty space or scroll with two fingers to pan. Pinch or Ctrl+scroll to zoom.
- **Right-click** a note for its background colour and Delete.
- **☰ button** (bottom right): light, dark or system theme, board background, pattern (dots, squares, blank), default note colour, text size and indent size (2 or 4 spaces).
- **Backspace** on selected notes or an edge asks before deleting.

## Keyboard shortcuts

Press **⌘/** on the board (or use "Keyboard shortcuts" in the ☰ panel) to see them all. The main ones: **⌘A** selects all notes, **⌘E** (or **⇧⌘E**) all edges, **⌫** or **D** deletes the selection, **⌘] / ⌘[** bring a note forward or send it backward, **M** (or **⌘\\**) opens the board settings, **N** makes a note at the cursor when nothing is selected. Keys shown in a menu work while it's open (e.g. **1–0** picks a note colour); in the ☰ panel, each section's letter steps through its options. Shortcuts a browser extension has claimed (like ⌘E for Claude in Chrome) can't be taken back by a page: change them at chrome://extensions/shortcuts, or use ☰ → Override browser shortcuts (F, full screen), which asks Chrome to hand shortcuts to the board.

Each note shows a faint number in its top-right corner, in the order notes were made.

**⌘Z** / **⇧⌘Z** undo and redo changes to notes and edges. **+** / **−** zoom (around the selected notes, gliding them to the middle, or around the middle of the screen), and **:** opens the command bar.

## Editing the board with an LLM

☰ → **Export graph** (X, or `:export`) copies the board as JSON: notes by number with their text, position and colour, and links as `[from, to]` pairs, plus a short `about` that tells the LLM the rules. Paste it into Gemini, ChatGPT or similar, ask for changes, and paste its reply into ☰ → **Import graph…** (G, or `:import`). Code fences and chat around the JSON are fine. Before you apply it, it lists what will change (notes added, changed and removed; links added and removed, removals in red); **⌘Z** undoes the whole import. New notes without a position go beside the first note they link to.

## Power mode

Switch on in ☰ → Mode (**V**), or with `:power`. A Helix-style status line slides in at the bottom left (NOR, INS, CMD, TRV). Single keys become commands, so only **↵** or **i** starts editing the selected note (new notes from `n`, `c` and `cc` are selected, not opened, so you can keep going: `5cc l` then `cc j`); **Esc** finishes and leaves it selected. Deleting a note goes back to the note you had selected before it.

| Key | Does |
| --- | --- |
| **h j k l** | Jump to the nearest note left, down, up, right (the view keeps it centred) |
| **H J K L** | Move the selected notes one dot that way (the view follows them) |
| **s** then **h j k l** | Move the selected notes 3 dots that way, the usual gap between notes (`5s l`: 15) |
| **c** / **cc** then **h j k l** | New note that way, or with `cc` a linked one, like `:c` / `:cc` (a count multiplies the usual 3-dot gap: `5c h` leaves 15 dots) |
| **e** then a note's number | Link the selected notes to it, like `:e 5` (again to unlink); it links as soon as the number can only mean one note, or press ↵. Hold E + click still works too |
| count + key | Repeat, e.g. `5j` or `3L` |
| **n** | New note to the right of the selected one |
| **t** | Show the linked notes' numbers, each on its edge just outside the selected note with the first words of that note; type a note's number to go there (it goes as soon as only one linked note fits: with 12 and 125 linked, "12" waits for a "5" or ↵), or Tab through them and ↵ |
| **u** / **U** | Undo / redo |

Command bar (**:**, Tab completes, ↑↓ pick; as soon as it opens, the selected note's linked notes show their numbers): `:c <h|j|k|l> [dots]` new note beside the selected one (3 dots away, or as many as you say: `:cc l 10`), `:cc <dir> [dots]` the same but linked, `:s <dir> [n]` move n dots, `:12` or `:n 12` go to note 12 (linked or not), `:e [from] <to>` link notes by number (again to unlink), `:d` delete, `:colour <name>`, `:forward`, `:backward`, `:undo`, `:redo`, `:zoom <percent>`, `:theme <name>`, `:power`, `:normal`, `:keys`. A prefix runs the highlighted match, so `:col pink` is `:colour pink`.
