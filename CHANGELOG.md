# Changelog

All notable changes to this project are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the project follows
[semantic versioning](https://semver.org/spec/v2.0.0.html) over its Elixir API.

Note that the package version and `Tptp.bnf_version/0` are two different numbers: the
latter is the TPTP release whose BNF the shipped parser was generated from, and it
moves when TPTP moves, not when this library does.

## [Unreleased]

## [0.5.1] - 2026-12-29

### Fixed

- `Tptp.Printer.Canonical.tokens/1`, and so both printers built on it, no longer
  takes quadratic time in the nesting depth of a formula.

## [0.5.0] - 2026-12-24

### Added

- `InstructionsOut` (`INO`, `:instructions_out`), a `ResourceOut` value of the
  no-success ontology, from SZSOntologies v1.2.0, which `priv/bnf/SZSOntology.bnf`
  now vendors. `Tptp.Szs.Ontology` has 113 values.

### Changed

- The parser is regenerated from TPTP BNF v10.0.1.3, which `Tptp.bnf_version/0` now
  reports; it was v10.0.1.1. This breaks callers that name what it removed:
  - `<tff_defined_term>` (`:==`) is no longer defined

  The BNF records what changed:

  ```text
  % v10.0.1.2 - Removed <tff_defined_term> and <thf_defined_term> semantic rules.
  %           - Added semantic rules for <tff_term> and <tff_unitary_term> that include
  %             <defined_functor>(<tff_arguments>)
  %           - Added semantic rule for <thf_defined_term> that includes <thf_fof_term>, which
  %             is <defined_predicate>(<thf_arguments>) | <system_predicate>(<thf_arguments>) |
  %             <predicate>(<thf_arguments>)
  % v10.0.1.3 - Expanded <status_value> from https://github.com/TPTPWorld/SZSOntologies/
  ```

## [0.4.3] - 2026-12-21

### Changed

- The parser is regenerated from TPTP BNF v10.0.1.1, which `Tptp.bnf_version/0` now
  reports; it was v10.0.0.2. The BNF records what changed:

  ```text
  % v10.0.1.1 - Reordered <defined_proposition> and <defined_predicate>
  ```

## [0.4.2] - 2026-12-10

### Changed

- Each process that parses an included file, under `Tptp.Unit` and `Tptp.Include`,
  starts with a heap sized to the file, two words per source byte, rather than
  growing it through repeated full collections. Parsing `ITP022^4.p` with its 144
  includes (59 MB) takes 2.5–3.1 s rather than 4.5–5.1 s on eight cores. The root
  file is still parsed in the caller's process, which is left untouched. A parse
  ends at 2.4–3.3 words per byte, so the reservation stays below what the parse
  would allocate anyway. `mix tptp.corpus` and `mix tptp.census` size their
  per-file processes the same way.

## [0.4.1] - 2026-12-07

### Changed

- The parser is regenerated from TPTP BNF v10.0.0.2, which `Tptp.bnf_version/0` now
  reports; it was v10.0.0.1. The `::=` grammar is unchanged; the BNF records what
  changed:

  ```text
  % v10.0.0.2 - Added ()s to (<thf_mapping_type>) in <thf_atomic_type>.
  ```

## [0.4.0] - 2026-11-19

### Removed

- `Tptp.Resolver.Http.urls/2`. Where a bare axiom name is found can no longer be
  told without network access; `url/2` is the first URL tried.

### Changed

- A bare axiom name, or `Axioms/` and a bare name, that 404s at the top of
  `Axioms` is searched for in every subdirectory, not tried in the one named by its
  first six characters. That guess was right for `Axioms/SET007/` but not for
  `Axioms/ITP001/`, which holds `ITP009^7.ax` and `ITP090+5.ax` among 147
  prefixes, so most of its files 404'd. `Tptp.Resolver.Http` follows SeeTPTP's
  error page up to the folder and searches the folder pages below it, which are
  cached like files. A server behind `:base_url` whose 404 links no folder, such as
  a plain file server, is not searched, so a bare name there must be at the top of
  `Axioms`.

### Fixed

- `Tptp.Resolver.Http.contents/1` no longer raises `SystemLimitError` on a page of
  more than about ten million characters, which the six files just under
  SeeTPTP's 10 MiB display limit are.

## [0.3.6] - 2026-11-18

### Fixed

- Files over 10 MiB load. seetptp.tptp.org does not display them, answering with a
  page that links a `.tgz` of the file instead, which `Tptp.Resolver.Http` reported
  as the error page; it now fetches that archive and unpacks it with `:erl_tar`.
  Among them are `Axioms/BIO001+0.ax`, `Axioms/CSR003+2.ax` and `HWV098_2.p`.

## [0.3.5] - 2026-11-18

### Fixed

- `Tptp.Resolver.Http.contents/1` resolves numeric character references.
  seetptp.tptp.org writes `"` as `&#34;`, which was left in the file: 1,765 files
  of TPTP v10.0.0 contain a `"`, and the 12 with one in a formula, among them
  `Axioms/CSR003+0.ax`, `SYO561_2.p` and `SYN000+2.p`, did not parse.
- The cache is kept in a subdirectory of `:cache_dir` named for the version of
  the recovery, so a file cached by 0.3.4 with `&#34;` left in it is fetched
  again rather than served. The 0.3.4 entries at the top of `:cache_dir` are no
  longer read and can be deleted.

## [0.3.4] - 2026-11-18

### Changed

- `Tptp.Resolver.Http` fetches from `https://seetptp.tptp.org/file/TPTPWorld/TPTP`
  by path, `Axioms/SET007/SET007+0.ax` becoming `.../TPTP/Axioms/SET007/SET007%2B0.ax`,
  rather than through the CGI script at `tptp.org/cgi-bin/SeeTPTP`. A `:base_url`
  is now the library root that a name's path is appended to, not a script that
  takes a query.

### Fixed

- Nested axiom files load. 0.3.3 mapped their names, but the CGI script answers
  them with the file's header alone, followed by "problem and solutions
  unavailable", and the resolver accepted that page as the file.
- A bare axiom name such as `SET007+0.ax`, or `Axioms/SET007+0.ax`, finds a file
  in the subdirectory named for its set: on a 404 at the top of `Axioms`, it is
  tried at `Axioms/SET007/SET007+0.ax`. `Tptp.Resolver.Http.urls/2` lists the URLs
  a name is tried at.

## [0.3.3] - 2026-11-18

### Fixed

- `Tptp.Resolver.Http` keeps the subdirectory of a nested axiom file:
  `Axioms/SET007/SET007+0.ax` maps to `?Category=Axioms&File=SET007/SET007+0.ax`
  rather than to the `Problems` category, so includes of the 2,125 files under
  `Axioms/*/` resolve.
- `Tptp.Resolver.Http.started/0` restores the code path of every application Mix
  pruned, not only when one of `:httpc`, `:ssl` or `:public_key` is unloaded. Mix
  and Hex load `:httpc`, so with `:ssl` available a request under `mix run` exited
  with an `:undef` from `:http_util`.

## [0.3.2] - 2026-11-15

### Changed

- The parser is regenerated from TPTP BNF v10.0.0.1, which `Tptp.bnf_version/0` now
  reports; it was v10.0.0.0. The release only drops redundant parentheses from
  token rules, so the grammar is unchanged and no input parses differently. The
  BNF records what changed:

  ```text
  % v10.0.0.1 - Removed redundant ()s from <real>, <unsigned_real>, <exp_integer>, <rational>,
  %             <integer>, <unsigned_integer>, <do_char>, <sq_char>, <alpha>, <alpha_numeric>.
  ```

- The corpus is TPTP v10.0.0, which fixes every file the sweep excluded as a
  defect: `SYN000-2.p`, `SYN000+2.p`, `SYN000^2.p` and `SYN000_2.p` parse, the
  empty `ITP` axiom sets and the colonless `MGT` headers are gone. The exclusion
  lists, and `Mix.Tasks.Tptp.Corpus.known_failures/0`, are removed.
- `$TPTP` names the library, as it does for the TPTP tools. `Tptp.Resolver.Fs`
  searches it after `:root`, and `mix tptp.corpus`, `mix tptp.census` and the
  corpus tests read it, falling back to `/opt/TPTP`.

### Fixed

- `Tptp.Resolver.Fs.roots/2` and the corpus tasks expand a leading `~` in `$TPTP`,
  which a quoted shell assignment leaves unexpanded, and skip it when it is empty.
  A corpus task that finds no library says where it looked.

- The canonical and pretty printers wrote `file('x.p')` as `'x.p'`, dropping the
  `file(...)` around a `<file_source>` without a `<file_info>`. Every shape with
  a slot that can derive `<nothing>` now also has a shape without it.

## [0.3.1] - 2026-11-06

### Changed

- The parser is regenerated from TPTP BNF v10.0.0.0, which `Tptp.bnf_version/0` now
  reports; it was v9.3.1.6. The BNF records what changed:

  ```text
  
  ```

## [0.3.0] - 2026-10-20

### Added

- `Tptp.Header`, a public reader for the `% Key : value` header of a problem, an
  axiom set or a TSTP solution: `from_string/2`, `from_file/2`, `get/2`,
  `entries/2` (a `%          :` line starts a further entry, as in `Refs`),
  `to_map/1`, `status/1` (`Status`, or a solution's `Result`, through the SZS
  ontology) and `spc/1` (`FOF_THM_RFO_SEQ` as form, status and features).
- `TPTP0901`, a header line with no `:` after its key, in a new `TPTP09xx` tier.
  `MGT087+1.p`, `MGT088+1.p`, `MGT105+1.p` and `MGT108+1.p` of TPTP v9.3.1 write
  `Refs`, `Source` and `Names` that way; the reader had dropped those lines without
  a word.

### Changed

- The parser is regenerated from TPTP BNF v9.3.1.6, which `Tptp.bnf_version/0` now
  reports; it was v9.3.1.3. This breaks callers that name what it removed:
  - `<comment_line>` (`::-`) changed
  - `<fof_binary_assoc>` (`::=`) is no longer defined
  - `<fof_binary_formula>` (`::=`) no longer admits `<fof_binary_assoc>`
  - `<fof_binary_formula>` (`::=`) no longer admits `<fof_binary_nonassoc>`
  - `<fof_binary_nonassoc>` (`::=`) is no longer defined
  - `<ntf_logic_name>` (`:==`) no longer admits `$temporal_instant`
  - `<printable_char>` (`:::`) is no longer defined
  - `<tff_binary_assoc>` (`::=`) is no longer defined
  - `<tff_binary_formula>` (`::=`) no longer admits `<tff_binary_assoc>`
  - `<tff_binary_formula>` (`::=`) no longer admits `<tff_binary_nonassoc>`
  - `<tff_binary_nonassoc>` (`::=`) is no longer defined
  - `<thf_binary_assoc>` (`::=`) is no longer defined
  - `<thf_binary_formula>` (`::=`) no longer admits `<thf_binary_assoc>`
  - `<thf_binary_formula>` (`::=`) no longer admits `<thf_binary_nonassoc>`
  - `<thf_binary_nonassoc>` (`::=`) is no longer defined
  - `<viewable_char>` (`:::`) is no longer defined

  The BNF records what changed:

  ```text
  % v9.3.1.4 - Changed <*_binary_assoc> to <*_binary_list> and <*_binary_nonassoc> to
  %            <*_binary_pair>, to reflect the intended non-associativity.
  % v9.3.1.5 - Changed <printable_char> ::: . to <comment_char> ::: [^\r\n], and replaced
  %            <printable_char> with <comment_char> in all uses. Removed unused <viewable_char>.
  %            Thanks to Jiazhen Xia for these fixes.
  % v9.3.1.6 - Removed $temporal_instant and added $intuitionistic as a <ntf_logic_name>
  ```

- The nodes of a binary formula with a non-associative connective are now of kind
  `:fof_binary_pair`, `:tff_binary_pair` and `:thf_binary_pair`, where they were
  `:fof_binary_nonassoc`, `:tff_binary_nonassoc` and `:thf_binary_nonassoc`. The
  children and the printed text are unchanged; `<*_binary_list>`, like
  `<*_binary_assoc>` before it, passes its child through and has no node.
- `$intuitionistic` is an `<ntf_logic_name>` and `$temporal_instant` is not, so
  `Tptp.Bnf.Vocabulary.ntf_logic_name?/1` and `reserved_word?/1` answer accordingly.
- `Tptp.Tstp` reads its header through `Tptp.Header`. A `%          : text` line
  now contributes `text` to the value rather than `: text`, and `from_string/2`
  returns `TPTP0901` among its diagnostics.

### Removed

- `verify/`, the Lean 4 project, and the `proofs` workflow that built it. Its
  models were transcriptions of the Elixir by hand, so nothing kept them in step
  with the code they described; the oracle and property tests remain.

## [0.2.1] - 2026-10-14

Three lexer findings, one of them a missing diagnostic the BNF oracle could not
see; a cone whose leaves are the derivation's; and a Lean project under
`verify/` that proves the lexer's departures from the BNF are exactly the ones
it reports. `Tptp.bnf_version/0` does not move: the grammar was not regenerated.

### Added

- `TPTP0112`, a quoted atom or distinct object whose body holds a byte that
  `<sq_char>` or `<do_char>` does not admit: a tab, a control character, a lone
  backslash, or a byte outside ASCII. The token is emitted as before and the
  statement parses; the departure is now said rather than silent. The oracle
  property test's generator produces raw bytes, which is what had kept it from
  finding this.
- `verify/`, a Lean 4 project modelling `Tptp.Lexer.quoted_body`,
  `Tptp.Lexer.number` with its diagnostics, and `Tptp.Span`'s line index and
  lookups, with kernel-checked proofs of the properties the tests sample.
- `test/tptp/spacing_test.exs`, which tries every pair of fixed spellings
  through `Tptp.Printer.Spacing` and the lexer.

### Changed

- `Tptp.Derivation.cone/2` keeps each node's `parents` as written rather than
  filtering them to the retained names. Every parent that resolves is an
  ancestor and was retained anyway, so the filter only ever dropped a name that
  resolved to nothing — and with it, turned a node the derivation did not count
  as a leaf into a leaf of its cone. A node is now a leaf of its cone exactly
  when it is a leaf of the derivation. `verify/Tptp/Derivation.lean` proves
  the closure fact the change rests on.

### Fixed

- A `.` at bracket depth zero followed by a digit was reported as an illegal
  character and did not end the statement, so `fof(a, axiom, p).1` absorbed
  what followed. The lookahead was unnecessary: a number is scanned from its
  own leading digit, so a `.` the scan loop reaches is never part of one.
- `TPTP0110` was raised on `007e1` and `-00E+1`, which are `<real>`s:
  `<decimal_exponent>` begins with `<integer_digits>`, which admits a leading
  zero. The exponent-only form is now exempt; `007.5e1`, `007` and `00/3` are
  still reported.
- `:max_statements` reported `TPTP0002` on a file holding exactly that many
  statements, with a hint to raise the limit to read a rest that did not exist.
  It is now raised only when a statement is left unread.
- `Tptp.Printer.Spacing.space?/2` put no space between `@` and a bare `-`,
  which re-lexes as `@-`. No tree produces that pair, but the rule's contract
  says it never merges two tokens, and now it does not.

## [0.2.0] - 2026-10-13

Derivations and TSTP solution files are read as structure, and the SZS reader
accepts two more shapes systems print in practice.

### Added

- `Tptp.Statement.Annotated.role_word/1` and `subrole/1`, for the sub-role form
  `<lower_word>-<general_term>` (`interpretation-domains`, `type-datatype`).
  `Tptp.Lint.Context.role/1` answers the word for either form.
- `Tptp.Szs.blocks/2` takes `prefix: regex | [regex]`, removed from every body
  line in the order given; `Tptp.Szs.prefix/1` names the two that occur
  (`:starexec`, `:line_comment`). The block records what was removed.
- `Tptp.Derivation.from_file/1` and `from_string/2` read the `source`
  annotations of a derivation as a graph: `Tptp.Derivation.Node` per statement,
  with its `origin` classified and its parents resolved by name, and
  `Tptp.Derivation.Step` per inference record, nested records flattened
  innermost first and `status(thm)` resolved through `Tptp.Szs.Ontology`.
  `ancestors/2`, `descendants/2`, `cone/2`, `acyclic?/1` and `topological/1`
  query it; `cone/2` returns a sub-derivation whose `file` prints.
- `TPTP0507`, a node of a derivation derived from itself. Reading a derivation
  also reports `TPTP0503` and `TPTP0504`, which are `Tptp.Lint`'s codes for the
  same two findings.
- `Tptp.Tstp.from_string/2` and `from_file/2` read a TSTP solution file, or a
  SystemOnTPTP `X2TPTP` reply, into a `Tptp.Tstp.Solution`: the `% Key : value`
  header with its continuation lines and its order, the `Result` and `Output`
  values through `Tptp.Szs.Ontology`, the derivation as a `Tptp.File`, and the
  archived `ORIGINAL SYSTEM OUTPUT` section as text for `Tptp.Szs` to read.
  Anything that is not a solution file is `{:error, :not_tstp}`.

### Changed

- `t:Tptp.Szs.block/0` gains `prefix: [Regex.t()]` (`[]` when nothing was
  stripped). Code matching the map exhaustively needs the key.
- The SZS readers accept `SZS status` and `SZS output start|end` at the start of
  a line with no comment character before them, as Paradox prints them. Only
  horizontal white space may precede `SZS` in that form. The `for` value may be a
  path with a `:suffix`; it is taken whole.
- `Tptp.Lint.Rules.Role` checks the `<lower_word>` of a sub-role, `Tptp.Lint`
  collects a `type-datatype` typing as a declaration, and `Tptp.Query.roles/1`
  counts a sub-role under its word.
- `Tptp.Printer` writes a sub-role closed up on its `-`, as the TPTP does, rather
  than `interpretation - domains`, which does not parse again. The space stays
  before a number-like token, where the lexer would read `- 1` as one integer.

### Fixed

- `inspect/1` of an annotated statement with a sub-role raised
  `FunctionClauseError`, and `Tptp.Lint` reported such a statement's typing as
  having no `type` role (a false `TPTP0405`).

## [0.1.3] - 2026-10-11

The SZS reader accepts the status and output lines systems print in practice, and
`Tptp.Span` resolves a line and column back to a byte offset.

### Added

- `Tptp.Span.offset/3`, the inverse of `line_column/2`: a one-based line and byte
  column to a byte offset, as `{:ok, offset}`, or `:error` for a line the index
  does not have, a column below one, or a column past the line's line feed. The
  index does not record the source's length, so a column on the last line is not
  bounded above.

### Changed

- The SZS readers (`Tptp.Szs.status/1`, `statuses/1`, `value/1`, `success?/1` and
  `blocks/1`) accept the framing systems print in practice: `#` as well as `%`,
  any text before it on the line (StarExec's elapsed-time prefix), and no
  `for <problem>` (E). The value and dataform are still looked up in
  `Tptp.Szs.Ontology` as written.
- The problem in `t:Tptp.Szs.status/0`, `t:Tptp.Szs.unknown/0` and
  `t:Tptp.Szs.block/0` is `binary() | nil`, `nil` when the line names none. Code
  that matches the problem as a binary needs a clause for `nil`. A block opened
  without a problem is closed only by an `end` without one, and likewise with.
- `Tptp.Szs.status_line/3` and `Tptp.Szs.output_block/3` take `nil` for the problem
  and then leave out `for <problem>`, so what the readers return can be written
  back.

### Fixed

- A status line no longer takes its problem or comment from the following line:
  the separators were `\s`, which matches a line feed, so
  `"% SZS status Theorem\nfor X"` was read as a status for `X`.

## [0.1.2] - 2026-09-30

Re-release of 0.1.1 for the Zenodo archive; no changes to the library.

## [0.1.1] - 2026-09-29

The SZS ontologies are now read from the TPTP World's BNF for them rather than
transcribed, which brings the `isa` hierarchy with it.

### Added

- `CITATION.cff` and `.zenodo.json` for archiving releases on Zenodo; `CITATION.cff` is
  shipped in the Hex package.

### Changed

- `Tptp.Szs.Ontology` is now generated by `mix tptp.gen` from the TPTP World's
  `SZSOntology.bnf` (<https://github.com/TPTPWorld/SZSOntologies>), vendored at
  `priv/bnf/SZSOntology.bnf` and attributed in `NOTICE`. The 112 values and their
  three ontologies are unchanged; `values/0` now lists them in the BNF's order.
- The SZS `isa` hierarchy is modelled, read off the BNF's rules: `parents/1`,
  `children/1`, `ancestors/1`, `descendants/1`, `isa?/2`, `ontologies/0` and
  `arguments/1` (`[:unknown, :success]` for `Assumed`, `[]` otherwise). It is a
  DAG, not a tree — `Theorem` has three parents.
- `Tptp.Szs.Page` holds what the BNF does not carry and the ontology page does:
  `mnemonic/1`, `from_mnemonic/1`, `from_status_value/1` and `describe/1`, transcribed
  by hand as before. `Tptp.Szs.Ontology` delegates to it, so those calls are
  unchanged; `Ontology.source/0` now names the BNF and `Page.source/0` the page.
- `priv/bnf/SyntaxBNF-v9.3.1.3` is re-vendored from
  <https://github.com/TPTPWorld/SyntaxBNF>, whose file differs from the published
  page under the same version number: `unknown` is gone from `<source>`, and the
  `<status_value>` rule is gone while `<inference_status>` still references it.
  The generated grammar is byte-for-byte what it was, since the library already
  dropped `unknown`; that departure is now the BNF's own and
  `Tptp.Bnf.Generator.departures/0` lists three.
- `Tptp.Bnf.Vocabulary.status_value_values/0` is taken from the SZS BNF's
  `<inference_status_value>`, under the name the `SyntaxBNF` references: 47 values,
  the success ontology less its type-check and verification branches, where the
  page's `<status_value>` listed 34.

### Removed

- `subontology/1` of `Tptp.Szs.Ontology`, which stood in for the hierarchy while it was
  unpublished. `isa?(value, :semantic_success)` and its siblings say the same, and
  more.

## [0.1.0] - 2026-09-11

First release. The parser is generated from TPTP BNF v9.3.1.3, and the SZS values are
transcribed from the ontology published at <https://szs.tptp.org>. Every problem and
axiom file of TPTP v9.3.1 is read through it; the four it refuses are defects in the
files, and are recorded under Notes below.

### Added

- `Tptp.from_string/2`, `from_file/2` and the `!` variants, plus `stream_string!/1`
  and `stream_file!/2` for input too large to hold as statements.
- A resumable hand-written lexer with byte-accurate spans, and a statement splitter
  that bounds the blast radius of malformed input to one statement.
- An LALR(1) parser generated from the vendored BNF by `mix tptp.gen`, and a CST
  whose node tags are BNF nonterminals. No elaboration, no typing, no inference:
  explicit type arguments are recorded verbatim, in source order, with spans.
- `Tptp.Node.value/1`, the canonical atomic word behind a leaf's spelling, so that
  `'p'` and `p` are one symbol everywhere they are identified — the symbol table,
  statement names, inference parents and `include` selections all key on it.
- `Tptp.Node.new/3` for consumers that emit TPTP rather than read it, with the
  print-and-reparse round trip as the validity check for a constructed tree.
- `include` resolution over a pluggable resolver — `Fs`, `Http`, `Cascade`, `Map`
  and the default `None` — with cycle detection, formula selection and a `Tptp.Unit`
  that keeps both the flattened statement list and the include tree.
- Lint rules over one fused walk. The undeclared-symbol rule applies to the dialects
  written with `thf` alone — TH0, TH1, DH0, DH1 and NHF — since the TPTP language
  page gives TFF, TXF, TCF and NXF default typing, `($i,...,$i) > $o` for a predicate
  and `($i,...,$i) > $i` for a function, and says THF "does not admit default
  typing".
- `Tptp.Query`: the dialect of a file or a unit, `rank/1` and `dialects/0` for the
  total listing order, and `within?/2` as a **partial** order over the dialects. They
  are not a line — TCF and the non-classical languages are branches — so `within?/2`
  answers a containment question and is not a sort comparator.

  It recognises the dependently typed higher-order dialects, DH0 and DH1. What a `!>`
  binds is the whole difference: `!>[A: $tType]` abstracts over a type and is
  polymorphism, `!>[A: nat]` abstracts over a term and is a dependent type, and the
  same distinction separates `list: $tType > $tType` from `fin: nat > $tType`.
  Checked against the TPTP's own `SPC` header over the 26,021 problems of v9.3.1 that
  carry one: 85 DH0 and 46 DH1 identified exactly, with no TH0 or TH1 problem misread
  as either.

  TXF is recognised by its FOOL constructs and not only by the three that have a node
  kind of their own. A `$o` variable, a formula or `$true`/`$false` in a term
  position, a declared `$o` argument type, `$ite` and `$distinct` all carry it, so
  all 340 TX0 problems in the library are classified correctly, with no false
  positive among the 2,251 TF0, 679 TF1 and 148 TX1 problems beside them.

- `Tptp.analyze/2` and `Tptp.Analysis`: the file, its diagnostics, the symbol table
  and the dialect from a single traversal, `Tptp.Lint.scan/2`, of which
  `Tptp.Lint.run/2`, `run_unit/2` and `table/1` are projections. An opt-in line index
  turns span offsets into line and column once rather than once per diagnostic, and
  input that does not parse still yields an analysis carrying the diagnostics that
  record the failure.
- `Tptp.Analyzer`, a behaviour for a named diagnostic producer over a
  `Tptp.Analysis`, with `run_all/3` dispatching by dialect, `{:exactly, dialects}`
  for an analyzer that means the dialects it named, and a raising analyzer contained
  as a `TPTP0800` diagnostic naming it. `Tptp.Lint` implements it as `:tptp_lint`.
- Three printers: canonical, pretty (`Inspect.Algebra`) and format-preserving, the
  last of which backs `mix tptp.format` and provably changes no token.
- `Inspect` implementations for `Tptp.File`, `Tptp.Unit`, `Tptp.Node`,
  `Tptp.Analysis`, `Tptp.Lint.Table` and both statement structs, each printing a
  summary in constant time rather than the source binary and every node that points
  into it. `inspect(term, structs: false)` still shows the map.
- `Tptp.Szs` for the status lines provers print, over the 112 published SZS values.
- Diagnostics on every stage, tiered by code, never raised at the caller.
- `mix tptp.lint`, a command line over `Tptp.analyze/2`. It prints
  `path:line:column: severity: message [CODE]` and exits non-zero where anything at
  or above `--severity` was reported; `--include` resolves the graph and lints the
  unit, `--only` and `--suppress` filter by code, and `--format json` emits one
  object per line.
- `mix tptp.corpus`, which reads a local TPTP library through the parser and writes
  [CORPUS.md](reports/CORPUS.md), and `mix tptp.census`, which records where that
  library applies a type constructor and in which dialects
  ([CENSUS.md](reports/CENSUS.md)) — including the files applying one at arity ≥ 2
  over a type variable, which is the one shape an elaborator cannot monomorphise into
  a fresh sort. A nightly workflow sweeps the library entire; a pull request sweeps
  one file in five.

  Both sweeps parse each file in its own process under a `max_heap_size` ceiling,
  with `--heap` as the total across workers and a serial retry for a file that
  exceeds its share. A file's size does not predict its parse: the corpus runs from
  2.5 to 111 bytes per CST node, so bounding a sweep by bytes of source bounds the
  wrong quantity.

- FINDINGS.md: what the four unparseable `SYN000*2.p` files
  were hiding from every stage after the parser. With the announced fix applied to
  copies, two further defects in those files surfaced, and a sweep of the library for
  anything else a skipped file could conceal showed three rules of this library's to
  be wrong. Each finding carries its citation and a command reproducing it, and the
  checks that found nothing are recorded with them.

### Notes

- Zero runtime dependencies. `yecc`, `:crypto`, `:inets` and `:ssl` ship with OTP.
- No atom is ever created from input. A custom Credo check enforces it, because the
  atom table is never collected and this library reads untrusted files.
- The TPTP is this library's ground truth: where the two disagree the parser is
  wrong, being generated from the published BNF, and correcting it by hand would make
  it a parser for something else. Where the TPTP's own published sources disagreed
  with each other, the disagreement was reported upstream rather than worked around.
  Six were carried during development; BNF v9.3.1.3 and the SZS ontology's move to
  <https://szs.tptp.org> resolve all of them.
- Four library files do not parse, and both reasons are defects in the files.
  `SYN000-2.p`, `SYN000+2.p` and `SYN000^2.p` use `theory(equality)` as an inference
  parent, which `<source>` has not derived since v9.3.1.2; that was fixed upstream on
  10/09/26 — see <https://tptp.org/TPTP/Distribution/BuggedProblems-v9.3.1.txt> — and
  all three parse against the corrected text, so they leave
  `Mix.Tasks.Tptp.Corpus.known_failures/0` when the distributed tarball carries the
  edit. `SYN000_2.p` carries a second and independent one, reachable only once the
  first was resolved: it writes `introduced(assumption,[from,the,world,[]])` where
  both the BNF and the TPTP language page state
  `introduced(<intro_type>,<useful_info>,<parents>)`, and the other three dialects'
  copies of the same file write `introduced(assumption,[from,the,world],[])`.
  Reported upstream on 2026-09-11.
- `SYN000^2.p` carries a further defect that only surfaces once it parses: its
  `let_tuple_4` applies `qll @ a @ b`, and nothing declares `qll`. THF admits no
  default typing, so that is an error, and `TPTP0501` reports it. `ql`, declared as
  `$int > $int > $o`, has exactly the type the use needs, so it is presumably a
  typo. Reported upstream on 2026-09-11.
- The SZS `isa` hierarchy is deliberately not modelled: it is published only as
  diagrams, and guessing at it would put unverifiable relations into a library whose
  contract is faithfulness. (Modelled from the SZS BNF since 0.1.1.)
- One condition the TPTP states is not checked: "If a symbol's type is declared more
  than once, and the types are not the same, that's an error." A symbol is a name and
  an arity — "Symbols may be overloaded with different arity signatures, and are
  treated as different symbols" — so this compares two declarations at the same
  arity, and `Tptp.Lint.Table` keys on the name alone and cannot express it yet.

[0.5.1]: https://github.com/jcschuster/tptp/compare/v0.5.0...v0.5.1
[0.5.0]: https://github.com/jcschuster/tptp/compare/v0.4.3...v0.5.0
[0.4.3]: https://github.com/jcschuster/tptp/compare/v0.4.2...v0.4.3
[0.4.2]: https://github.com/jcschuster/tptp/compare/v0.4.1...v0.4.2
[0.4.1]: https://github.com/jcschuster/tptp/compare/v0.4.0...v0.4.1
[0.4.0]: https://github.com/jcschuster/tptp/compare/v0.3.6...v0.4.0
[0.3.6]: https://github.com/jcschuster/tptp/compare/v0.3.5...v0.3.6
[0.3.5]: https://github.com/jcschuster/tptp/compare/v0.3.4...v0.3.5
[0.3.4]: https://github.com/jcschuster/tptp/compare/v0.3.3...v0.3.4
[0.3.3]: https://github.com/jcschuster/tptp/compare/v0.3.2...v0.3.3
[0.3.2]: https://github.com/jcschuster/tptp/compare/v0.3.1...v0.3.2
[0.3.1]: https://github.com/jcschuster/tptp/compare/v0.3.0...v0.3.1
[0.3.0]: https://github.com/jcschuster/tptp/compare/v0.2.1...v0.3.0
[0.2.1]: https://github.com/jcschuster/tptp/compare/v0.2.0...v0.2.1
[0.2.0]: https://github.com/jcschuster/tptp/compare/v0.1.3...v0.2.0
[0.1.3]: https://github.com/jcschuster/tptp/compare/v0.1.2...v0.1.3
[0.1.2]: https://github.com/jcschuster/tptp/compare/v0.1.1...v0.1.2
[0.1.1]: https://github.com/jcschuster/tptp/compare/v0.1.0...v0.1.1
[0.1.0]: https://github.com/jcschuster/tptp/releases/tag/v0.1.0
