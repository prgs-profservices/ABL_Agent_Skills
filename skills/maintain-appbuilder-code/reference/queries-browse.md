# Static queries and browses

Two variants:

- **Query Builder (non-freeform)**: AppBuilder stores the query as metadata (`_TblList`, `_Where`, `_FldNameList`…) in a `_QUERY-BLOCK` and **generates** the `DEFINE QUERY`, the `DEFINE BROWSE … DISPLAY …` and the `OPEN-QUERY-…` preprocessors. Changing it by hand means changing **the metadata and all derived code** consistently.
- **Freeform**: the `OPEN QUERY` text and the browse `DISPLAY`/`ENABLE` list are user text stored verbatim (`_START_FREEFORM … _END_FREEFORM` and a `_DISPLAY-FIELDS … _FREEFORM` block). The safest option for manual editing, especially with temp-tables.

## 1. Pieces of a browse (Query Builder)

```abl
/* Preprocessors (in _UIB-PREPROCESSOR-BLOCK) */
&Scoped-define BROWSE-NAME brOrders
&Scoped-define INTERNAL-TABLES Order Customer
&Scoped-define FIELDS-IN-QUERY-brOrders Order.OrderNum Order.OrderDate Customer.Name
&Scoped-define ENABLED-FIELDS-IN-QUERY-brOrders
&Scoped-define QUERY-STRING-brOrders FOR EACH Order NO-LOCK, ~
      FIRST Customer OF Order NO-LOCK ~
    BY Order.OrderDate DESCENDING INDEXED-REPOSITION
&Scoped-define OPEN-QUERY-brOrders OPEN QUERY brOrders FOR EACH Order NO-LOCK, ~
      FIRST Customer OF Order NO-LOCK ~
    BY Order.OrderDate DESCENDING INDEXED-REPOSITION.
&Scoped-define TABLES-IN-QUERY-brOrders Order Customer
&Scoped-define FIRST-TABLE-IN-QUERY-brOrders Order
&Scoped-define SECOND-TABLE-IN-QUERY-brOrders Customer

&Scoped-define OPEN-BROWSERS-IN-QUERY-fMain ~
    ~{&OPEN-QUERY-brOrders}

/* Control Definitions */
&ANALYZE-SUSPEND
DEFINE QUERY brOrders FOR
      Order,
      Customer SCROLLING.
&ANALYZE-RESUME

DEFINE BROWSE brOrders
  QUERY brOrders NO-LOCK DISPLAY
      Order.OrderNum FORMAT "zzzzzzzzz9":U
      Order.OrderDate FORMAT "99/99/99":U
      Customer.Name COLUMN-LABEL "Customer" FORMAT "x(30)":U WIDTH 30
    WITH NO-ROW-MARKERS SEPARATORS SIZE 70 BY 10 EXPANDABLE.

/* Frame Definitions: brOrders AT ROW 2 COL 2 */

/* Query block */
&ANALYZE-SUSPEND _QUERY-BLOCK BROWSE brOrders
/* Query rebuild information for BROWSE brOrders
     _TblList          = "sports2000.Order,sports2000.Customer OF sports2000.Order"
     _Options          = "NO-LOCK INDEXED-REPOSITION"
     _TblOptList       = ", FIRST"
     _OrdList          = "sports2000.Order.OrderDate|no"
     _FldNameList[1]   = sports2000.Order.OrderNum
     _FldNameList[2]   = sports2000.Order.OrderDate
     _FldNameList[3]   > sports2000.Customer.Name
"Customer.Name" "Customer" ? "character" ? ? ? ? ? ? no ? no no "30" yes no no "U" "" "" "" "" "" "" 0 no 0 no no
     _Query            is OPENED
*/  /* BROWSE brOrders */
&ANALYZE-RESUME
```

## 2. `_QUERY-BLOCK` keys

Header: `&ANALYZE-SUSPEND _QUERY-BLOCK <TYPE> <name>` where TYPE is `BROWSE`, `QUERY` (query object or SDO), `FRAME` or `DIALOG-BOX` (frame query). First comment line: `/* Query rebuild information for <TYPE|SmartDataObject> <name>`. Closing: `*/  /* <TYPE> <name> */` + `&ANALYZE-RESUME`.

