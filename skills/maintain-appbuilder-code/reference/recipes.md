# Recipes for common changes

Each recipe lists **every** place to touch so that the file compiles now and AppBuilder rebuilds the same design later. Copy names, container names and formatting from the existing file.

## R1. Add or change a trigger

1. Find the widget's trigger group (`&Scoped-define SELF-NAME <widget>`). If the widget has no triggers yet, insert a new group in alphabetical position among the widgets of its frame, inside the Control Triggers section (before `&UNDEFINE SELF-NAME`):

```abl
&Scoped-define SELF-NAME btSave
&ANALYZE-SUSPEND _UIB-CODE-BLOCK _CONTROL btSave C-Win
ON CHOOSE OF btSave IN FRAME DEFAULT-FRAME /* Save */
DO:
  RUN saveData.
END.

/* _UIB-CODE-BLOCK-END */
&ANALYZE-RESUME
```

2. For a browse, also put `&Scoped-define BROWSE-NAME <browse>` before `SELF-NAME`.
3. One block per event. To add a second event to the same widget, add another block right after the first (no new `SELF-NAME` needed).
4. Window-level / frame-level events: `ON <EVENT> OF C-Win` / `ON <EVENT> OF FRAME f` (`ANYWHERE` for keystrokes from any child).

## R2. Add an internal procedure

```abl
&ANALYZE-SUSPEND _UIB-CODE-BLOCK _PROCEDURE saveData C-Win
PROCEDURE saveData :
/*------------------------------------------------------------------------------
  Purpose:     Save the screen data.
  Parameters:  <none>
  Notes:
------------------------------------------------------------------------------*/
  DO WITH FRAME {&FRAME-NAME}:
    ASSIGN {&DISPLAYED-OBJECTS}.
  END.
END PROCEDURE.

/* _UIB-CODE-BLOCK-END */
&ANALYZE-RESUME
```

Place it in the Internal Procedures section in alphabetical order. Add `_DB-REQUIRED` after the container name in DB-aware SDOs when the procedure accesses the database (and wrap nothing else: AppBuilder adds the `{&DB-REQUIRED-START/END}` lines). Add `PRIVATE` as `<special>` for a private procedure.

## R3. Add a function

1. Implementation in the Functions section (alphabetical):

```abl
&ANALYZE-SUSPEND _UIB-CODE-BLOCK _FUNCTION isValidCode C-Win
FUNCTION isValidCode RETURNS LOGICAL
  ( INPUT pcCode AS CHARACTER ) :
/*------------------------------------------------------------------------------
  Purpose:
    Notes:
------------------------------------------------------------------------------*/
  RETURN CAN-FIND(FIRST Item WHERE Item.ItemCode = pcCode).
END FUNCTION.

/* _UIB-CODE-BLOCK-END */
&ANALYZE-RESUME
```

2. Prototype in Function Prototypes (alphabetical), identical signature, ending `FORWARD.`:

```abl
&ANALYZE-SUSPEND _UIB-CODE-BLOCK _FUNCTION-FORWARD isValidCode C-Win
FUNCTION isValidCode RETURNS LOGICAL
  ( INPUT pcCode AS CHARACTER )  FORWARD.

/* _UIB-CODE-BLOCK-END */
&ANALYZE-RESUME
```

If the "Function Prototypes" header comment does not exist yet, add `/* ************************  Function Prototypes ********************** */` after the preprocessor block, and `/* ************************  Function Implementations ***************** */` before the first `_FUNCTION`.

## R4. Add a simple widget (fill-in, button, toggle, combo…) by hand

