# Static widgets in AppBuilder files

Every widget drawn in AppBuilder appears in **three or four places** that must agree:

1. **Control Definitions**: `DEFINE <type> <name> …` (except DB fields and text literals, which are defined inside the frame).
2. **Frame Definitions**: `<name> AT ROW r COL c [COLON-ALIGNED|NO-LABEL] [WIDGET-ID n]` inside `DEFINE FRAME`.
3. **Preprocessors**: `ENABLED-OBJECTS` / `DISPLAYED-OBJECTS` (or `ENABLED-FIELDS` / `DISPLAYED-FIELDS` for DB fields) and, if applicable, `List-n`.
4. **Runtime Attributes**: `/* SETTINGS FOR <TYPE> <name> IN FRAME <frame> … */` when it has non-default flags, plus `ASSIGN` of runtime attributes.

Plus **Control Triggers** if it has triggers.

## Default naming

AppBuilder names `BUTTON-1`, `FILL-IN-1`, `COMBO-BOX-1`, `TOGGLE-1`, `RADIO-SET-1`, `EDITOR-1`, `SELECTION-LIST-1`, `SLIDER-1`, `RECT-1`, `IMAGE-1`, `BROWSE-1`, `FRAME-A`/`DEFAULT-FRAME`, `CtrlFrame` (OCX). Many teams use prefixes (`bt`, `fi`, `co`, `tg`, `rs`, `ed`, `sl`, `br`). Follow the file's convention.

Names are unique within the procedure. DB fields are named `table.field` (or `RowObject.field` in ADM2 viewers).

## Control Definitions syntax by type

Geometry is in character units: `SIZE <width> BY <height>` (decimals allowed, usually 2). Standard buttons 15 BY 1.14; fill-ins height 1; toggles height .81.

### BUTTON

```abl
DEFINE BUTTON btOK AUTO-GO
     LABEL "OK"
     SIZE 15 BY 1.14
     BGCOLOR 8 .

DEFINE BUTTON btNew
     IMAGE-UP FILE "img/new.bmp":U
     IMAGE-INSENSITIVE FILE "img/new-d.bmp":U NO-FOCUS FLAT-BUTTON
     LABEL "New"
     SIZE 5 BY 1.14 TOOLTIP "Create record".
```

Options: `AUTO-GO`, `AUTO-END-KEY`, `DEFAULT`, `NO-FOCUS`, `FLAT-BUTTON`, `NO-CONVERT-3D-COLORS`, `IMAGE-UP/IMAGE-DOWN/IMAGE-INSENSITIVE FILE "…"`, `TOOLTIP`, `FONT n`, `BGCOLOR/FGCOLOR n`.

### FILL-IN (variable)

```abl
DEFINE VARIABLE fiName AS CHARACTER FORMAT "X(40)":U
     LABEL "Name"
     VIEW-AS FILL-IN
     SIZE 42 BY 1 TOOLTIP "Customer name" NO-UNDO.

DEFINE VARIABLE fiDate AS DATE FORMAT "99/99/9999":U
     LABEL "Date"
     VIEW-AS FILL-IN
     SIZE 12 BY 1 NO-UNDO.

DEFINE VARIABLE fiAmount AS DECIMAL FORMAT "->>>,>>>,>>9.99":U INITIAL 0
     LABEL "Amount"
     VIEW-AS FILL-IN
     SIZE 16 BY 1 NO-UNDO.
```

Options: `INITIAL`, `HELP "…"`, `NATIVE`, `BGCOLOR`, `FGCOLOR`, `FONT`, `DROP-TARGET`, `CONTEXT-HELP-ID n`, `AUTO-RETURN`, `BLANK`, `PASSWORD-FIELD`. `NO-UNDO` always last.

### COMBO-BOX

```abl
DEFINE VARIABLE coStatus AS CHARACTER FORMAT "X(256)":U INITIAL "A"
     LABEL "Status"
     VIEW-AS COMBO-BOX INNER-LINES 5
     LIST-ITEM-PAIRS "Active","A",
                     "Inactive","I"
     DROP-DOWN-LIST
     SIZE 20 BY 1 NO-UNDO.

DEFINE VARIABLE coCountry AS CHARACTER FORMAT "X(256)":U
     VIEW-AS COMBO-BOX SORT INNER-LINES 10
     LIST-ITEMS "Spain","France"
     DROP-DOWN
     SIZE 30 BY 1 NO-UNDO.
```

Modes: `SIMPLE`, `DROP-DOWN`, `DROP-DOWN-LIST`. If the combo is loaded at runtime, AppBuilder usually keeps a dummy item (`LIST-ITEMS "Item 1"` / `LIST-ITEM-PAIRS "Item 1","0"`); `INITIAL` must then be a valid list value or `?`. A non-comma delimiter is generated in Runtime Attributes: `coX:DELIMITER IN FRAME f = "|"`.

