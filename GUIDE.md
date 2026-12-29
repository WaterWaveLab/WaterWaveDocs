<!-- Dr. Denys Dutykh (WaterWaveLab, https://waterwavelab.org) -->

# Writing a book and pages with WaterWaveDocs

Build [the first book](README.md#the-first-book) before adding more pages. Decide which examples and measurements should appear in both editions. A shared program or table keeps the two answers together.

## An internal preview

For a private library whose licence is undecided, put `private = true` in the `[waterwavelab]` table of its project and use a version ending in `-DEV`. The book and the pages state that no public licence has been selected. Source links open the local Markdown. The reading list uses local links and the pages ask search engines to skip indexing. Remove the flag and supply the chosen licence before building a released edition.

For every authored book the self-contained Typst sources are in `docs/build/manual-source/`. From that folder run `typst compile --root . manual/manual.typ manual.pdf`. This uses the same examples, figures and measured values as the original build.

To put a first example above the citation on page two, pass its contents as `verso` in `manual.with`. Leave this argument out to keep the usual title and citation pages.

## Writing the pages

List the basenames of the files in `docs/src` in `PAGES`, in reading order with `index` first. The package and its dependencies must be loadable from its project. For instance `PAGES = index examples reference` makes three pages.

Give each file in `docs/src/` one plain level-one title and a short opening paragraph. The first sentence describes the page in `llms.txt`, in search engines and where the page is shared. Give it 20 to 300 characters. The list `llms.txt` also names the sections of each page. Use distinct level-two headings for the sections in the sidebar and the contents of an automatic manual. Put an `@docs` block below each heading to group related names. Move a group to its own file and add its basename to the Makefile to give it its own page. The linked summary takes the first sentence after each signature. Keep this sentence short and each entry small enough for one printed page.

Use paragraphs, emphasis, code spans, bullet lists, notes, pipe tables and simple filenames. Begin each docstring with its indented signature. The list of names in the book prints it, so name in it the options that a user needs most, with their default values. A call may continue on a second line. Include a `jldoctest` fence with prompts and expected output for every example. Begin each example of a docstring with `using` and the name of the library, since a reader or an agent may paste it alone. The build runs it that way and stops at an unknown name. A program without prompts gives its answer after a line `# output`, and the pages show this answer in a block of its own. A name after the fence language shares state within a page. Link a code name with `@ref`.

Use double backquotes or a `math` fence for mathematics. The label command at the end of a display supplies a stable name beginning with `eq-`. Unlabelled displays use their position. Link to `theory.md#eq-limit` or `theory.md#fig-breather` with ordinary descriptive text. Numbers follow automatically. Cite articles and books with `[key](@cite)` in pages or `[Author (Year)](@cite:key)` inside Julia docstrings (so Julia's `?name` help prints the readable author and year while the web pages link directly to the bibliography), and give author, year or date, title, journal or publisher, and DOI in `docs/refs.bib`. An old work without a DOI takes the address of a public scan in `url`. Credit the authors who proposed and derived every physical model, exact solution, benchmark, and numerical method across the pages, tutorials, manual chapters, `models.json`, and docstrings using verified entries from the library. A page prints the authors and the year, as in "see Dean and Dalrymple (1991), p. 62", so write the citation as a part of the sentence, never in parentheses and never as the opening word of a sentence. The bibliography follows the last web chapter in order of first use and appears as a link in the sidebar of every page. See [two articles and a book](test/refs.bib). The first page ends with the section "Cite the library", written from `Project.toml` and `LICENSE`. The licence file must contain `MIT License` or `GNU AFFERO`.

For an automatic manual, put a local drawing in a separate image paragraph with a caption as its alternative text. The filename supplies the label. Use a transparent SVG with a viewBox, accessible name and no scripts, styles or external resources. Give axes, text, data lines and points the classes `axes`, `labels`, `curve` and `sample`. The [stylesheet](book.css) supplies slate, ink, navy and wine in each theme. Set matching light stroke and fill attributes for the PDF and standalone drawing.

## Writing a separate book

Supply the name, version and authors in the library project and a line such as `license: MIT` in its [CITATION.cff](test/Demo/CITATION.cff). Start [docs/manual/manual.typ](test/Demo/docs/manual/manual.typ) with the following lines. Optional arguments `opening:` and `guide:` put content on the title and contents pages.

```typst
// Dr. Denys Dutykh (WaterWaveLab, https://waterwavelab.org)
#import "/WaterWaveDocs/manual.typ": *
#show: manual.with(title:"Halfway")
```

Write ordinary Typst in this folder. An included file that calls the helpers needs the same import. Label a displayed equation after the closing dollar sign to number it. Use `#theorem[... ] <order>` and refer to it with `@order`. The functions `definition`, `lemma`, `proposition`, `remark` and `proof` work the same way. Statements share a counter within each top-level section. Proofs are unnumbered. Cite a work with `@key` and place `#bibliography("/refs.bib",style:"/WaterWaveDocs/references.csl")` where you want the list. Use `#reference()` once for the public names, arranged by web page and group with their first sentences. Use short headings.

The [page](test/Demo/docs/src/index.md) and the [book](test/Demo/docs/manual/manual.typ) share the material below. Put each block in its own paragraph. The figure label starts with `fig-` and ends with the filename without its extension. This gives a drawing the same number in the book and on the web.

| Typst | Markdown | Source under `docs/` |
| --- | --- | --- |
| `#example("half")` | `[half](@example)` | [examples/half.jl](test/Demo/docs/examples/half.jl) |
| `#number("distance")` | `[distance](@number)` | [numbers.json](test/Demo/docs/numbers.json) |
| `#numbers-table("points")` | `[points](@table)` | The same file |
| `#drawing("interval", caption:[The marks.]) <fig-interval>` | `[The marks.](@drawing:interval)` | [figures/interval.svg](test/Demo/docs/figures/interval.svg) |
| `#animation("wave_anim", caption:[The wave propagation.]) <fig-wave_anim>` | `[The wave propagation.](@animation:wave_anim)` | `docs/figures/wave_anim.gif` and synchronized key-frame `docs/figures/wave_anim.svg` |
| Data behind a drawing | `[Measured heights](@data:heights)` | Only the named CSV file in `data/heights.csv` is copied |
| `#theorem[...] <equal>` | `[equal](@manual)` | A label in the book |
| `#notation()` | `[waves](@notation)` | Optional `notation.json` |

A reference such as `[equal](@manual)` or `[why it halves](@manual:equal)` prints on the page as the number of the section or statement with its page in the manual, and your own words between the brackets do not appear. Write the sentence for this text, for example "See [equal](@manual) for the proof". The build refuses an article before such a reference.

Write short Julia programs that print plain text. Each file in `docs/examples/` runs once per build, in filename order, in its own Julia process with the library project active. The processes share a temporary working directory. Only standard output goes into the book and pages. Errors and empty answers stop the build. All programs also run once in a single session, in the order of the pages, because readers paste them so. The build stops when one of them fails there or prints something else. Give a value no name that another program gives to a function, and leave words such as `error` and `step` to Julia. Keep lines short enough for print. A line that holds only `##` divides a longer program into parts. The program still runs once, and `[half-2](@example)` shows its second part with the answer of that part.

Give a scalar a `value` and a `digits` count of decimal places. Give a table a `header`, a `digits` count per column and `rows`. The tool rounds once for both editions and groups digits from ten thousand upwards. Strings keep their printed precision. The strings `"1.03e-12"` and `"0.00021"` become 1.03 × 10⁻¹² and 2.1 × 10⁻⁴. Numeric minus signs print as −. Regenerate the numbers before building if the calculation changes.

A list such as `{"waves": [["c_g", "Group speed", "m/s"]]}` gives symbol, meaning and unit. Use plain text in cells and letters, digits or underscores in symbols. The manual sets subscripts after underscores and divides lists longer than twelve symbols into two columns. For another list use `#notation(key:"fluid")` and `[fluid](@notation)`. Drawings float unless given `placement:none`.

The build stages the book, shared files and theme in a temporary Typst root. The absolute import above refers to that root. Typst warnings stop the build. A query reads the number and physical page of each labelled heading, equation, statement and figure to make links such as `manual.pdf#page=4`. Keep the default page numbers. Use the helpers for facts that occur twice. The checks cannot compare prose or formulae written independently.

## Writing a tutorial

Give the reader one concrete scientific or computational decision to make, such as choosing a model for a broadband sea, reversing a trajectory within a memory budget, or deciding when single precision is safe. Organize a library's tutorials in a progressive sequence: a short first physical decision with zero extra dependencies, a breakdown-and-guardrail tutorial showing where a plausible shortcut silently fails, an integration workflow connecting a user's own solver or dataset to the shared interface, and, where relevant, a mastery tutorial for mixed precision or extreme regimes.

Structure each tutorial as five acts in a single Julia file `docs/examples/tut_<slug>.jl`, separated by lines containing only `##`: first a hand-checkable prediction and baseline, second a quantitative confrontation that reveals real physics or numerics, third a controlled breakdown changing one condition so the naive answer fails and the library catches it, fourth a principled recovery verified with assertions, and fifth a boundary exercise followed by the units, coordinate conventions, assumptions, and diagnostic checks needed for a real record.

Print plain-text results and verify expected relationships with `@assert` in every step. For a file called `tut_shoaling.jl`, place `[tut_shoaling-1](@example)` through `[tut_shoaling-5](@example)` on `docs/src/tutorial-shoaling.md` and `#example("tut_shoaling-1")` through `#example("tut_shoaling-5")` in `docs/manual/tutorials.typ`. Because standalone execution uses Julia's hard top-level loop scope while the single-session check concatenates all examples in `Main`, never mutate a top-level binding inside a top-level `for` loop (use helper functions or comprehensions), give tutorial types, functions, and variables collision-free names, and qualify interface extensions with the library's full module name. Expose a `tutorials` target in the Makefile that runs each tutorial script standalone, generate tutorial figures and animations from deterministic CSV data in `docs/data/`, pair every animated GIF (`docs/figures/<key>.gif`) with a synchronized static key-frame montage SVG (`docs/figures/<key>.svg`) via `[caption](@animation:key)` and `#animation("key", ...)` so the web pages animate while the PDF manual and reduced-motion views show the matching frames with identical figure numbers, state which steps share a session, point to the proving sections in the manual, and link to the tutorials from the first page and `AGENTS.md`.

## Recording new mathematical findings in the book

Whenever new mathematical findings arise while building or verifying a library (new theorems, sharp bounds, exact identities, counterexamples, convergence proofs, scaling laws, or corrections to published formulas), place them in full inside the accompanying Typst book beside the code that verifies them. State all hypotheses and units explicitly, write every step of each proof in full, verify the formulas and constants independently in extended or exact arithmetic, credit prior work against its printed pages, and cross-reference the proved statements from the online pages so human readers and software agents can discover and cite them directly.

## Describing the models

A model is an equation of motion or a dispersion relation that the library can compute with. Write its description once in [docs/models.json](test/Demo/docs/models.json). The file is an ordered JSON array. Give every entry all the following fields.

| Field | What to write |
| --- | --- |
| `key`, `name` | A unique key such as `transport` and the heading a reader sees. Use letters, digits, underscores and hyphens in the key. One model has one key in all libraries, in scaled variables too, and two models never share a key, because the website joins the entries by it. The name must be clear without its neighbours. |
| `equation` | A single display in the [supported notation](#unicode-mathematics-and-julia-help), without delimiters. Use `aligned` for a system. Double each backslash in JSON. |
| `symbols` | A list of triples such as `["c", "Speed to the right", "m/s"]`. Use Unicode with an underscore before a subscript. Write mathematics inside a meaning between double backquotes, as in the facts. Give a dimensionless quantity the unit `1`. Write a power with a letter in it as `L^α` or `L^(β/4)`, and it is raised in the book and on the page. |
| `describes`, `assumes`, `suits` | What moves, the assumptions and when to choose this model. The first sentence of `suits` appears alone on the lists of models. Let it name the waves, and say after it what a test or an example measures. |
| `conserves`, `solutions` | State what is conserved and under which conditions. Give exact solutions or explain the limits of what is known. |
| `source`, `use` | Give a derivation or a precise reference, then a call the reader can try. |
| `covers` | The nonempty list of case names described by this entry. Give each name to one model only. |

Write each of the seven facts as one Markdown paragraph. Use single backquotes for code, double backquotes for mathematics with a slash for each fraction and parentheses around a product below it, as in ``` ``3a/(4d^3)`` ```, `[distance](@number)` for a shared value, ``[`midpoint`](@ref)`` for a public name and `[key](@cite)` for a citation. A citation prints the authors and the year. Place it inside its sentence rather than at the very start, as in `In [key](@cite), the equation was derived, see p. 12, Eq. (3)`, or introduce it with "see". Name the first derivation before the book whose form you use. Supply the references as for the rest of the book.

Add `models` to `PAGES`. Give [docs/src/models.md](test/Demo/docs/src/models.md) a title and an opening paragraph, then put `[transport](@model)` in its own paragraph for the first entry. Repeat with the other keys. In a separate book include `#model("transport")` once per key in the chapter on models. Each entry supplies its own section heading. Follow it with the derivation. An automatic book takes the entries from the page.

Put `[models](@models)` on the first page and `#models()` in the book wherever a short list helps the reader choose. Both give the linked name, equation and first sentence of `suits` in file order.

To check the list against the library, add [docs/models.jl](test/Demo/docs/models.jl). It runs from the library root with the library project active. Print one name per line, for example with `foreach(println, wave_names())` after importing the library. The build checks coverage in both directions.

The published `docs/build/models.json` keeps the order, names, keys, symbols and coverage. It gives each fact as plain text, with the authors and the year of a cited work. Its `equation` object has `latex`, `unicode` and `mathml` strings. The addresses `web` and `pdf` lead to the section and its physical page in the manual.

## Unicode mathematics and Julia help

The [converter](math.jl) lists the supported symbols and functions at the top. Use braced fractions and square roots, ordinary arithmetic, Greek letters, comparisons, limits, derivatives, integrals and sums. Use one letter or digit or a braced expression for each script. Numeric scripts become Unicode digits. Other scripts use an underscore or caret with grouping as in `lim_(k → 0)`. Fractions read `ω/k` or `√(g tanh(kd)/k)`. A sum in a numerator and a product in a denominator keep their parentheses, as in `(a+b)/(c d)`.

The converter also supports accents, differentials, real parts, script energy, real numbers, absolute values, norms and angle brackets. The bar in `ū` denotes a mean. The overline denotes complex conjugation and appears as `u*`, with a trailing star. Use `aligned` for several lines sharing a number or `bmatrix`, `pmatrix` or `matrix` for a rectangular array such as `[a b; c d]`. Give each environment a whole display. Unknown commands stop the build. The converter does not validate the mathematics.

For formulas in function help, use `@doc raw"""…"""`. Include `../docs/help.jl` at the end of the module, import the Markdown standard library and start that file with the usual author comment followed by `# Unicode help for Julia` on its own line. The second line opts in to replacing that file on build. Keep it with the library so Julia help can show the same Unicode text and equation numbers offline. This option covers functions owned by the module. Ordinary Julia docstrings work directly without this step.

## On the website

The website takes released editions from `docs/build`. It serves the latest pages under `/docs/LIBRARY/` and a version under `/docs/LIBRARY/vMAJOR.MINOR/`. A version follows corrections until the next minor version. For use elsewhere, adapt the addresses in `build.jl`, `render.jl` and `page.html`, the site scripts and the title and credit pages in the Typst templates.

The files `reader.js`, `theme.js` and `emblem.svg` are copies of `scripts/docs.js`, `public/theme.js` and `public/favicon.svg` of the website. Copy them again when they change there. The build draws `icon.png`, the picture for the home screen of a telephone, from the emblem. The pages name their sharing card `card.jpg`, which the website draws. The words of the search stand in `search.js` and are read when a search begins, also from a folder without a server.

The [MIT licence](LICENSE) covers the code and documentation. The [Libertinus licence](fonts/OFL.txt) covers the local fonts. The text fonts are those of the website, which takes them from its own folder and stores them once. The mathematics font is cut from Libertinus Math to the signs that the converter accepts, which makes it five times lighter. After a sign is added to the converter, look for it in the list and cut the font again with FontTools. A second cut of 7 KB holds the single signs of ordinary text, such as 10⁻⁶ and ⩽, so that a page without a formula never fetches the mathematics font.

```sh
python3 -m fontTools.subset LibertinusMath-Regular.otf --flavor=woff2 \
  --output-file=fonts/libertinus-math.woff2 \
  --layout-features=ssty,rtlm,kern,ccmp,mark,mkmk \
  --unicodes=U+0020-007E,U+00A0-00FF,U+0131,U+0237,U+0302-030C,U+0391-03F6,\
U+2009-2016,U+2020-2026,U+2032-2037,U+203E,U+2061-2064,U+2070-209C,U+2102,\
U+210B-2112,U+2115,U+2118-211D,U+2124,U+2128,U+212C-2131,U+2190-2199,U+21A6,\
U+21D0-21D4,U+2200-22FF,U+2308-230B,U+239B-23B9,U+23DC-23E1,U+27E8-27EB,\
U+27F5-27FA,U+2A00-2A02,U+2A0C,U+2A7D,U+2A7E,U+2AAF,U+2AB0,U+1D434-1D467,\
U+1D49C-1D4CF,U+1D504-1D537,U+1D538-1D56B,U+1D6A4-1D71B
python3 -m fontTools.subset LibertinusMath-Regular.otf --flavor=woff2 \
  --output-file=fonts/libertinus-signs.woff2 \
  --drop-tables+=MATH \
  --unicodes=U+2016,U+2070,U+2071,U+2074-208E,U+2090-209C,U+2102,U+210B,\
U+2113,U+2115,U+211D,U+2124,U+21D2,U+2208,U+2209,U+2213,U+2218,U+221A,U+221D,\
U+221E,U+222B,U+223C,U+2248,U+2260,U+2261,U+22C6,\
U+27E8,U+27E9,U+2A7D,U+2A7E,U+2C7C
```
