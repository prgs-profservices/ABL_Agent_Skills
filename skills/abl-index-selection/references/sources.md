# Sources and verification status

Pages were read from the live sites in December 2026.

## Product documentation `[DOCS]` (OpenEdge 13.1)

"Use ABL Database Triggers and Indexes" unless noted.

- General rules for choosing a single index: https://docs.progress.com/bundle/openedge-abl-database-trigger-and-indexes/page/General-rules-for-choosing-a-single-index.html
- Bracketing: https://docs.progress.com/bundle/openedge-abl-database-trigger-and-indexes/page/Bracketing.html
- Case 1, WHERE searchExpr: https://docs.progress.com/bundle/openedge-abl-database-trigger-and-indexes/page/Case-1-WHERE-searchExpr.html
- Case 2, AND: https://docs.progress.com/bundle/openedge-abl-database-trigger-and-indexes/page/Case-2-WHERE-searchExpr-AND-searchExpr.html
- Case 3, OR: https://docs.progress.com/bundle/openedge-abl-database-trigger-and-indexes/page/Case-3-WHERE-searchExpr-OR-searchExpr.html
- Background and terminology (this page is labelled Release 11.7): https://documentation.progress.com/output/ua/OpenEdge_latest/wp-abl-triggers/background-and-terminology.html
- Index-related hints: https://docs.progress.com/bundle/openedge-abl-database-trigger-and-indexes/page/Index-related-hints.html
- Find out which indexes are used: https://docs.progress.com/bundle/openedge-abl-database-trigger-and-indexes/page/Find-out-which-indexes-are-used.html
- Indexes and case sensitivity: https://docs.progress.com/bundle/openedge-abl-database-trigger-and-indexes/page/Indexes-and-case-sensitivity.html
- Indexes and Unknown values: https://docs.progress.com/bundle/openedge-abl-database-trigger-and-indexes/page/Indexes-and-Unknown-values.html
- Search without index: https://docs.progress.com/bundle/openedge-abl-database-trigger-and-indexes/page/Search-without-index.html
- When TABLE-SCAN is recommended instead of WHOLE-INDEX: https://docs.progress.com/bundle/openedge-abl-database-trigger-and-indexes/page/When-TABLE-SCAN-is-recommended-instead-of-WHOLE-INDEX.html
- When TABLE-SCAN is not recommended to be used: https://docs.progress.com/bundle/openedge-abl-database-trigger-and-indexes/page/When-TABLE-SCAN-is-not-recommended-to-be-used.html
- Record phrase, TABLE-SCAN option (ABL Reference): https://docs.progress.com/bundle/abl-reference/page/Record-phrase.html

The 12.8 versions of "General rules", "Bracketing" and "Case 2" (bundle `openedge-abl-database-trigger-and-indexes-128`) state the same rules as 13.1. Other pages were not compared.

## Knowledge Base `[KB]`

- Single Index Selection Explained (article 000156373; source of documentation bug PSC00312958 on statement type): https://community.progress.com/articles/Knowledge/21098
- Using USE-INDEX Explained (000139686): https://community.progress.com/articles/Knowledge/21097
- Index Brackets Explained (000162640): https://community.progress.com/articles/Knowledge/21094
- Multiple Index Selection Explained (000149305): https://community.progress.com/articles/Knowledge/21099

## Compiler testing `[TESTED]`

OpenEdge 12.8.12, Windows, `COMPILE ... XREF`, against a copy of `sports2020` and purpose-built tables with indexes defined in differing orders, each matched by an equivalent temp-table. The rules for equality, range, sort and unique matching were also checked with 930 generated queries against a second application database. Selection only: XREF does not show which components were bracketed, so the bracketing rules are not independently tested.

Behaviour that differs from, or is missing from, the published text:

1. Temp-table ties follow definition order, not index name.
2. Several unique indexes that are all fully matched resolve to the last by name (database) or last defined (temp-table). The KB article reports the definition-order effect with a temp-table example.
3. Indexes with identical components resolve to the first, not the last as the KB article states.
4. A BY field behind an unmatched component did not count as a sort match, although the documentation says all sort matches are active.
5. `FOR EACH` and `OPEN QUERY` prefer a fully matched non-unique index over a partially matched one when equality counts tie. This explains the KB multiple-index example (`country = "USA" AND salesrep = "Jim"` uses SalesRep), which the single-index rules alone do not.
6. An OR with an unindexed side plus BY on an indexed field scanned the BY field's index, not the primary index.
7. A `CONTAINS` word index was combined with a fully matched unique index.
8. A fully matched index whose fields are all contained in another fully matched index is not used alongside it.

Not tested: other releases and platforms, index direction, ABBREVIATED, case-sensitive fields, multi-tenant or partitioned tables, joins beyond a simple `OF`, and name ordering that depends on punctuation or code page.
