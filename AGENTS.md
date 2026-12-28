<!-- Dr. Denys Dutykh (WaterWaveLab, https://waterwavelab.org) -->
# Working on WaterWaveDocs

This repository builds the documentation of Julia libraries for WaterWaveLab. Start with the [first book](README.md#the-first-book) and the [small library](test/Demo). The root project is an environment. Run `build.jl` from the library whose documentation you want to build. Only use trusted sources. Julia runs the doctests and the shared programs.

## Where a change belongs

The entry point reads the library project and loads Documenter. The writer in `writer.jl` visits its Markdown tree, assigns names and collects the function summaries. The converter in `math.jl` supplies Unicode for the plain text reader. Keep the meaning of fractions and products explicit. Stop at unsupported commands.

Use `shared.jl` for an example, table or measurement that the book and pages share. The authored book uses `manual.typ`. The automatic book uses `book.typ` and `index.typ`. The renderer in `render.jl` writes the pages, reading lists and search data. The checks in `check.jl` read the results on disk. Keep the scripts and fonts local and the pages readable without JavaScript. Preserve the licence in `fonts/OFL.txt`.

## Before sending a change

Run the following commands from the repository root with the tools in [Project.toml](Project.toml) on the path.

```sh
julia --startup-file=no --project=. -e 'using Pkg; Pkg.instantiate()'
julia --startup-file=no -O0 --project=. test/runtests.jl
```

Add a failing example for each repair. For a layout change read the PDF and look at both web themes at wide and narrow widths. Compare the Markdown with the visible page. For a change in Documenter check the nodes consumed by the writer. Keep the version checks and the build instructions together. Do not commit manifests, compiled books or built pages.
