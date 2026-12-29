defmodule Tptp.Printer.Canonical do
  @moduledoc """
  Prints a concrete syntax tree to TPTP, deterministically and without comments.

      iex> {:ok, file, []} = Tptp.from_string("fof( a , axiom , p(X)&q ).")
      iex> Tptp.Printer.Canonical.to_string(file)
      "fof(a, axiom, p(X) & q)." <> "\\n"

  ## Contract

  `from_string(print(tree))` yields a tree with the same shape as `tree`, where
  shape is `Tptp.Node.shape/1`: kinds, texts and structure, with positions removed,
  since printing relocates everything. The property is verified over the whole TPTP
  library.

  ## Parenthesisation

  The printer neither introduces nor removes parentheses. A formula language
  without a precedence table would ordinarily require parenthesising every
  subterm, but the tree already records where the parentheses occurred:
  `<fof_unitary_formula> ::= (<fof_logic_formula>)` is retained as a node rather
  than spliced away, so that `a | (b | c)` and `(a | b) | c` are distinct trees.
  The round trip therefore follows from fidelity rather than from
  over-parenthesisation.

  ## Spellings

  `Tptp.Printer.Shapes` determines how each node kind is written and is generated
  from the same BNF as the parser, in the same `mix tptp.gen` run. A hand-written
  printer would agree with the grammar only until the grammar was regenerated.

  ## Empty collections

  `[]` is a `general_list` with no children, and a `~` connective is a leaf with
  neither children nor text. Both are childless, so the shape is consulted before
  the leaf case; the reverse order prints every empty list as nothing, rendering
  `inference(r, [], [a])` as `inference(r,, [a])`.

  ## Spacing

  Sufficient for legibility and never sufficient to alter the token sequence. No
  space precedes `)`, `]`, `}`, `,`, `.` or `:`; none follows `(`, `[` or `{`; and
  none precedes an opening bracket following a word or a prefix operator, so `p(a)`
  and `![X]:` are reproduced as written. A single space is emitted elsewhere, which
  prevents two adjacent operators from combining into a third.
  """

  alias Tptp.Node
  alias Tptp.Printer.Shapes
  alias Tptp.Printer.Spacing
  alias Tptp.Statement.Annotated
  alias Tptp.Statement.Include
  alias Tptp.Token

  @typedoc "Anything this printer knows how to write."
  @type printable :: Node.t() | Tptp.Statement.t() | Tptp.File.t() | Tptp.Unit.t()

  @doc """
  Print as iodata, which is what to hand `IO.write/2` or `:file.write/2`.

  Building iodata rather than a binary is the difference between one allocation per
  fragment and one copy of the whole file per concatenation, and a 455 MB axiom set
  makes that difference visible.
  """
  @spec to_iodata(printable()) :: iodata()
  def to_iodata(%Node{} = node), do: node |> tokens() |> Spacing.join()

  def to_iodata(%Annotated{} = statement), do: statement |> tokens() |> Spacing.join()
  def to_iodata(%Include{} = statement), do: statement |> tokens() |> Spacing.join()

  def to_iodata(%Tptp.File{} = file), do: Enum.map(file.statements, &[to_iodata(&1), ?\n])

  def to_iodata(%Tptp.Unit{} = unit) do
    unit
    |> Tptp.Unit.statements()
    |> Enum.map(fn {_id, statement} -> [to_iodata(statement), ?\n] end)
  end

  @doc """
  Print as a binary.

      iex> {:ok, statement, []} = Tptp.Parser.statement_from_string("cnf(c,axiom,p|~q).")
      iex> Tptp.Printer.Canonical.to_string(statement)
      "cnf(c, axiom, p | ~q)."
  """
  @spec to_string(printable()) :: binary()
  def to_string(printable), do: printable |> to_iodata() |> IO.iodata_to_binary()

  @doc """
  Write a file's canonical form to disk.
  """
  @spec to_file(printable(), Path.t()) :: :ok | {:error, File.posix()}
  def to_file(printable, path), do: File.write(path, to_iodata(printable))

  @doc """
  The token sequence a printable spells out, before any white space is chosen.

  Public because `Tptp.Printer.Pretty` starts here: it decides only where the line
  breaks go, so it must be spelling the same tokens as this module rather than a
  parallel set that could drift from them.

      iex> {:ok, statement, []} = Tptp.Parser.statement_from_string("fof(a,axiom,p&q).")
      iex> Tptp.Printer.Canonical.tokens(statement)
      ["fof", "(", "a", ",", "axiom", ",", "p", "&", "q", ")", "."]
  """
  @spec tokens(printable()) :: [binary()]
  def tokens(printable), do: tokens(printable, [])

  # Each clause prepends to the tokens that follow it: appending instead would copy a
  # subterm's tokens once per enclosing level, quadratic in a deeply nested formula.
  defp tokens(%Annotated{} = statement, rest) do
    rest = annotations(statement, [")", "." | rest])
    rest = tokens(statement.role, ["," | tokens(statement.formula, rest)])

    [Atom.to_string(statement.language), "(" | tokens(statement.name, ["," | rest])]
  end

  defp tokens(%Include{} = statement, rest) do
    ["include", "(" | tokens(statement.file_name, selection(statement, [")", "." | rest]))]
  end

  defp tokens(%Node{children: [], text: text}, rest) when is_binary(text), do: [text | rest]

  defp tokens(%Node{kind: kind, children: children}, rest) do
    case Shapes.shape(kind, length(children)) do
      {:separated, separator} -> separated(children, separator, rest)
      nil -> unshaped(kind, children, rest)
      items -> fill(items, children, rest)
    end
  end

  defp separated([], _separator, rest), do: rest
  defp separated([child], _separator, rest), do: tokens(child, rest)

  defp separated([child | children], separator, rest) do
    tokens(child, [separator | separated(children, separator, rest)])
  end

  defp unshaped(kind, [], rest), do: List.wrap(Token.spelling(kind)) ++ rest
  defp unshaped(_kind, children, rest), do: List.foldr(children, rest, &tokens/2)

  defp fill([], _children, rest), do: rest

  defp fill([:slot | items], [child | children], rest) do
    tokens(child, fill(items, children, rest))
  end

  defp fill([:slot | items], [], rest), do: fill(items, [], rest)
  defp fill([literal | items], children, rest), do: [literal | fill(items, children, rest)]

  defp annotations(%Annotated{source: nil}, rest), do: rest
  defp annotations(%Annotated{source: source, info: nil}, rest), do: ["," | tokens(source, rest)]

  defp annotations(%Annotated{source: source, info: info}, rest) do
    ["," | tokens(source, ["," | tokens(info, rest)])]
  end

  defp selection(%Include{selection: nil}, rest), do: rest

  defp selection(%Include{selection: selection, space_name: nil}, rest) do
    ["," | tokens(selection, rest)]
  end

  defp selection(%Include{selection: selection, space_name: space}, rest) do
    ["," | tokens(selection, ["," | tokens(space, rest)])]
  end
end
