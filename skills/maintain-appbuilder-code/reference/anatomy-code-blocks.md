# Anatomy of an AppBuilder file (part 2): settings, code blocks, .p/.i files

Continues `anatomy.md` (marker grammar and sections 2.1 to 2.6).

## 2. Sections in order (continued)

### 2.7 Procedure Settings — generated

```abl
&ANALYZE-SUSPEND _PROCEDURE-SETTINGS
/* Settings for THIS-PROCEDURE
   Type: Window
   Allow: Basic,Browse,DB-Fields,Window,Query
   Container Links: ...
   Frames: 0
   Add Fields to: Neither
   Other Settings: COMPILE
 */
&ANALYZE-RESUME _END-PROCEDURE-SETTINGS
```

- `Type:` object type (with ` Template` appended when the file is a template).
- `Allow:` which objects can be drawn (`Basic`, `Browse`, `DB-Fields`, `Window`, `Query`, `Smart`).
- `Frames:` maximum number of frames (`0` = no frames, e.g. SDO or structured `.p`).
- `Add Fields to:` `Neither`, `Frame-Query`, `External-Tables`…
- `Other Settings:` tokens: `COMPILE` (compile on save), `PERSISTENT-ONLY` (must be `RUN … PERSISTENT`), `APPSERVER` (AppServer-aware), `DB-AWARE`, `CODE-ONLY` (no UI), `HTML-ONLY` (WebSpeed).
- In SDOs/`PERSISTENT-ONLY` objects there may be code after the comment (`IF NOT THIS-PROCEDURE:PERSISTENT …` check); it is generated.

### 2.8 Create Window — generated

```abl
&ANALYZE-SUSPEND _CREATE-WINDOW
IF SESSION:DISPLAY-TYPE = "GUI":U THEN
  CREATE WINDOW C-Win ASSIGN
         HIDDEN             = YES
         TITLE              = "Customers"
         HEIGHT             = 16
         WIDTH              = 80
         MAX-HEIGHT         = 16
         MAX-WIDTH          = 80
         VIRTUAL-HEIGHT     = 16
         VIRTUAL-WIDTH      = 80
         RESIZE             = yes
         SCROLL-BARS        = no
         STATUS-AREA        = no
         BGCOLOR            = ?
         FGCOLOR            = ?
         KEEP-FRAME-Z-ORDER = yes
         THREE-D            = yes
         MESSAGE-AREA       = no
         SENSITIVE          = yes.
ELSE {&WINDOW-NAME} = CURRENT-WINDOW.

ASSIGN {&WINDOW-NAME}:MENUBAR    = MENU MENU-BAR-C-Win:HANDLE.
&IF '{&WINDOW-SYSTEM}' NE 'TTY' &THEN
IF NOT C-Win:LOAD-ICON("images/app.ico":U) THEN
    MESSAGE "Unable to load icon: images/app.ico"
            VIEW-AS ALERT-BOX WARNING BUTTONS OK.
&ENDIF
/* END WINDOW DEFINITION                                                */
&ANALYZE-RESUME
```

- Not present in dialogs (the window is the `DIALOG-BOX` frame itself).
- In SDOs/viewers/SmartFrames it appears as a **comment** `/* DESIGN Window definition (used by the UIB) CREATE WINDOW … */`: it only stores the design size.
- To change title, size, icon or menubar of the window edit here. The `/* title */` comment in window trigger headers is regenerated automatically.

### 2.9 XFTR — do not touch

```abl
&ANALYZE-SUSPEND _UIB-CODE-BLOCK _XFTR "SmartWindowCues" wWin _INLINE
/* Actions: ... */
/* ...text... */
/* _UIB-CODE-BLOCK-END */
&ANALYZE-RESUME
```

AppBuilder extensions (cue cards, wizards, "Definition Comments Wizard", "Update-Object-Version", "Foreign Keys", "Advanced Query Options"…). Preserve as-is. They can appear in several places (after definitions, Control Definitions, Runtime Attributes…); do not move them.

### 2.10 Included Libraries — editable with care

```abl
&ANALYZE-SUSPEND _UIB-CODE-BLOCK _CUSTOM _INCLUDED-LIB wWin
/* ************************* Included-Libraries *********************** */

{src/adm2/containr.i}

/* _UIB-CODE-BLOCK-END */
&ANALYZE-RESUME
```