1. **Control Definitions**: add `DEFINE …` under "Definitions of the field level widgets", alphabetically (syntax in `widgets.md`).
2. **Frame Definitions**: add `<name> AT ROW r COL c [COLON-ALIGNED|NO-LABEL] [WIDGET-ID n]` in the `DEFINE FRAME` at the line matching the desired **tab order**. Check it does not overlap other widgets and fits the frame `SIZE` (enlarge frame and window `HEIGHT`/`WIDTH`/`VIRTUAL-*` in `_CREATE-WINDOW` if needed). If the frame uses `WIDGET-ID`, give a new unique id (increment by 2 from the highest).
3. **Preprocessor block**: append the name to `ENABLED-OBJECTS` (if enabled) and to `DISPLAYED-OBJECTS` (if it is a displayable variable: fill-in, combo, toggle, radio-set, editor, selection-list, slider; buttons, rectangles, images and browses are only in `ENABLED-OBJECTS`). Add to `List-n` if needed.
4. **Runtime Attributes**: add `/* SETTINGS FOR <TYPE> <name> IN FRAME <frame> … */` only if it has non-default flags (`NO-ENABLE`, `NO-DISPLAY`, list numbers, alignment…), plus `ASSIGN` lines for runtime attributes (`READ-ONLY`, `HIDDEN`, …). Keep entries sorted by widget name.
5. **enable_UI**: add the widget to the `DISPLAY … WITH FRAME` and/or `ENABLE … WITH FRAME` statements (or verify they use the lists). AppBuilder regenerates this, but the compiled code needs it now.
6. **Triggers**: as in R1.

## R5. Remove a widget

Delete it from all places: Control Definitions, `DEFINE FRAME`, `ENABLED-OBJECTS`/`DISPLAYED-OBJECTS`/`List-n`, Runtime Attributes (`SETTINGS FOR` and `ASSIGN` lines, `BROWSE-TAB` if a browse), `enable_UI`, its trigger blocks (and the `&Scoped-define SELF-NAME` line), popup menus referencing it, and every reference in user code (search the whole file for the name, including `:SCREEN-VALUE`, `{&…}`, `IN FRAME`).

## R6. Rename a widget

Same places as R5, plus the trigger block header (`_CONTROL <name>`) and `ON … OF <name>`. Search case-insensitively for whole-word occurrences. For browses also rename every `<prefix>-<browse>` preprocessor (`OPEN-QUERY-`, `FIELDS-IN-QUERY-`…), the `_QUERY-BLOCK BROWSE <name>` header and closing comment, and `OPEN-BROWSERS-IN-QUERY-<frame>` content.

## R7. Change label, format, size or position

- Variable widget: change `LABEL`/`FORMAT`/`SIZE` in its `DEFINE`; position in `DEFINE FRAME`. The `/* label */` comment on its trigger headers will be refreshed by AppBuilder (you may update it for consistency).
- DB field in a frame: change the attribute lines under the field in `DEFINE FRAME`; if it now differs from the dictionary, also add the `EXP-LABEL`/`EXP-FORMAT`/`EXP-HELP` token in its `SETTINGS FOR` comment.
- Browse column: see R9.
- Window title: `TITLE` in `_CREATE-WINDOW`. Dialog title: `TITLE` in the dialog `DEFINE FRAME`.

## R8. Make a widget initially disabled / hidden / read-only

- Disabled after `enable_UI`: remove it from `ENABLED-OBJECTS` (or `ENABLED-FIELDS`), add token `NO-ENABLE` to its `SETTINGS FOR` comment (create the comment if missing), and remove it from the `ENABLE` statement in `enable_UI`.
- Hidden: `ASSIGN <name>:HIDDEN IN FRAME <frame> = TRUE.` in Runtime Attributes.
- Read-only (fill-in/editor): `ASSIGN <name>:READ-ONLY IN FRAME <frame> = TRUE.` in Runtime Attributes.
- Alternative that never fights the generator: leave the design untouched and set `SENSITIVE`/`HIDDEN`/`READ-ONLY` in user code after `RUN enable_UI` (Main Block) or in `initializeObject`/`enableFields` overrides.

## R9. Change a browse

- **Freeform**: edit the `_DISPLAY-FIELDS … _FREEFORM` block (columns, `ENABLE` list) and the `_START_FREEFORM` query text; then update `FIELDS-IN-QUERY-<b>`, `ENABLED-FIELDS-IN-QUERY-<b>`, `QUERY-STRING-<b>`, `OPEN-QUERY-<b>` (and `TABLES-IN-QUERY-…` if tables change).
- **Query Builder**: update in sync the `_QUERY-BLOCK` (`_TblList`, `_Where[n]`, `_OrdList`, `_FldNameList[i]` with its attribute line), `DEFINE QUERY`, `DEFINE BROWSE … DISPLAY … ENABLE …`, and all query preprocessors (details in `queries-browse.md` §3). Renumber `_FldNameList[i]` consecutively.
- Enabled browse columns need `ENABLE` in the browse definition and usually a `ROW-LEAVE` trigger to assign/save, unless the browse uses `NO-ASSIGN` with manual handling.