| Key | Format |
|---|---|
| `_TblList` | Comma-separated tables qualified with the logical DB name: `"db.T1,db.T2 OF db.T1,db.T3 WHERE db.T1 ..."`. Temp-tables: `Temp-Tables.ttX`. External tables: `<external>` |
| `_Options` | Query options: lock (`NO-LOCK`, `SHARE-LOCK`, `EXCLUSIVE-LOCK`), `INDEXED-REPOSITION`, `KEEP-EMPTY`, `SORTBY-PHRASE`… (for frames `SHARE-LOCK` is the default and is not written) |
| `_TblOptList` | Per-table qualifier, comma-separated: `", FIRST"`, `"EACH, FIRST OUTER"`… (empty = EACH) |
| `_OrdList` | Sort: `"db.T.field|yes,db.T.field2|no"` (`yes` = ascending) |
| `_JoinCode[n]` | Join condition of table n when it is not a plain `OF`; quoted, inner quotes doubled `""` |
| `_Where[n]` | Additional WHERE of table n; quoted, inner quotes doubled |
| `_TuneOptions` | QUERY-TUNING options |
| `_FldNameList[i]` | Column i (see below) |
| `_START_FREEFORM` … `_END_FREEFORM` | Freeform `OPEN QUERY` text |
| `_START_FREEFORM_DEFINE` … `_END_FREEFORM_DEFINE` | Freeform `DEFINE QUERY` |
| `_Query is OPENED` / `is NOT OPENED` | Whether `enable_UI` opens the query (adds it to `OPEN-BROWSERS-IN-QUERY-<frame>`) |
| `_Design-Parent is WINDOW w @ ( row , col )` | Design position of QUERY objects (SDO) |
| `_Private-Data = "…"` | SDO |

### `_FldNameList[i]`

- `_FldNameList[i]   = db.table.field` → column with **all default attributes**; no second line.
- `_FldNameList[i]   > db.table.field` (or `> "_<CALC>"` for a calculated expression) → the next line holds the attributes in `EXPORT` format (space-separated values, quoted strings, `?` = default).

Value order for a **browse**:

1. displayed expression (`"Customer.Name"` or the calculated expression)
2. label (`?` = dictionary; `!` splits column-label lines: `"Order!Date"`)
3. format
4. data-type (`"character"`, `"integer"`, `"decimal"`, `"date"`, `"logical"`…)
5. bgcolor, 6. fgcolor, 7. font, 8. label-bgcolor, 9. label-fgcolor, 10. label-font
11. enabled (`yes`/`no`)
12. help
13. disable-auto-zap, 14. auto-return
15. width (`"30"` or `?`)
16. visible
17. auto-resize, 18. column-read-only
19. format-attr (`"U"`), 20. help-attr, 21. label-attr
22. view-as type (`""`, `"COMBO-BOX"`, `"TOGGLE-BOX"`…), 23. delimiter, 24. list-items, 25. list-item-pairs, 26. inner-lines, 27. sort, 28. max-chars, 29. auto-completion, 30. unique-match

Older files have fewer values (e.g. up to `help`): that is valid; missing ones take defaults.

Value order for a **SmartDataObject** (`QUERY` of an SDO):

1. RowObject column name
2. source expression/field
3. label, 4. format, 5. data-type, 6–11. colors/fonts (6 values)
12. updatable/enabled, 13. help, 14. mandatory, 15. width, 16. inherit-validation, 17. column-label

E.g. `"chrData" "chrData" "Character Data" ? "character" ? ? ? ? ? ? yes ? no 65 yes`

## 3. Deriving code from the metadata

If you change a Query-Builder query by hand, keep in sync:

1. `_QUERY-BLOCK` (`_TblList`, `_Where[n]`, `_OrdList`, `_FldNameList`…).
2. `DEFINE QUERY <q> FOR t1, t2 SCROLLING.` (all tables, in order).
3. `DEFINE BROWSE … DISPLAY <columns with non-default attributes> [ENABLE <columns>] WITH …`.
4. Preprocessors `FIELDS-IN-QUERY-`, `ENABLED-FIELDS-IN-QUERY-`, `QUERY-STRING-`, `OPEN-QUERY-`, `TABLES-IN-QUERY-`, `FIRST-/SECOND-…-TABLE-IN-QUERY-`, `INTERNAL-TABLES`, `ENABLED-TABLES-IN-QUERY-`, `FIRST-ENABLED-TABLE-IN-QUERY-`.
5. If `is OPENED` changes, `OPEN-BROWSERS-IN-QUERY-<frame>`.
6. `Connected Databases` if you add a new database.

