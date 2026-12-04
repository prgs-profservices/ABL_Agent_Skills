# Anatomy of an AppBuilder file (.w / structured .p / .i)

## 1. Marker grammar

```
&ANALYZE-SUSPEND <SECTION> [arguments]
   ...content...
&ANALYZE-RESUME [optional-tag]
```

User code blocks:

```
&ANALYZE-SUSPEND _UIB-CODE-BLOCK <type> <name> <container> [<special>] [_DB-REQUIRED]
<code>

/* _UIB-CODE-BLOCK-END */
&ANALYZE-RESUME
```

| `<type>` | `<name>` | Meaning | Editable? |
|---|---|---|---|
| `_CUSTOM` | `_DEFINITIONS` | Definitions block (parameters, variables, buffers, temp-tables, includes) | Yes |
| `_CUSTOM` | `_MAIN-BLOCK` | Main block | Yes |
| `_CUSTOM` | `_INCLUDED-LIB` | Included libraries (e.g. `{src/adm2/containr.i}`) | With care (never remove the object-class include) |
| `_CUSTOM` | `_DECLARATIONS` / `_TEMP-TABLE` | Rare variants | Yes |
| `_CONTROL` | `<widget>` | Widget trigger (`ON event OF widget …`) | Yes |
| `_PROCEDURE` | `<proc-name>` | Internal procedure | Yes, unless it carries a generated `<special>` |
| `_FUNCTION` | `<func-name>` | Function implementation | Yes |
| `_FUNCTION-FORWARD` | `<func-name>` | `FORWARD` prototype | Generated (must match the signature) |
| `_FUNCTION-EXTERNAL` | `<func-name>` | `IN SUPER` / `IN handle` prototype with no local implementation | Yes (it is the block itself) |
| `_DISPLAY-FIELDS` | `<browse>` | Browse DISPLAY/ENABLE list | Only when `_FREEFORM` |
| `_XFTR` | `"<name>"` | Extension / wizard / cue card | Do not touch |

Common `<special>` tags and how they are treated:

| Special | Used on | Treatment |
|---|---|---|
| `_DEFAULT-ENABLE` | `PROCEDURE enable_UI` | Regenerated on every save |
| `_DEFAULT-DISABLE` | `PROCEDURE disable_UI` | Regenerated |
| `_ADM-CREATE-OBJECTS` | `PROCEDURE adm-create-objects` (SmartContainers) | AppBuilder **parses it** to rebuild instances and links, then regenerates it |
| `_ADM-ROW-AVAILABLE`, `_ADM-SEND-RECORDS` | ADM1 | Regenerated |
| `_CONTROL-LOAD` | `PROCEDURE control_load` (OCX) | Regenerated |
| `DATA.CALCULATE` | SDO calculated fields | Regenerated from the column editor |
| `_FREEFORM` | `_DISPLAY-FIELDS` of a freeform browse | Editable |
| `_STRUCTURED` | `_DISPLAY-FIELDS` of a Query-Builder browse | Regenerated from `_FldNameList` |
| `_INLINE` | `_XFTR` whose access functions are on the next line | Do not touch |
| `_DB-REQUIRED` | Procedure/function wrapped in `{&DB-REQUIRED-START}/{&DB-REQUIRED-END}` (SDOs and DB-aware objects split client/AppServer) | Editable; keep the tag if the code touches the database |
| `PRIVATE` | Private procedure/function | Editable |

When `<container>` is empty on a special block, AppBuilder writes `^` in its place.

Generated section markers:

| Marker | Closing |
|---|---|
| `_VERSION-NUMBER AB_vXrY GUI|TTY [ADM1|ADM2]` | `&ANALYZE-RESUME` |
| `_UIB-PREPROCESSOR-BLOCK` | `/* _UIB-PREPROCESSOR-BLOCK-END */` + `&ANALYZE-RESUME` |
| `_PROCEDURE-SETTINGS` | `&ANALYZE-RESUME _END-PROCEDURE-SETTINGS` |
| `_CREATE-WINDOW` | `/* END WINDOW DEFINITION */` + `&ANALYZE-RESUME` |
| `_RUN-TIME-ATTRIBUTES` | `/* _RUN-TIME-ATTRIBUTES-END */` + `&ANALYZE-RESUME` |
| `_QUERY-BLOCK <TYPE> <name>` | `*/  /* <TYPE> <name> */` + `&ANALYZE-RESUME` |
| `_CREATE-DYNAMIC` | `&ANALYZE-RESUME /* End of _CREATE-DYNAMIC */` |
| bare `&ANALYZE-SUSPEND` around `DEFINE QUERY` | `&ANALYZE-RESUME` |
| `_EXPORT-NUMBER` | Export (copy/paste) files, not programs |

