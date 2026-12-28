<!-- Dr. Denys Dutykh (WaterWaveLab, https://waterwavelab.org) -->
# WaterWaveDocs

Give a Julia library a book to print, pages to search and plain text to read offline. Start with one Markdown page and the help already in the library. When a proof or a long example deserves more room, write a separate book in Typst. Both editions can run the same examples and use the same numbers, drawings and references.

![A sketch of the Demo book, its searchable page and the corresponding Markdown.](overview.svg)

The tool builds files locally. The templates carry WaterWaveLab branding and addresses. In the Demo book and pages, the web addresses for Demo and its source repository are placeholders. Use a trusted checkout because the build runs Julia code.

## The first book

Allow five minutes with the tools installed. Use Julia 1.10 or later, GNU Make, Pandoc 3.7.0.2 and Typst 0.15.1 on the path. The [tool project](Project.toml) pins Documenter 1.20.0 and records the two external versions checked at build time. Julia does not install those two programs. Initial downloads and Julia compilation take extra time.

Start a shell in WaterWaveDocs. The following commands prepare the tool and copy the project, licence and source of [Demo](test/Demo) into a fresh directory. Keep the same shell for the whole example.

```sh
export TOOL="$PWD"
julia --startup-file=no --project="$TOOL" -e 'using Pkg; Pkg.instantiate()'
work=$(mktemp -d)
cp -R test/Demo/src test/Demo/Project.toml test/Demo/LICENSE "$work/"
cd "$work"
```

Create the first page. It describes a gauge halfway between two marks and includes the help for the module and its one public function. Each entry needs an example with expected output in a `jldoctest` fence. See the [two short docstrings](test/Demo/src/Demo.jl).

````sh
mkdir -p docs/src
cat >docs/src/index.md <<'PAGE'
<!-- Dr. Denys Dutykh (WaterWaveLab, https://waterwavelab.org) -->
# Place a gauge

Find the position halfway between two marks on a straight line.

## Public names

```@docs
Demo.Demo
midpoint
```
PAGE
julia --startup-file=no -O0 --project="$TOOL" "$TOOL/build.jl" docs index
````

Open `docs/build/manual.pdf` and `docs/build/index.html`. Read `index.md` in that output directory for the same page in Markdown. The short list `llms.txt` links to every chapter and `llms-full.txt` collects the text. The search works when the pages are opened from disk.

## Use your own library

Prepare your library’s Julia project and work in its root. Give `Project.toml` the name, authors and version. The builder reads `LICENSE` for the MIT or GNU Affero licence and adds a citation to the first page. Open each page with a 20 to 300 character sentence describing it. Replace `Demo.Demo` and `midpoint` with your module and its public names. Include the module itself (qualify it as `Name.Name` if needed).

For regular use add these targets to the library Makefile. Keep the tab before the Julia command. The default expects a directory named WaterWaveDocs beside the library. The exported `TOOL` also works with separate checkouts.

```make
TOOL ?= $(abspath ../WaterWaveDocs)
JULIA ?= julia
BUILDER = $(TOOL)/build.jl
PAGES = index
.PHONY: docs check
docs check:
	$(JULIA) --startup-file=no -O0 --project="$(TOOL)" \
	  "$(BUILDER)" $@ $(PAGES)
```

Run `make docs` to build and check. Run `make check` to check the existing files. Local links, labels, shared material, search entries and reading lists are checked. External addresses are checked for form only. Use the build after a source change. Each edition shows the date and the project version without a trailing `-DEV`.

## Try the separate book

Return to the tool directory and build the complete example.

```sh
cd "$TOOL"
make -C test/Demo docs check
```

Open `test/Demo/docs/build/index.html`. The link to Theorem 1.1 goes to page 4 of the book in a viewer that honours PDF page fragments. Change the [Julia program](test/Demo/docs/examples/half.jl) and rebuild to see the answer change in both editions. A folder named `docs/manual` selects this form of the book. Without it the tool typesets the pages themselves and adds an index of public names.

## Test the tool

From the WaterWaveDocs root run `julia --startup-file=no -O0 --project=. test/runtests.jl`. The tests build a fresh copy of Demo, check its book and pages and exercise failures on that copy. They leave your example intact.

## Read on

The [author’s guide](GUIDE.md) explains how to [organise the pages](GUIDE.md#writing-the-pages), [share examples with a separate book](GUIDE.md#writing-a-separate-book) and [write mathematics for Julia help](GUIDE.md#unicode-mathematics-and-julia-help). See [the website notes](GUIDE.md#on-the-website) for addresses, search and fonts.

The [MIT licence](LICENSE) covers the code and documentation. The [Libertinus licence](fonts/OFL.txt) covers the fonts.