If keeping the Query Builder is not essential, **converting to freeform** greatly simplifies manual maintenance (see §4).

## 4. Freeform browse

```abl
/* Control Definitions */
&ANALYZE-SUSPEND
DEFINE QUERY brLines FOR
      ttLine SCROLLING.
&ANALYZE-RESUME

DEFINE BROWSE brLines
&ANALYZE-SUSPEND _UIB-CODE-BLOCK _DISPLAY-FIELDS brLines C-Win _FREEFORM
  QUERY brLines NO-LOCK DISPLAY
      ttLine.Item       FORMAT "x(15)"     LABEL "Item"
      ttLine.Qty        FORMAT ">>,>>9.99" LABEL "Quantity"
      ttLine.Amount     FORMAT "->>,>>>,>>9.99"
  ENABLE ttLine.Qty
/* _UIB-CODE-BLOCK-END */
&ANALYZE-RESUME
    WITH NO-ROW-MARKERS SEPARATORS SIZE 70 BY 8 FIT-LAST-COLUMN.

/* Query block */
&ANALYZE-SUSPEND _QUERY-BLOCK BROWSE brLines
/* Query rebuild information for BROWSE brLines
     _START_FREEFORM
OPEN QUERY {&SELF-NAME} FOR EACH ttLine NO-LOCK
    BY ttLine.Seq INDEXED-REPOSITION.
     _END_FREEFORM
     _Options          = "NO-LOCK INDEXED-REPOSITION"
     _Query            is OPENED
*/  /* BROWSE brLines */
&ANALYZE-RESUME
```

- The text between `_START_FREEFORM` and `_END_FREEFORM` is copied into `QUERY-STRING-<b>` and `OPEN-QUERY-<b>` (with `{&SELF-NAME}` resolved through `&Scoped-define SELF-NAME <b>` just before them in the preprocessor block). **If you edit the freeform text by hand, also update those two preprocessors** (otherwise the old version is used until AppBuilder regenerates).
- `FIELDS-IN-QUERY-<b>` and `ENABLED-FIELDS-IN-QUERY-<b>` derive from the `_DISPLAY-FIELDS` block.
- The temp-table must be defined in `_DEFINITIONS`.
- The browse `WITH` options (after the `_DISPLAY-FIELDS` block) are generated: size, `NO-ROW-MARKERS`, `SEPARATORS`, `MULTIPLE`, `NO-LABELS`, `NO-ASSIGN`, `FIT-LAST-COLUMN`, `EXPANDABLE`, `ROW-HEIGHT-CHARS`, `TOOLTIP`, `FONT`, `NO-BOX`, `NO-SCROLLBAR-VERTICAL`, `DROP-TARGET`, `WIDGET-ID`.

## 5. Use in code

```abl
{&OPEN-QUERY-brOrders}                               /* reopen */
{&OPEN-QUERY-{&BROWSE-NAME}}
IF AVAILABLE Order THEN ...                           /* current browse row */
brOrders:REFRESH() IN FRAME {&FRAME-NAME}.
REPOSITION brOrders TO ROWID rRow NO-ERROR.
brOrders:NUM-SELECTED-ROWS / FETCH-SELECTED-ROW(i)    /* MULTIPLE browse */
BROWSE brOrders:QUERY:NUM-RESULTS
```

To filter a Query-Builder browse dynamically without touching metadata, reference variables in `_Where[n]` (e.g. `Customer.Name BEGINS fiSearch`) or reopen in user code with `QUERY brX:QUERY-PREPARE(…)` + `QUERY-OPEN()`.

Typical browse triggers: `VALUE-CHANGED`, `DEFAULT-ACTION` (double-click/Enter), `ROW-DISPLAY` (per-row colors: `<field>:BGCOLOR IN BROWSE b = n`), `ROW-LEAVE` (validate/assign an editable row), `START-SEARCH` (sort by column), `OFF-END` (incremental fetch), `ON LEAVE OF ttX.field IN BROWSE b`.

## 6. Frame query

A frame can own a query (to display DB fields without a browse). It generates `OPEN-QUERY-<frame>`, `FIELDS-IN-QUERY-<frame>`… and a `_QUERY-BLOCK FRAME <frame>` (or `DIALOG-BOX`). When OPENED, `enable_UI` does `{&OPEN-QUERY-<frame>}` + `GET FIRST <frame>.` before `DISPLAY`.