## 2. Sections in order, with examples

### 2.1 Header

```abl
&ANALYZE-SUSPEND _VERSION-NUMBER AB_v10r12 GUI ADM2
/* Procedure Description
"Optional description text"
*/
&ANALYZE-RESUME
/* Connected Databases
          sports2000       PROGRESS
*/
&Scoped-define WINDOW-NAME wWin
```

- `GUI`/`TTY` is the design platform. `ADM2`/`ADM1` appears on SmartObjects.
- `Connected Databases` is generated when the object uses database tables: it lists the logical DB names that must be connected to open it in AppBuilder.
- `WINDOW-NAME` is `CURRENT-WINDOW` for dialogs, SDOs and viewers (they have no window of their own).
- Some types add generated lines here: `{adecomm/appserv.i}` (AppServer-aware objects), `DEFINE TEMP-TABLE RowObject {"<sdo>.i"}.` (viewers/browsers bound to an SDO), `DEFINE VARIABLE h_Astra …`.

### 2.2 Definitions (`_CUSTOM _DEFINITIONS`) — editable

```abl
&ANALYZE-SUSPEND _UIB-CODE-BLOCK _CUSTOM _DEFINITIONS C-Win
/*------------------------------------------------------------------------
  File: ...
------------------------------------------------------------------------*/
CREATE WIDGET-POOL.

/* Parameters Definitions ---                                           */
DEFINE INPUT  PARAMETER pcCustomer AS CHARACTER NO-UNDO.

/* Local Variable Definitions ---                                       */
DEFINE VARIABLE glDirty AS LOGICAL NO-UNDO.

/* _UIB-CODE-BLOCK-END */
&ANALYZE-RESUME
```

Put here: `DEFINE PARAMETER`, procedure-scoped variables, `DEFINE BUFFER`, `DEFINE TEMP-TABLE`, `DEFINE DATASET`, `DEFINE STREAM`, `USING` (must be first in the block), definition includes. **Do not** declare here widgets you want to see in the designer (they will not appear on the canvas); declare them in Control Definitions (see widgets.md).

Temp-tables used by static browses/queries must be defined here. A freeform browse over a temp-table defined here always works.

### 2.3 Preprocessor block (`_UIB-PREPROCESSOR-BLOCK`) — generated

```abl
&ANALYZE-SUSPEND _UIB-PREPROCESSOR-BLOCK

/* ********************  Preprocessor Definitions  ******************** */

&Scoped-define PROCEDURE-TYPE Window
&Scoped-define DB-AWARE no

/* Name of designated FRAME-NAME and/or first browse and/or first query */
&Scoped-define FRAME-NAME DEFAULT-FRAME
&Scoped-define BROWSE-NAME brCustomers

/* Internal Tables (found by Frame, Query & Browse Queries)             */
&Scoped-define INTERNAL-TABLES Customer

/* Definitions for BROWSE brCustomers                                   */
&Scoped-define FIELDS-IN-QUERY-brCustomers Customer.CustNum Customer.Name
&Scoped-define ENABLED-FIELDS-IN-QUERY-brCustomers
&Scoped-define OPEN-QUERY-brCustomers OPEN QUERY brCustomers FOR EACH Customer NO-LOCK INDEXED-REPOSITION.
&Scoped-define TABLES-IN-QUERY-brCustomers Customer
&Scoped-define FIRST-TABLE-IN-QUERY-brCustomers Customer

/* Definitions for FRAME DEFAULT-FRAME                                  */
&Scoped-define OPEN-BROWSERS-IN-QUERY-DEFAULT-FRAME ~
    ~{&OPEN-QUERY-brCustomers}

/* Standard List Definitions                                            */
&Scoped-Define ENABLED-OBJECTS brCustomers fiSearch btSearch btExit
&Scoped-Define DISPLAYED-OBJECTS fiSearch

/* Custom List Definitions                                              */
/* List-1,List-2,List-3,List-4,List-5,List-6                            */
&Scoped-define List-1 fiSearch btSearch

/* _UIB-PREPROCESSOR-BLOCK-END */
&ANALYZE-RESUME
```