## R10. Add a new database table/field to a frame (non-browse)

Prefer AppBuilder. By hand: add the field to `DEFINE FRAME` with its attributes, add it to `ENABLED-FIELDS`/`DISPLAYED-FIELDS` (and `ENABLED-TABLES`/`DISPLAYED-TABLES`, `FIRST-…`), ensure a record is available before `enable_UI` displays it (frame query, external table, or `FIND` in user code), ensure the DB is in `Connected Databases`, and update `enable_UI` (`IF AVAILABLE <table> THEN DISPLAY … WITH FRAME …`).

## R11. ADM2: add a field shown in a viewer

1. SDO: add the column (Query Builder fields → `_FldNameList` in `_QUERY-BLOCK QUERY Query-Main`, plus `DATA-FIELDS`, `DATA-FIELDS-IN-<table>`, `ENABLED-FIELDS`… preprocessors) — preferably in AppBuilder, because saving the SDO regenerates the `DATA-FIELD-DEFS` include.
2. Viewer: add `RowObject.<field> AT ROW … COL … COLON-ALIGNED` (+ `VIEW-AS`/`SIZE`) to `DEFINE FRAME F-Main`; add it to `ENABLED-FIELDS` and `DISPLAYED-FIELDS`.
3. Recompile the SDO, the viewer and every other object including the `.i`.

## R12. ADM2: add custom logic

- On startup → override `initializeObject` (after `RUN SUPER.`).
- On row change in a viewer/browser → override `displayFields` or `dataAvailable`.
- Before/after save → viewer `updateRecord` override; or SDO validation hooks (`<field>Validate`, `rowObjectValidate`, `*TransValidate`).
- On close → override `destroyObject` or `exitObject`.
- Toolbar/menu action → button trigger in the container calling the target object (`RUN <method> IN h_obj.`) or `PUBLISH`.
- Do **not** put this logic in `adm-create-objects`.

## R13. Create a new object from scratch (without AppBuilder)

Copy the closest template structure (basic Window, Dialog, SmartWindow, SDO, viewer — see `anatomy.md`, `anatomy-code-blocks.md`, `adm2.md` and `adm2-objects.md`) and keep every marker, the Procedure Settings `Type:` and the class include. Use AppBuilder-style default names (`C-Win`/`DEFAULT-FRAME`, `Dialog-Frame`, `wWin`/`fMain`, `dTables`/`Query-Main`, `vTableWin`/`F-Main`). Open it in AppBuilder at the first opportunity to let it normalize the file.

## Final checklist

- [ ] Every `&ANALYZE-SUSPEND` has its `&ANALYZE-RESUME`; every `_UIB-CODE-BLOCK` ends with `/* _UIB-CODE-BLOCK-END */` + `&ANALYZE-RESUME`.
- [ ] No business logic outside editable blocks; no manual edits left inside `enable_UI`/`disable_UI`/`adm-create-objects` that you expect to persist.
- [ ] Each widget name is consistent across DEFINE, DEFINE FRAME, preprocessor lists, Runtime Attributes, `enable_UI` and triggers.
- [ ] Each `_FUNCTION` has a matching `_FUNCTION-FORWARD`.
- [ ] Browse/query metadata (`_QUERY-BLOCK`) agrees with `DEFINE QUERY`, `DEFINE BROWSE` and query preprocessors.
- [ ] Widgets fit inside their frame; frame fits the window/dialog; tab order (DEFINE FRAME order, `BROWSE-TAB`) is as intended.
- [ ] ADM2 instance-property strings keep their `CHR(3)`/`CHR(4)` bytes intact.
- [ ] `.wrx` companion untouched and next to the `.w`; SDO include regenerated and dependents recompiled.
- [ ] Original encoding and line endings preserved.
- [ ] The file compiles (`COMPILE <file> SAVE.` / Check Syntax) with the right PROPATH and databases connected, and opens in AppBuilder.
