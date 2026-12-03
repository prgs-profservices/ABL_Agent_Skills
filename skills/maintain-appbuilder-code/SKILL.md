---
name: maintain-appbuilder-code
description: Maintain and modify OpenEdge ABL (Progress 4GL) programs built with AppBuilder (formerly UIB) — .w files (windows, dialogs, ADM2/ADM1 SmartObjects, SDOs, viewers, browsers) and structured .p/.i files. Use whenever you must read, edit, add widgets, triggers, internal procedures, functions, queries/browses or SmartObjects in a file containing &ANALYZE-SUSPEND / _UIB-CODE-BLOCK markers, so the file still opens and regenerates correctly in AppBuilder.
license: Apache-2.0
allowed-tools: Read, Grep, Glob, Edit, Write
compatibility: Any OS; OpenEdge ABL sources created or maintained with AppBuilder (OpenEdge 10.x to 12.x)
---

<!--
maintain-appbuilder-code: Edit AppBuilder-generated ABL files (.w/.p/.i) so they still compile and reopen correctly in AppBuilder.

Copyright © 2026 Progress Software Corporation and/or its subsidiaries or affiliates. All Rights Reserved.
SPDX-License-Identifier: Apache-2.0
-->

# maintain-appbuilder-code — Maintaining AppBuilder-generated code

An AppBuilder `.w` file is **compilable ABL code** and, at the same time, **the persistence format of the visual designer**. AppBuilder reads it, rebuilds the design in memory and, on save, **rewrites the whole file**. Every manual edit must honor that contract or it will be lost (or will break opening the file in AppBuilder).

Detailed references (load them when the task needs them):

| File | Contents |
|---|---|
| `reference/anatomy.md` | Marker grammar and the first sections in file order (header, definitions, preprocessor block, prototypes, control and frame definitions) |
| `reference/anatomy-code-blocks.md` | Remaining sections (procedure settings, create window, XFTR, included libraries, runtime attributes, triggers, main block, procedures/functions), structured `.p`/`.i` files, what AppBuilder loses |
| `reference/widgets.md` | DEFINE syntax per widget type, DEFINE FRAME, CREATE WINDOW, menus, OCX, Runtime Attributes tokens |
| `reference/queries-browse.md` | Static and freeform browses/queries, `_QUERY-BLOCK`, `_FldNameList`, query preprocessors |
| `reference/adm2.md` | ADM2 SmartObjects: object types, `adm-create-objects`, links, pages, properties, events, overrides |
| `reference/adm2-objects.md` | SDO, SmartDataViewer, SmartDataBrowser, toolbar specifics; ADM1 (legacy) notes |
| `reference/recipes.md` | Step-by-step procedures for common changes and the final checklist |

## How AppBuilder reads and writes (essential mental model)

1. **Open**: AppBuilder runs the file through the compiler's *analyzer* (`ANALYZE`). Everything **outside** `&ANALYZE-SUSPEND … &ANALYZE-RESUME` blocks (widget definitions, `DEFINE FRAME`, `DEFINE BROWSE`, menus, control handles) is interpreted as visual object definitions. Everything **inside** suspended blocks is read as text and classified by its marker.
   - Consequence: the file must **pass the preprocessor and the analyzer**. Includes not found on PROPATH, unbalanced `&IF`, or invalid syntax outside blocks ⇒ AppBuilder cannot open it. Databases listed under `Connected Databases` must be connected.
2. **Save**: AppBuilder regenerates **the entire file** from its internal model. Only code in user-editable `_UIB-CODE-BLOCK`s survives verbatim. Generated sections are rebuilt from object properties.
3. **Therefore**:
   - Hand-written code **outside** an editable `_UIB-CODE-BLOCK` is lost on the next save from AppBuilder (unless it is a widget definition the analyzer understands — and even then it is reformatted).
   - If you hand-edit a generated section, you must change **all** derived sections consistently (widget definition + frame placement + preprocessor lists + Runtime Attributes + `enable_UI`), because AppBuilder rebuilds the design from them and the compiler uses them before that happens.

## Golden rules