Preprocessors AppBuilder generates (all `&Scoped-define`):

| Name | Contents |
|---|---|
| `PROCEDURE-TYPE` | `Window`, `Dialog-Box`, `Procedure`, `SmartWindow`, `SmartDialog`, `SmartFrame`, `SmartDataObject`, `SmartDataViewer`, `SmartDataBrowser`, `SmartDataField`, `SmartObject`, `SmartPanel`, `SmartFolder`, `SmartViewer`/`SmartBrowser` (ADM1), `Web-Object`… |
| `DB-AWARE` | `yes`/`no`: object accesses the database directly |
| `ADM-CONTAINER` | `WINDOW`, `FRAME`, `DIALOG-BOX` on SmartContainers and viewers |
| `ADM-SUPPORTED-LINKS` | ADM2 links the object supports |
| `FRAME-NAME` | The "designated" (main) frame |
| `BROWSE-NAME` | First browse; redefined before each browse's triggers |
| `QUERY-NAME` | Main query (SDOs, frames with a query) |
| `INTERNAL-TABLES` | Tables used across all queries |
| `EXTERNAL-TABLES`, `FIRST-EXTERNAL-TABLE` | External tables (ADM1 / objects that receive a record) |
| `FIELDS-IN-QUERY-<q>` | Displayed columns of browse/frame `<q>` |
| `ENABLED-FIELDS-IN-QUERY-<q>` | Enabled columns |
| `ENABLED-TABLES-IN-QUERY-<q>`, `FIRST-ENABLED-TABLE-IN-QUERY-<q>` | Tables with enabled columns |
| `QUERY-STRING-<q>` | Query phrase without `OPEN QUERY` |
| `OPEN-QUERY-<q>` | Full `OPEN QUERY` statement |
| `TABLES-IN-QUERY-<q>`, `FIRST-/SECOND-/THIRD-/FOURTH-TABLE-IN-QUERY-<q>` | Query tables |
| `FIELD-PAIRS-IN-QUERY-<q>`, `FIELD-PAIRS` | Field/variable pairs (frames) |
| `OPEN-BROWSERS-IN-QUERY-<frame>` | `~{&OPEN-QUERY-<browse>}` for each browse of the frame with "Open the Query" set |
| `ENABLED-FIELDS`, `DISPLAYED-FIELDS` | DB fields (or `RowObject.*`) enabled/displayed in the designated frame |
| `ENABLED-TABLES`, `FIRST-ENABLED-TABLE`, `DISPLAYED-TABLES`, `FIRST-DISPLAYED-TABLE` | Tables of those fields |
| `ENABLED-OBJECTS`, `DISPLAYED-OBJECTS` | Non-DB widgets (variables, buttons, browses, rectangles…) enabled/displayed |
| `List-1` … `List-6` | Custom lists (may be renamed; the comment `/* List-1,…,List-6 */` shows current names, e.g. in ADM2 viewers the first is `ADM-ASSIGN-FIELDS`) |
| `DATA-FIELD-DEFS` | Include holding the `RowObject` fields (SDOs and the data-bound objects using them) |
| `DATA-FIELDS`, `DATA-FIELDS-IN-<table>`, `ENABLED-FIELDS-IN-<table>`, `MANDATORY-FIELDS`, `ASSIGN-LIST`, `APPLICATION-SERVICE` | SDO |
| `SELF-NAME` | Not here: defined before each group of triggers |

Notes:
- Long lines continue with a trailing `~`.
- If you add an enabled widget by hand, add it to `ENABLED-OBJECTS` (and to `DISPLAYED-OBJECTS` if it is displayed), because `enable_UI` and user code rely on these lists. AppBuilder regenerates the lists from the widgets' flags (Runtime Attributes).
- Your own preprocessors never go in this block (it is regenerated). Put them in `_DEFINITIONS` (`&GLOBAL-DEFINE` / `&SCOPED-DEFINE`) or in an include.