### TOGGLE-BOX

```abl
DEFINE VARIABLE tgActive AS LOGICAL INITIAL yes
     LABEL "Active"
     VIEW-AS TOGGLE-BOX
     SIZE 12 BY .81 NO-UNDO.
```

### RADIO-SET

```abl
DEFINE VARIABLE rsType AS CHARACTER INITIAL "C"
     VIEW-AS RADIO-SET HORIZONTAL
     RADIO-BUTTONS
          "Customer", "C":U,
"Supplier", "S":U
     SIZE 30 BY 1 NO-UNDO.
```

`HORIZONTAL`/`VERTICAL` (vertical by default). Each item value has the variable's type (`1`, `"A":U`, `yes`, `?`). AppBuilder writes items from the 2nd one without indentation: that is normal.

### EDITOR

```abl
DEFINE VARIABLE edNotes AS CHARACTER
     VIEW-AS EDITOR SCROLLBAR-VERTICAL
     SIZE 60 BY 4 NO-UNDO.

DEFINE VARIABLE edLarge AS LONGCHAR
     VIEW-AS EDITOR NO-WORD-WRAP SCROLLBAR-HORIZONTAL SCROLLBAR-VERTICAL LARGE
     SIZE 80 BY 10 NO-UNDO.
```

`READ-ONLY`, `AUTO-INDENT`, `AUTO-RESIZE`, `RETURN-INSERTED` are set in Runtime Attributes (`ASSIGN edNotes:READ-ONLY IN FRAME f = TRUE.`).

### SELECTION-LIST

```abl
DEFINE VARIABLE slItems AS CHARACTER
     VIEW-AS SELECTION-LIST MULTIPLE SORT SCROLLBAR-VERTICAL
     LIST-ITEMS "A","B"
     SIZE 30 BY 6 NO-UNDO.
```

`SINGLE`/`MULTIPLE`, `NO-DRAG`, `LIST-ITEM-PAIRS`.

### SLIDER

```abl
DEFINE VARIABLE slLevel AS INTEGER INITIAL 1
     VIEW-AS SLIDER MIN-VALUE 1 MAX-VALUE 10 HORIZONTAL
     TIC-MARKS BOTTOM FREQUENCY 1
     SIZE 30 BY 1.91 NO-UNDO.
```

### RECTANGLE / IMAGE / TEXT

```abl
DEFINE RECTANGLE RECT-1
     EDGE-PIXELS 2 GRAPHIC-EDGE  NO-FILL
     SIZE 78 BY 3.5.

DEFINE IMAGE IMAGE-1
     FILENAME "img/logo.bmp":U
     STRETCH-TO-FIT
     SIZE 10 BY 2.
```

A text literal has **no** DEFINE: it goes inside the frame:

```abl
     "General data" VIEW-AS TEXT
          SIZE 18 BY .62 AT ROW 1.24 COL 3
```

A named text (to change it at runtime) is a variable `VIEW-AS TEXT`.

### LIKE variables

If a variable is `LIKE table.field`, Runtime Attributes carry `LIKE = db.table.field` and, if the size is overridden, `EXP-SIZE`.

### Menus

```abl
DEFINE SUB-MENU m_File
       MENU-ITEM m_New          LABEL "&New"          ACCELERATOR "CTRL-N"
       RULE
       MENU-ITEM m_Exit         LABEL "E&xit"         .

DEFINE SUB-MENU m_Options
       MENU-ITEM m_AutoSave     LABEL "Auto save"
              TOGGLE-BOX.

DEFINE MENU MENU-BAR-C-Win MENUBAR
       SUB-MENU  m_File         LABEL "&File"
       SUB-MENU  m_Options      LABEL "&Options"      .

DEFINE MENU POPUP-MENU-brCustomers
       MENU-ITEM m_Edit         LABEL "Edit"          .
```

- SUB-MENUs are defined before the menu that uses them.
- Menubar: `ASSIGN {&WINDOW-NAME}:MENUBAR = MENU MENU-BAR-C-Win:HANDLE.` in `_CREATE-WINDOW`.
- Popup: in Runtime Attributes `ASSIGN <widget>:POPUP-MENU IN FRAME f = MENU POPUP-MENU-<widget>:HANDLE.` (or `FRAME f:POPUP-MENU = …`).
- Trigger: `ON CHOOSE OF MENU-ITEM m_Exit /* Exit */` (preceded by `&Scoped-define SELF-NAME m_Exit`).
- State: `MENU-ITEM m_AutoSave:CHECKED IN MENU MENU-BAR-C-Win`.