Holds the object-class include (ADM2: `containr.i`, `data.i`, `viewer.i`, `browser.i`, `field.i`, `visual.i`, `smart.i`…; ADM1: `src/adm/method/*.i`). You may add your own library includes after it; never remove the class include.

### 2.11 Runtime Attributes — generated

```abl
&ANALYZE-SUSPEND _RUN-TIME-ATTRIBUTES
/* SETTINGS FOR WINDOW C-Win
  VISIBLE,,RUN-PERSISTENT                                               */
/* SETTINGS FOR FRAME DEFAULT-FRAME
   FRAME-NAME                                                           */
/* BROWSE-TAB brCustomers btSearch DEFAULT-FRAME */
ASSIGN
       brCustomers:COLUMN-RESIZABLE IN FRAME DEFAULT-FRAME       = TRUE.

/* SETTINGS FOR FILL-IN fiTotal IN FRAME DEFAULT-FRAME
   NO-ENABLE 1                                                          */
ASSIGN
       edNotes:READ-ONLY IN FRAME DEFAULT-FRAME        = TRUE.

IF SESSION:DISPLAY-TYPE = "GUI":U AND VALID-HANDLE(C-Win)
THEN C-Win:HIDDEN = no.

/* _RUN-TIME-ATTRIBUTES-END */
&ANALYZE-RESUME
```

The `/* SETTINGS FOR … */` comments **are metadata AppBuilder reads back** (display/enable flags, alignment, lists…). Tokens in `widgets.md` §Runtime Attributes.

### 2.12 Query blocks — generated

One per browse, query or frame with a query. Format in `queries-browse.md`.

### 2.13 Control Triggers — editable

```abl
/* ************************  Control Triggers  ************************ */

&Scoped-define SELF-NAME C-Win
&ANALYZE-SUSPEND _UIB-CODE-BLOCK _CONTROL C-Win C-Win
ON WINDOW-CLOSE OF C-Win /* Customers */
DO:
  APPLY "CLOSE":U TO THIS-PROCEDURE.
  RETURN NO-APPLY.
END.

/* _UIB-CODE-BLOCK-END */
&ANALYZE-RESUME


&Scoped-define BROWSE-NAME brCustomers
&Scoped-define SELF-NAME brCustomers
&ANALYZE-SUSPEND _UIB-CODE-BLOCK _CONTROL brCustomers C-Win
ON VALUE-CHANGED OF brCustomers IN FRAME DEFAULT-FRAME
DO:
  RUN showDetail.
END.

/* _UIB-CODE-BLOCK-END */
&ANALYZE-RESUME


&Scoped-define SELF-NAME btExit
&ANALYZE-SUSPEND _UIB-CODE-BLOCK _CONTROL btExit C-Win
ON CHOOSE OF btExit IN FRAME DEFAULT-FRAME /* Exit */
DO:
  APPLY "CLOSE":U TO THIS-PROCEDURE.
END.

/* _UIB-CODE-BLOCK-END */
&ANALYZE-RESUME


&UNDEFINE SELF-NAME
```

Rules:
- Before the first trigger of each widget: `&Scoped-define SELF-NAME <widget>`; for browses also `&Scoped-define BROWSE-NAME <browse>`. After the last trigger: `&UNDEFINE SELF-NAME`. With more than one browse, the first one is restored at the end (`&Scoped-define BROWSE-NAME <first-browse>`).
- Order: window, frames, then widgets (grouped by frame) alphabetically by name; within a widget, one block per event.
- Header: `ON <EVENT> OF <widget> IN FRAME <frame> /* <label> */` (`IN FRAME` does not apply to the window or to the frame itself: `ON … OF FRAME <frame>`). Several events with `OR`: `ON CHOOSE OF btHelp IN FRAME f OR HELP OF FRAME {&FRAME-NAME}`. `ANYWHERE` for frame/window events.
- Menus: `ON CHOOSE OF MENU-ITEM m_Exit /* Exit */`.
- Enabled browse columns: `ON LEAVE OF <table>.<field> IN BROWSE <browse>`.
- OCX events: `PROCEDURE CtrlFrame.<Control>.<Event> .` as a `_PROCEDURE` with special `OCX.<Event>`.
- Body is `DO: … END.` (or a single statement). The `/* label */` comment is regenerated by AppBuilder.

### 2.14 Main Block — editable

Basic window:

```abl
&ANALYZE-SUSPEND _UIB-CODE-BLOCK _CUSTOM _MAIN-BLOCK C-Win

/* ***************************  Main Block  *************************** */

ASSIGN CURRENT-WINDOW                = {&WINDOW-NAME}
       THIS-PROCEDURE:CURRENT-WINDOW = {&WINDOW-NAME}.

ON CLOSE OF THIS-PROCEDURE
   RUN disable_UI.

PAUSE 0 BEFORE-HIDE.

MAIN-BLOCK:
DO ON ERROR   UNDO MAIN-BLOCK, LEAVE MAIN-BLOCK
   ON END-KEY UNDO MAIN-BLOCK, LEAVE MAIN-BLOCK:
  RUN enable_UI.
  /* your own initialization here */
  IF NOT THIS-PROCEDURE:PERSISTENT THEN
    WAIT-FOR CLOSE OF THIS-PROCEDURE.
END.

/* _UIB-CODE-BLOCK-END */
&ANALYZE-RESUME
```

SmartWindow: `{src/adm2/windowmn.i}`; SmartDialog: `{src/adm2/dialogmn.i}`; SDO: `&IF DEFINED(UIB_IS_RUNNING) <> 0 &THEN RUN initializeObject. &ENDIF`; viewers/SmartFrames: similar block with `UIB_IS_RUNNING`. Custom initialization of Smart objects belongs in an `initializeObject` override, not in the main block.

### 2.15 Internal Procedures and Functions — editable (except specials)

```abl
/* **********************  Internal Procedures  *********************** */

&ANALYZE-SUSPEND _UIB-CODE-BLOCK _PROCEDURE showDetail C-Win
PROCEDURE showDetail :
/*------------------------------------------------------------------------------
  Purpose:
  Parameters:  <none>
  Notes:
------------------------------------------------------------------------------*/
  DO WITH FRAME {&FRAME-NAME}:
    ...
  END.
END PROCEDURE.

/* _UIB-CODE-BLOCK-END */
&ANALYZE-RESUME

/* ************************  Function Implementations ***************** */

&ANALYZE-SUSPEND _UIB-CODE-BLOCK _FUNCTION getTotal C-Win
FUNCTION getTotal RETURNS DECIMAL
  ( INPUT piCustomer AS INTEGER ) :
/*------------------------------------------------------------------------------
  Purpose:
    Notes:
------------------------------------------------------------------------------*/
  RETURN 0.0.
END FUNCTION.

/* _UIB-CODE-BLOCK-END */
&ANALYZE-RESUME
```

- Procedures and functions are written in alphabetical order (not required to compile; AppBuilder reorders on save).
- Declaration line is `PROCEDURE <name> :` (space before `:`); function is `FUNCTION <n> RETURNS <type>` + `( params ) :`.
- Typical generated `enable_UI`: `DISPLAY <DISPLAYED-OBJECTS> WITH FRAME f IN WINDOW w.`, `IF AVAILABLE <table> THEN DISPLAY <fields> WITH FRAME f IN WINDOW w.`, `ENABLE <ENABLED-OBJECTS/FIELDS> WITH FRAME f IN WINDOW w.`, `{&OPEN-BROWSERS-IN-QUERY-f}`, `VIEW w.` (frames with a query: `{&OPEN-QUERY-f}` + `GET FIRST f.` before DISPLAY). NOT-VISIBLE frames are not viewed.
- Generated `disable_UI`: window → `DELETE WIDGET` of the window and `DELETE PROCEDURE THIS-PROCEDURE` if persistent; dialog → `HIDE FRAME`.

## 3. Structured `.p` and `.i` files

AppBuilder also opens `.p` files (Type: `Procedure`, Frames: 0, `CODE-ONLY`) and `.i` files ("Include", "Method Library" templates) with the same structure, minus Control/Frame Definitions and Create Window. The same block rules apply. ADM2 super-procedures and generated `.p` libraries also use `_FUNCTION-FORWARD`.

## 4. What AppBuilder loses or rejects

- Any code outside blocks that is not a recognizable widget definition (e.g. loose statements between Control Definitions and Frame Definitions).
- `_UIB-CODE-BLOCK`s of unknown type.
- Manual changes inside `enable_UI`, `disable_UI`, `adm-create-objects` (the latter is parsed, but only what matches its pattern).
- Non-freeform `_DISPLAY-FIELDS` (regenerated from `_FldNameList`).
- Preprocessors added inside `_UIB-PREPROCESSOR-BLOCK`.
