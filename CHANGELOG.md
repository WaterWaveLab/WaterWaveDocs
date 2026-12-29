<!-- Dr. Denys Dutykh (WaterWaveLab, https://waterwavelab.org) -->
# Changelog

## 0.2.1

Moved the `.animation-toggle` control button cleanly outside the framed animation box (right-aligned directly beneath the figure in `book.css`) so the toggle never overlaps animation timestamps or static key-frame panels at desktop or mobile viewport widths.

## 0.2.0

Added first-class support for synchronized wave animations across the web pages, Markdown twins, and Typst manuals via `[caption](@animation:key)` and `#animation("key", caption:[...]) <fig-key>`. Each animation pairs a compact looping GIF (`docs/figures/<key>.gif`) with a synchronized static multi-panel vector key-frame figure (`docs/figures/<key>.svg`) that shares the exact figure number and manual page link, renders natively inside the PDF manual, and provides a zero-dependency Static frames / Play animation toggle in `reader.js` that respects `prefers-reduced-motion`.

## 0.1.1

Docstring citations written as `[Author (Year)](@cite:Key)` now render cleanly as plain text in the Julia REPL and resolve as clickable links to the bibliography in HTML and Markdown pages, and every generated web page now displays a permanent Bibliography link in its left navigation sidebar.

## 0.1.0

Every authored manual now includes the Typst sources used to build it, with the shared examples and figures, sets the official library name (`<Name>.jl`) as its cover title with the descriptive title as its italic subtitle, allows tall example blocks to break cleanly across pages without margin overflow, and handles multi-underscore example keys in both implicit and explicit links. The web and plain text bibliographies give journal volumes, issues and page ranges or article numbers when supplied.

Describe each model once in `docs/models.json` for the book, web pages and plain text. Check the list against the library and publish the equations, facts and links in `models.json`. A fraction inside a line must be written with a slash, since the book would print it without its bar. An old work without a DOI can give the address of a public scan. A citation on a web page and in `models.json` now gives the authors and the year instead of a number. Dots and hats stand above their letters in every browser. The reading list of an authored manual now points to the installation instructions on the first page for every version. The plain text of a page writes negative powers, square roots and derivatives as a hand would, and an article before a reference to the manual stops the build.

WaterWaveDocs builds a printable manual, searchable HTML pages and matching Markdown from a Julia library. A separate Typst book can share runnable examples, figures, numbers, notation and references with the pages. The checks cover docstrings, links, labels and shared values. The small library in [Demo](test/Demo) shows the complete layout.