1. **Never delete or alter markers**: `&ANALYZE-SUSPEND …`, `&ANALYZE-RESUME`, `/* _UIB-CODE-BLOCK-END */`, `/* _UIB-PREPROCESSOR-BLOCK-END */`, `/* _RUN-TIME-ATTRIBUTES-END */`, `&ANALYZE-RESUME _END-PROCEDURE-SETTINGS`. Every `SUSPEND` has its `RESUME`. `/* _UIB-CODE-BLOCK-END */` sits alone on its line right before `&ANALYZE-RESUME`.
2. **Business logic only inside editable blocks**: `_CUSTOM _DEFINITIONS`, `_CUSTOM _MAIN-BLOCK`, `_CONTROL` (triggers), `_PROCEDURE` (non-special), `_FUNCTION`, and the freeform parts of browses/queries.
3. **Do not edit generated procedures expecting changes to persist**: `enable_UI` (`_DEFAULT-ENABLE`), `disable_UI` (`_DEFAULT-DISABLE`), `adm-create-objects` (`_ADM-CREATE-OBJECTS`), ADM1 `adm-row-available`/`send-records`, `control_load` (`_CONTROL-LOAD`), `DATA.CALCULATE`. They are regenerated. Put extra logic in another procedure or an override (`initializeObject`, `local-enable`, …) and call it from the Main Block or the override.
4. **Name consistency**: a widget name is identical in its `DEFINE`, in `DEFINE FRAME`, in `ENABLED-OBJECTS`/`DISPLAYED-OBJECTS`, in `/* SETTINGS FOR … */`, in `&Scoped-define SELF-NAME` and in the trigger header `ON <event> OF <widget> IN FRAME <frame>`.
5. **Keep block headers exact**: `&ANALYZE-SUSPEND _UIB-CODE-BLOCK <type> <name> <container> [<special>]` where `<container>` is the container name (e.g. `C-Win`, `wWin`, `Dialog-Frame`, `dTables`, `vTableWin`, `gDialog`, `fFrameWin`, `Procedure`). Copy it from existing blocks in the same file.
6. **Functions**: every `_FUNCTION` needs its `_FUNCTION-FORWARD` prototype (in "Function Prototypes"). AppBuilder ignores forwards on read and regenerates them from the implementation, but compiling outside AppBuilder requires them to exist and match the signature.
7. **Literals**: generated code uses `:U` on untranslatable strings (`"CLOSE":U`). Keep it, and use it in new code for technical literals; leave user-facing strings without `:U` so the translation tools can pick them up.
8. **Companion files**: a `.w` with OCX/ActiveX controls has a binary `.wrx` with the same base name. Never edit it; if you rename/move the `.w`, move the `.wrx`. An SDO and its field-definition include (`DATA-FIELD-DEFS`), plus the viewers/browsers that use that include, must stay in sync.
9. **Do not change the object type** (`PROCEDURE-TYPE`, `Type:` in Procedure Settings, `_VERSION-NUMBER`) unless that is the explicit goal.
10. **Encoding and line endings**: keep the file's original codepage (often ISO8859-1/1252 on Windows) and CRLF if present. Do not convert to UTF-8 unless asked: it breaks accented characters and compilation.

## Quick section map (file order)

```
&ANALYZE-SUSPEND _VERSION-NUMBER AB_vXrY GUI [ADM2|ADM1]   ← header (+ optional "Procedure Description")
&ANALYZE-RESUME
/* Connected Databases ... */                               ← only if DB-aware
&Scoped-define WINDOW-NAME <win>
[DEFINE TEMP-TABLE RowObject {"x.i"}.  /  {adecomm/appserv.i} …]  ← generated per type
_UIB-CODE-BLOCK _CUSTOM _DEFINITIONS          ← EDITABLE: parameters, variables, temp-tables, includes
_UIB-PREPROCESSOR-BLOCK                       ← GENERATED: &Scoped-define for frames/browses/lists
Function Prototypes (_FUNCTION-FORWARD)       ← GENERATED from _FUNCTION blocks
Control Definitions                           ← GENERATED: DEFINE VAR <win>, menus, BUTTON, VARIABLE…VIEW-AS, RECTANGLE, IMAGE, QUERY, BROWSE, SmartObject h_ handles
Frame Definitions                             ← GENERATED: DEFINE FRAME … AT ROW/COL … WITH …
_PROCEDURE-SETTINGS                           ← GENERATED: Type / Allow / Frames / Other Settings
_CREATE-WINDOW                                ← GENERATED: CREATE WINDOW … ASSIGN …
[_XFTR …]                                     ← extensions/wizards (do not touch)
_CUSTOM _INCLUDED-LIB                         ← EDITABLE with care: {src/adm2/containr.i} etc.
_RUN-TIME-ATTRIBUTES                          ← GENERATED: /* SETTINGS FOR … */ + ASSIGN of attributes
_QUERY-BLOCK …                                ← GENERATED: query/browse metadata
Control Triggers (_CONTROL)                   ← EDITABLE: ON <event> OF <widget>
_CUSTOM _MAIN-BLOCK                           ← EDITABLE: main block
Internal Procedures (_PROCEDURE)              ← EDITABLE except specials (enable_UI, disable_UI, adm-create-objects…)
Functions (_FUNCTION)                         ← EDITABLE
```