### OCX / ActiveX controls

```abl
/* Definitions of handles for OCX Containers                            */
DEFINE VARIABLE CtrlFrame AS WIDGET-HANDLE NO-UNDO.
DEFINE VARIABLE chCtrlFrame AS COMPONENT-HANDLE NO-UNDO.
```

They are created in a `_CREATE-DYNAMIC` section (`CREATE CONTROL-FRAME CtrlFrame ASSIGN FRAME = FRAME f:HANDLE ROW … COLUMN … HEIGHT … WIDTH … WIDGET-ID … HIDDEN = no SENSITIVE = yes.` + comment `/* CtrlFrame OCXINFO:CREATE-CONTROL from: {CLSID} type: <Type> */` + `MOVE-AFTER` for tab order) and loaded in `control_load` (`_CONTROL-LOAD`), which locates the `.wrx` with `SEARCH` and calls `LoadControls`. OCX events: `PROCEDURE CtrlFrame.<Control>.<Event> .` Design-time properties live in the binary `.wrx`: they cannot be changed by editing the `.w`; change them at runtime (`chCtrlFrame:<Control>:<Prop> = …` after `control_load`, typically in `initialize-controls` or the main block).

## DEFINE FRAME

```abl
DEFINE FRAME fMain
     Customer.CustNum AT ROW 1.24 COL 14 COLON-ALIGNED
          LABEL "Customer" FORMAT ">>>>9"
          VIEW-AS FILL-IN
          SIZE 9 BY 1
     Customer.Name AT ROW 2.43 COL 14 COLON-ALIGNED
          VIEW-AS FILL-IN
          SIZE 32 BY 1
     fiSearch AT ROW 1.24 COL 52 COLON-ALIGNED
     btSearch AT ROW 1.14 COL 70
     rsType AT ROW 3.62 COL 16 NO-LABEL
     RECT-1 AT ROW 1 COL 1
    WITH 1 DOWN NO-BOX KEEP-TAB-ORDER OVERLAY
         SIDE-LABELS NO-UNDERLINE THREE-D
         AT COL 1 ROW 1
         SIZE 80 BY 16
         DEFAULT-BUTTON btOK CANCEL-BUTTON btCancel.
```

- `COLON-ALIGNED`: COL is the position of the label colon (fill-ins and combos with side labels). Without it, COL is the widget's left edge (`NO-LABEL` when there is no label).
- Attributes of DB fields that differ from the dictionary are written under the field (`LABEL`, `FORMAT`, `HELP`, `VIEW-AS …`, `SIZE`, `BGCOLOR`…). Those matching the dictionary are omitted (viewer frames often carry `USE-DICT-EXPS`).
- Common `WITH` options: `1 DOWN`, `NO-BOX`, `KEEP-TAB-ORDER`, `OVERLAY`, `SIDE-LABELS`, `NO-UNDERLINE`, `THREE-D`, `AT COL c ROW r`, `SIZE w BY h`, `SCROLLABLE`, `VIEW-AS DIALOG-BOX`, `TITLE "…"`, `DEFAULT-BUTTON`, `CANCEL-BUTTON`, `NO-LABELS`, `NO-VALIDATE`, `NO-AUTO-VALIDATE`, `USE-DICT-EXPS`, `FONT`, `BGCOLOR`, `DROP-TARGET`, `WIDGET-ID`.
- Dialogs: `WITH VIEW-AS DIALOG-BOX KEEP-TAB-ORDER SIDE-LABELS NO-UNDERLINE THREE-D SCROLLABLE TITLE "…" DEFAULT-BUTTON … CANCEL-BUTTON …`, often ending with `SPACE(x) SKIP(y)` which fixes the size; Runtime Attributes set `FRAME Dialog-Frame:SCROLLABLE = FALSE`.
- Frame inside a frame: defined separately and re-parented in Runtime Attributes (`ASSIGN FRAME fDetail:FRAME = FRAME fMain:HANDLE.`). Tab order between frames is generated with `MOVE-BEFORE-TAB-ITEM`/`MOVE-AFTER-TAB-ITEM` using the `XXTABVALXX` variable and the `/* END-ASSIGN-TABS */` comment.

## Runtime Attributes (`_RUN-TIME-ATTRIBUTES`)

Metadata comment format (AppBuilder reads it back):

```
/* SETTINGS FOR <TYPE> <name> [IN FRAME <frame>]
   <space-separated tokens>                                             */
```

The text is padded with spaces up to column 72 before `*/`.

**Window** (`SETTINGS FOR WINDOW w`): `VISIBLE` | `NOT-VISIBLE`, then `,<label-attr>`, `,RUN-PERSISTENT`, and list numbers `1`…`6`. E.g. `VISIBLE,,RUN-PERSISTENT`.

