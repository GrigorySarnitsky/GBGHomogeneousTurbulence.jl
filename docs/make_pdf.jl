# Build the documentation as one PDF, on demand: `julia --project=docs docs/make_pdf.jl`.
# The PDF lands in docs/build-pdf/. Nothing calls this script: the site build and the push hook use
# docs/make.jl alone.
#
# The modules, the page list and the setup are read from docs/make.jl rather than repeated here, so a
# page added to the site reaches the PDF without a second edit. The PDF leaves out the decision log:
# it is append-only history, about a third of the printed pages, and stays on the website.

using Documenter

const DOCS = @__DIR__
const SITE_SCRIPT = joinpath(DOCS, "make.jl")
const DECISION_LOG_URL = "https://grigorysarnitsky.github.io/GBGHomogeneousTurbulence.jl/stable/decisions/"


# ---- what docs/make.jl sets up -------------------------------------------------------------------

# Run every top-level statement of docs/make.jl except its two builds, and keep the arguments of its
# makedocs call.
iscall(ex, name) = ex isa Expr && ex.head === :call &&
                   (ex.args[1] === name || (ex.args[1] isa Expr && ex.args[1].head === :. &&
                                            ex.args[1].args[end] == QuoteNode(name)))

site_arguments = Dict{Symbol,Any}()
for ex in Meta.parseall(read(SITE_SCRIPT, String); filename = SITE_SCRIPT).args
  if iscall(ex, :makedocs)
    for arg in ex.args[2:end]
      arguments = arg isa Expr && arg.head === :parameters ? arg.args : [arg]
      for kw in arguments
        kw isa Expr && kw.head === :kw && (site_arguments[kw.args[1]] = kw.args[2])
      end
    end
  elseif !iscall(ex, :deploydocs)
    Core.eval(Main, ex)
  end
end
for name in (:sitename, :modules, :pages, :plugins)
  haskey(site_arguments, name) || error("docs/make.jl: its makedocs call has no `$name` to reuse")
end

without_decision_log(entry) = entry
without_decision_log(entry::Pair) =
  entry.second isa AbstractVector ? entry.first => Any[without_decision_log(e) for e in entry.second
                                                       if !(e isa Pair && e.second == "decisions.md")] :
                                    entry
pages = Any[without_decision_log(e) for e in Core.eval(Main, site_arguments[:pages])]

# The Architecture page points at the decision log's page, which the PDF does not have: point it at
# the website instead. The page is the build-time copy docs/make.jl writes, regenerated every build.
let path = joinpath(DOCS, "src", "architecture.md")
  text = read(path, String)
  occursin("](decisions.md)", text) ||
    error("docs/src/architecture.md: the link to the decision log page has changed; update docs/make_pdf.jl")
  write(path, replace(text, "](decisions.md)" => "]($DECISION_LOG_URL)"))
end


# ---- links to a whole page -----------------------------------------------------------------------

# Documenter's LaTeX writer turns a link to a whole page into \href{page.md}, a link to a file that
# leads nowhere in a PDF. Point it at the page's first heading instead, which the writer labels.
const LaTeXWriter = Documenter.LaTeXWriter
function LaTeXWriter.latex(io::LaTeXWriter.Context, node::Documenter.MarkdownAST.Node,
                           link::Documenter.PageLink)
  io.in_header && return LaTeXWriter.latex(io, node.children)
  fragment = link.fragment
  if isempty(fragment)
    for child in link.page.mdast.children
      if child.element isa Documenter.AnchoredHeader
        fragment = Documenter.anchor_label(child.element.anchor)
        break
      end
    end
  end
  if isempty(fragment)
    LaTeXWriter.wrapinline(() -> LaTeXWriter.latexesc(io, Documenter.pagekey(io.doc, link.page)), io, "href")
  else
    LaTeXWriter.wrapinline(() -> LaTeXWriter._print(io, LaTeXWriter._hash(fragment)), io, "hyperlinkref")
  end
  LaTeXWriter._print(io, "{")
  LaTeXWriter.latex(io, node.children)
  LaTeXWriter._print(io, "}")
  return
end


# ---- the build -----------------------------------------------------------------------------------

makedocs(;
  root      = DOCS,
  build     = joinpath(DOCS, "build-pdf"),
  sitename  = Core.eval(Main, site_arguments[:sitename]),
  modules   = Core.eval(Main, site_arguments[:modules]),
  plugins   = Core.eval(Main, site_arguments[:plugins]),
  pages,
  format    = Documenter.LaTeX(platform = "native"),
  remotes   = nothing,
  checkdocs = :none,   # the site build checks the docstrings; this one only typesets them
  doctest   = false,
  warnonly  = true,    # the site build is the one that must be clean
)