### 2.4 Function Prototypes — generated

```abl
/* ************************  Function Prototypes ********************** */

&ANALYZE-SUSPEND _UIB-CODE-BLOCK _FUNCTION-FORWARD getTotal C-Win
FUNCTION getTotal RETURNS DECIMAL
  ( INPUT piCustomer AS INTEGER )  FORWARD.

/* _UIB-CODE-BLOCK-END */
&ANALYZE-RESUME
```

One per `_FUNCTION`, in alphabetical order. Return type and parameters must match the implementation.

### 2.5 Control Definitions — generated (outside blocks)

```abl
/* ***********************  Control Definitions  ********************** */

/* Define the widget handle for the window                              */
DEFINE VAR C-Win AS WIDGET-HANDLE NO-UNDO.

/* Menu Definitions                                                     */
DEFINE SUB-MENU m_File
       MENU-ITEM m_Exit         LABEL "E&xit"         .
DEFINE MENU MENU-BAR-C-Win MENUBAR
       SUB-MENU  m_File         LABEL "&File"         .

/* Definitions of handles for SmartObjects                              */
DEFINE VARIABLE h_dcustomer AS HANDLE NO-UNDO.

/* Definitions of handles for OCX Containers                            */
DEFINE VARIABLE CtrlFrame AS WIDGET-HANDLE NO-UNDO.
DEFINE VARIABLE chCtrlFrame AS COMPONENT-HANDLE NO-UNDO.

/* Definitions of the field level widgets                               */
DEFINE BUTTON btExit AUTO-END-KEY
     LABEL "E&xit"
     SIZE 15 BY 1.14.

DEFINE VARIABLE fiSearch AS CHARACTER FORMAT "X(256)":U
     LABEL "Search"
     VIEW-AS FILL-IN
     SIZE 30 BY 1 NO-UNDO.

/* Query definitions                                                    */
&ANALYZE-SUSPEND
DEFINE QUERY brCustomers FOR
      Customer SCROLLING.
&ANALYZE-RESUME

/* Browse definitions                                                   */
DEFINE BROWSE brCustomers
  QUERY brCustomers NO-LOCK DISPLAY
      Customer.CustNum FORMAT ">>>>9":U
      Customer.Name FORMAT "x(30)":U
    WITH NO-ROW-MARKERS SEPARATORS SIZE 60 BY 10 EXPANDABLE.
```

Field-level widget definitions are written **sorted alphabetically by name**. Syntax per type in `widgets.md`.

### 2.6 Frame Definitions — generated

```abl
/* ************************  Frame Definitions  *********************** */

DEFINE FRAME DEFAULT-FRAME
     fiSearch AT ROW 1.48 COL 9 COLON-ALIGNED WIDGET-ID 2
     btSearch AT ROW 1.38 COL 42 WIDGET-ID 4
     brCustomers AT ROW 2.91 COL 3 WIDGET-ID 200
     btExit AT ROW 13.86 COL 48 WIDGET-ID 6
     "Literal text" VIEW-AS TEXT
          SIZE 12 BY .62 AT ROW 1 COL 2
    WITH 1 DOWN NO-BOX KEEP-TAB-ORDER OVERLAY
         SIDE-LABELS NO-UNDERLINE THREE-D
         AT COL 1 ROW 1
         SIZE 80 BY 16 WIDGET-ID 100.
```

- **The order of widgets in DEFINE FRAME is the tab order** (with `KEEP-TAB-ORDER`). Insert a new widget at the desired tab position.
- With several frames, each has its own `DEFINE FRAME`. Frames nested in another frame are re-parented in Runtime Attributes (`ASSIGN FRAME child:FRAME = FRAME parent:HANDLE.`).
- DB fields go straight in (`Customer.Name AT ROW … COL … COLON-ALIGNED`, with attributes on following lines: `LABEL`, `FORMAT`, `VIEW-AS …`, `SIZE …`).
- `WIDGET-ID n` only if the object uses "Assign Widget IDs"; each id unique within the frame (frames typically 100, 200…; browses 200…).

Continued in `anatomy-code-blocks.md` (sections 2.7 to 2.15, structured `.p`/`.i` files, what AppBuilder loses).