Full detail and examples in `reference/anatomy.md` and `reference/anatomy-code-blocks.md`.

## Recommended workflow

1. **Identify the object type** from `_VERSION-NUMBER` (GUI/TTY, ADM1/ADM2), `&Scoped-define PROCEDURE-TYPE` and `Type:` in `_PROCEDURE-SETTINGS`. This decides which rules apply (basic window, dialog, SmartWindow, SDO, viewer, browser, structured `.p`, include `.i`).
2. **Locate the block** by its header `&ANALYZE-SUSPEND _UIB-CODE-BLOCK …` (search by widget, procedure or function name).
3. **Classify the change**:
   - Logic only (trigger, procedure, function, main block, definitions) ⇒ edit inside the block. Safe.
   - Visual/structural change (new widget, move, labels, formats, enable/disable, browse columns, query, SmartObjects, links) ⇒ ideally done in AppBuilder. If it must be done by hand, apply **every** piece described in `reference/recipes.md` so the rebuilt design matches.
4. **Validate**: the file must compile (`COMPILE x.w SAVE` or Check Syntax; the `compile-openedge-abl` skill can do this) and open in AppBuilder. Run the checklist in `reference/recipes.md`.

## Useful ABL context for these programs

- Standard window: `CREATE WIDGET-POOL.` in definitions; Main Block does `RUN enable_UI.` and `WAIT-FOR CLOSE OF THIS-PROCEDURE` when not persistent; `ON CLOSE OF THIS-PROCEDURE RUN disable_UI.`; `WINDOW-CLOSE` applies `"CLOSE":U` to `THIS-PROCEDURE`.
- Dialog: Main Block does `RUN enable_UI.` + `WAIT-FOR GO OF FRAME {&FRAME-NAME}.` inside `DO ON ERROR UNDO, LEAVE ON END-KEY UNDO, LEAVE`, then `RUN disable_UI.` Buttons `AUTO-GO` (OK) and `AUTO-END-KEY` (Cancel); `DEFAULT-BUTTON`/`CANCEL-BUTTON` in the frame `WITH` phrase. Return values via OUTPUT parameters assigned before GO.
- In triggers use `{&SELF-NAME}`, `{&FRAME-NAME}`, `{&WINDOW-NAME}`, `{&BROWSE-NAME}`, `{&OPEN-QUERY-<browse>}`, `{&OPEN-BROWSERS-IN-QUERY-<frame>}`, `{&ENABLED-OBJECTS}`, `{&DISPLAYED-OBJECTS}`, `{&List-1}`…`{&List-6}` instead of repeating lists by hand.
- Screen value vs variable: `ASSIGN fiName.` or `fiName:SCREEN-VALUE IN FRAME {&FRAME-NAME}`; `DISPLAY … WITH FRAME {&FRAME-NAME}.` Inside a trigger of the same frame `IN FRAME` is implicit; in internal procedures use `DO WITH FRAME {&FRAME-NAME}:` or `IN FRAME`.
- `RETURN NO-APPLY.` cancels the event's default action (validations in `LEAVE`, `CHOOSE`, `ROW-LEAVE`, `WINDOW-CLOSE`).
- ADM2: every object is a persistent procedure with properties (`get<Prop>`/`set<Prop>` via `{get …}`/`{set …}` or `DYNAMIC-FUNCTION('getX':U IN h)`), published events (`PUBLISH`/`SUBSCRIBE`) and overrides with `RUN SUPER.` See `reference/adm2.md` and `reference/adm2-objects.md`.