**Frame / Dialog-box** (`SETTINGS FOR FRAME f` / `DIALOG-BOX f`):

| Token | Meaning |
|---|---|
| `NOT-VISIBLE` | Not viewed by `enable_UI` |
| `EXP-POSITION` | Explicit position |
| `FRAME-NAME` | The designated frame (`{&FRAME-NAME}`) |
| `SHARED` | Shared frame |
| `UNDERLINE` | Labels underlined |
| `Size-to-Fit` | Size to fit |
| `1`…`6` | Member of List-n |
| `CUSTOM` or other | Tabbing mode other than DEFAULT |

**Widget** (`SETTINGS FOR FILL-IN fiX IN FRAME f`, also `BUTTON`, `COMBO-BOX`, `TOGGLE-BOX`, `RADIO-SET`, `EDITOR`, `SELECTION-LIST`, `SLIDER`, `RECTANGLE`, `IMAGE`, `TEXT-LITERAL "text"`):

| Token | Meaning |
|---|---|
| `NO-DISPLAY` | Excluded from `DISPLAYED-OBJECTS`/`DISPLAYED-FIELDS` |
| `NO-ENABLE` | Excluded from `ENABLED-OBJECTS`/`ENABLED-FIELDS` (stays disabled after `enable_UI`) |
| `SHARED` | Shared variable |
| `ALIGN-L` / `ALIGN-R` / `ALIGN-C` | Label alignment differs from default (fill-in/combo default C = colon-aligned; others L) |
| `USER` | User-defined |
| `1`…`6` | Member of List-n |
| `LIKE = db.table.field` | LIKE variable |
| `DEF-LABEL` / `DEF-FORMAT` / `DEF-HELP` | Variable takes label/format/help from the dictionary (LIKE) |
| `EXP-LABEL` / `EXP-FORMAT` / `EXP-HELP` | DB field with explicit (non-dictionary) label/format/help |
| `VIEW-AS` | DB field uses the dictionary VIEW-AS |
| `EXP-SIZE` | Explicit size on a LIKE variable |
| `LABEL "text:attr"` | Keeps the label when the frame has NO-LABELS |

A widget with all defaults (visible, enabled, standard alignment, no lists) has **no** `SETTINGS FOR` comment.

Generated runtime assignments (an `ASSIGN … .` after the comment):

```abl
ASSIGN
       edNotes:READ-ONLY IN FRAME fMain        = TRUE
       edNotes:RETURN-INSERTED IN FRAME fMain  = TRUE.
ASSIGN
       fiAux:HIDDEN IN FRAME fMain           = TRUE.
ASSIGN
       brCustomers:COLUMN-RESIZABLE IN FRAME fMain       = TRUE
       brCustomers:COLUMN-MOVABLE IN FRAME fMain         = TRUE.
ASSIGN
       btX:PRIVATE-DATA IN FRAME fMain     =
                "private data".
```

Attributes that go here: `AUTO-INDENT`, `AUTO-RESIZE`, `HIDDEN`, `MANUAL-HIGHLIGHT`, `SELECTABLE`, `SELECTED`, `MOVABLE`, `RESIZABLE`, `READ-ONLY`, `RETURN-INSERTED`, `POPUP-MENU`, `PRIVATE-DATA`, `DELIMITER`, `DROP-TARGET` (DB fields), `VISIBLE = FALSE` (removed from a layout), browse `COLUMN-RESIZABLE`/`COLUMN-MOVABLE`/`ROW-RESIZABLE`/`ALLOW-COLUMN-SEARCHING`/`MAX-DATA-GUESS`/`SEPARATOR-FGCOLOR`, browse columns (`<table>.<field>:VISIBLE IN BROWSE b = FALSE`…). Frames: `SCROLLABLE = FALSE`, `HIDDEN = TRUE`, `HEIGHT/WIDTH` (scrollable), `SENSITIVE = FALSE`, `POPUP-MENU`, explicit `ROW/COLUMN` or `X/Y`.

Browse tab order: `/* BROWSE-TAB <browse> <previous-widget> <frame> */` (or `1` when it is first). It is metadata: keep it consistent if you move the browse in `DEFINE FRAME`.

Typical end for a window: `IF SESSION:DISPLAY-TYPE = "GUI":U AND VALID-HANDLE(C-Win) THEN C-Win:HIDDEN = no.` (`yes` in SmartWindows, which are shown after initialization).

## Alternate layouts

Objects with several layouts ("Master Layout" + e.g. "Standard Character") generate a procedure with `CASE {&WINDOW-NAME}-layout:` / `WHEN "<layout>"` that adjusts geometry. It is generated: do not edit by hand; position changes go in the Master Layout (DEFINE FRAME).
