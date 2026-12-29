# Dr. Denys Dutykh (WaterWaveLab, https://waterwavelab.org)
using Test

# Work on a clean copy even if somebody has just run make docs in Demo.
demo = joinpath(mktempdir(), "Demo")
cp(joinpath(@__DIR__, "Demo"), demo)
cd(demo) do
    isdir("docs/build") && rm("docs/build"; recursive=true)
    append!(empty!(ARGS), ["docs", "index", "models"])
    include("../build.jl")
end

@testset "Formulae for a plain text reader" begin
    for (src, expected) in [
        raw"\alpha\beta\gamma\delta\epsilon\zeta\eta\theta\iota\kappa\lambda\mu" => "αβγδεζηθικλμ",
        raw"\nu\xi\pi\rho\sigma\tau\phi\varphi\chi\psi\omega\Delta\Gamma\Omega\Phi\Psi" => "νξπρστϕφχψωΔΓΩΦΨ",
        raw"\partial\nabla\infty\to\times\cdot\pm\approx\leqslant\geqslant\neq" => "∂∇∞→×·±≈⩽⩾≠",
        raw"\sum\int\ldots\cdots\equiv\propto\ll\gg\in" => "∑∫…⋯≡∝≪≫∈",
        raw"\lim_{k \to 0}\frac{\omega}{k}" => "lim_(k → 0)ω/k",
        raw"\frac{a+b}{c d}" => "(a+b)/(c d)",
        raw"\frac{1}{2}x^2" => "(1/2)x²",
        raw"\frac{\mathrm{d}q}{\mathrm{d}t}=\frac{a}{dk}" => "dq/dt=a/(dk)",
        raw"\sqrt{\frac{g\tanh(kd)}{k}}" => "√(g tanh(kd)/k)",
        raw"a<(\sqrt{6}-1)d" => "a<(√6−1)d",
        raw"\sqrt{2}x+\sqrt{y}^2+\sqrt{12}" => "√(2)x+√(y)²+√12",
        raw"\left[\langle u,v\rangle\right]\quad\lVert u\rVert\,\lvert x\rvert" => "[⟨u,v⟩]  ‖u‖ |x|",
        raw"\hat{u}\bar{u}\tilde{n}\dot{x}\overline{a+b}" => "ûūñẋ(a+b)*",
        raw"\mathcal{H}\in\mathbb{R},\mathrm{Re}(u)\,\mathrm{d}x" => "ℋ∈ℝ,Re(u) dx",
        raw"x_{10}^{23}+a_j^{n-1}" => "x₁₀²³+a_j^(n−1)",
        raw"5\times10^{-48}+u_{-1}" => "5×10⁻⁴⁸+u₋₁",
        raw"u_{xxt}+u_{xx}v+u_{jk}" => "u_xxt+u_(xx)v+u_(jk)",
        raw"|\partial_x|^{1/2}\psi+\partial_t q_x" => "|∂ₓ|^(1/2)ψ+∂ₜ q_x",
        raw"\begin{aligned}a&=b\\c&=d\end{aligned}" => "a =b\nc =d",
        raw"\begin{aligned}a&=b\\[6pt]c&=d\\\end{aligned}" => "a =b\nc =d",
        raw"\begin{aligned}a&=b\\ &\quad+c\end{aligned}" => "a =b\n    +c",
        raw"c/\frac{a}{b}" => "c/(a/b)",
        raw"b'_j=u''-v'''+u_1^{\star}" => "b′_j=u″−v‴+u₁^⋆"
    ]
        @test unicode(src)==expected
    end
    for f in split("lim sin cos tan sinh cosh tanh log ln exp min max")
        @test unicode("\\$f(x)")=="$f(x)"
    end
    for env in ("matrix","bmatrix","pmatrix")
        @test unicode("\\begin{$env}a&b\\\\c&d\\end{$env}")=="[a b; c d]"
    end
    @test_throws raw"Unsupported math '\unknown' in \unknown{x}" unicode(raw"\unknown{x}")
    @test_throws "unequal row lengths" unicode(raw"\begin{matrix}a&b\\c\end{matrix}")
    @test_throws "expected braces" unicode(raw"\frac{1}x")
end

@testset "Opening sentences skip abbreviations" begin
    @test sentence("Apply the scheme of Blanes and Moan (2002), Table 2, pp. 316 and 318. Next.") ==
        "Apply the scheme of Blanes and Moan (2002), Table 2, pp. 316 and 318."
    @test sentence("Advance using the modes of Deeb et al. (2026). All modes share one solve.") ==
        "Advance using the modes of Deeb et al. (2026)."
    @test sentence("See Sec. 4, Fig. 2, Vol. 3, No. 1 and Eqs. (5)–(6). Done.") ==
        "See Sec. 4, Fig. 2, Vol. 3, No. 1 and Eqs. (5)–(6)."
    @test sentence("Is the answer No? Next question.") == "Is the answer No?"
    @test sentence("No. Next question.") == "No."
    @test sentence("Read Doe et al. Then apply the rule.") == "Read Doe et al."
end

@testset "Shared precision" begin
    @test fmt(9999.125,3)=="9999.125"
    @test fmt(9999.96,1)=="10,000.0"
    @test fmt(10000,1)=="10,000.0"
    @test fmt(-1234567.125,2)=="−1,234,567.12"
    @test fmt("1.03e-12",0)=="1.03 × 10⁻¹²"
    @test fmt("1.03E-12",0)=="1.03 × 10⁻¹²"
    @test fmt("1e+03",0)=="10³"
    @test fmt("0.00021",0)=="2.1 × 10⁻⁴"
    @test fmt("-0.000210",0)=="−2.10 × 10⁻⁴"
    @test fmt("-1.03e-12",0)=="−1.03 × 10⁻¹²"
    @test fmt("0.0012",0)=="0.0012"
    @test fmt("0.0000",0)=="0.0000"
    @test fmt("K-2 and -2",0)=="K-2 and −2"
    @test fmt("1.00",0)=="1.00"
end

@testset "Words for the search" begin
    @test plain("The slope gives `√(1 + |∇η|²)`, or `a || b`.")=="The slope gives √(1 + |∇η|²), or a || b."
    @test plain("Before.\n\n|Wave|Error|\n|---|---|\n|`soliton`|1.5|\n|rogue|small|\n\nAfter `|ψ|²`.")=="Before. Wave Error soliton rogue small After |ψ|²."
    @test plain("## Names\n\n|Name|Description|\n|---|---|\n|[`f`](#f)|Return `x`.|\n\nTwo names.")=="Names Two names."
    @test plain("## Methods\n\n|Solver|Notes|\n|---|---|\n|[`RK4`](#rk4)|Fourth order.|\n\nEnd.")=="Methods Solver Notes RK4 Fourth order. End."
end

@testset "Calls in the list of names" begin
    text_of(s)=[convert(M.Node,D.Markdown.parse(s))]
    @test signatures(text_of("    wave(a;\n         b = 1)\n    wave(c)\n\nReturn a wave.\n"))=="wave(a; b = 1)\nwave(c)"
    @test signatures(text_of("Return a wave.\n\n    wave(c)\n"))==""
    @test calls["midpoint"]=="midpoint(a, b)"
end

@testset "Lines of the drawings by night" begin
    style=read(joinpath(@__DIR__,"../book.css"),String)
    @testset "$colour" for colour in ["#1c1c1c","#17365d","#8e2a3f","#007f86","#b66a19","#6e4b9e","#9c86c8","#5c6670","#c7cdd4"]
        @test occursin("[stroke=\"$colour\"]{stroke:",style)
    end
end

@testset "All programs in one session" begin
    folder=mktempdir()
    program(name,lines)=(f=joinpath(folder,name*".jl"); write(f,lines); f)
    cd(demo) do
        one=program("one","double(x) = 2x\nprintln(double(2))\n")
        two=program("two","for i in 1:2\n    last_one = i\nend\nprintln(double(4))\nprintln(\"end\")\n")
        @test session([one,two])==["4","8\nend"]
        clash=program("clash","double = 3\nprintln(double)\n")
        @test session([clash])==["3"]
        @test_throws ["clash.jl stops","constant","Use a name that no other program"] session([one,two,clash])
        @test_throws ["two.jl stops","double"] session([two,one])
        @test reading_order()==[joinpath("docs/examples","half.jl")]
    end
end

@testset "A program in parts" begin
    folder=mktempdir()
    file=joinpath(folder,"walk.jl")
    write(file,"# $credit\nx = 1\nprintln(x)\n##\nx += 1\nprintln(x)\nprintln(\"end\")\n")
    cd(demo) do
        @test answers(file,mktempdir())==["walk-1"=>("x = 1\nprintln(x)","1"),"walk-2"=>("x += 1\nprintln(x)\nprintln(\"end\")","2\nend")]
        write(file,"# $credit\nprintln(1)\n##\n2\n")
        @test_throws "each part of walk.jl" answers(file,mktempdir())
        write(file,"# $credit\nprintln(\"a\\f\\nb\")\n##\nprintln(2)\n")
        @test_throws "Expected 2 answers" answers(file,mktempdir())
    end
end

include("doi.jl")
include("models.jl")

@testset "Options of a command and boxes of tables" begin
    long="<code>julia --project=comparisons -e 'using Pkg; Pkg.instantiate()'</code>"
    @test occursin("<span class=\"s\">--project=comparisons</span>",lines(long))
    @test replace(lines(long),r"</?span[^>]*>"=>"")==long
    @test lines("<code>a - b</code>")=="<code class=\"s\">a - b</code>"
    html=text(joinpath(site,"index.html"))
    @test 0<count("<table>",html)==count("<div class=\"table\"><table>",html)
end

@testset "Pages of another library" begin
    function written(url,mode)
        link=M.Node(M.Link(url,""))
        push!(link.children,M.Node(M.Text("there")))
        md(link,"index",mode)
    end
    other="https://waterwavelab.org/docs/Other/"
    @test written(other*"page.html#part",:md)=="[there]($(other)page.md#part)"
    @test written(other*"page.html",:md)=="[there]($(other)page.md)"
    @test written(other*"page.html#part",:html)=="[there]($(other)page.html#part)"
    for url in (other*"manual.pdf",other,"https://example.org/docs/Other/page.html")
        @test written(url,:md)=="[there]($url)"
    end
end

@testset "An unlicensed preview is restricted to development versions" begin
    private = Dict("waterwavelab"=>Dict("private"=>true),"version"=>"0.1.0-DEV")
    @test private_preview(private)
    @test !private_preview(Dict("version"=>"0.1.0-DEV"))
    private["version"] = "0.1.0"
    @test_throws ErrorException private_preview(private)
    s = citation(:md,true)
    @test occursin("No public licence",s)
    @test !occursin("free software",s)
end

@testset "How to cite" begin
    known=project["authors"]
    try
        project["authors"]=["Dr. Denys Dutykh <author@example.org>","Ann Other"]
        s=citation(:md)
        @test occursin("Dr. Denys Dutykh and Ann Other, Demo.jl, version 0.1.0, WaterWaveLab, $(first(build_date,4)).",s)
        @test occursin("\n\nDemo is free software under the MIT licence. If it",s)
        @test occursin("author       = {Denys Dutykh and Ann Other},",s)
        @test !occursin("@example",s)
    finally
        project["authors"]=known
    end
    for file in ("index.md","index.html")
        @test occursin("url          = {https://waterwavelab.org/docs/Demo/v0.1/}",text(joinpath(site,file)))
    end
    @test occursin("Sections: Measure from either end; Public names; Cite the library.",text(joinpath(site,"llms.txt")))
end

function corrupt(file, before, after, diagnostic)
    original=text(file)
    @test occursin(before,original)
    try
        write(file,replace(original,before=>after))
        @test_throws diagnostic check()
    finally
        write(file,original)
    end
end

@testset "Demo" begin
    @test isempty(strip(md(M.Node(M.HTMLBlock(stamp)), "index", :md)))
    @test_throws "unsupported Markdown element" md(M.Node(M.HTMLBlock("<div>raw</div>")), "index", :md)
    cd(site) do
        @test startswith(text("manual.pdf"),"%PDF-")
        @test isfile("icon.png")
        @test occursin("Theorem 1.1 of the manual, p. 4",text("index.md"))
        @test occursin("Figure 1 of the manual, p. 1",text("index.md"))
        @test occursin("Midpoint in metres = 5.0",text("index.md"))
        # The answer of a help example stands in a block of its own.
        @test occursin("```julia\nusing Demo\nmidpoint(2, 8)\n```\n\n```text\n5.0\n```",text("index.md"))
        @test !occursin("# output",text("index.md")) && !occursin("# output",text("index.html"))
        @test occursin("15,000.0",text("index.html"))
        @test occursin("2.1 × 10⁻⁴",text("index.md"))
        @test occursin("2.1\u00a0×\u00a010⁻⁴",text("index.html"))
        @test_throws "Unknown manual label missing" manual_link("missing")
        corrupt("index.html","manual.pdf#page=4","manual.pdf#page=9","Broken fragment")
        corrupt("models.json","transport","movewave","model list has changed")
        corrupt("index.md","interval.svg","lost.svg","Broken or unsafe link")
        corrupt("index.md","3.00 metres","3.01 metres","Shared content changed")
        corrupt("index.html","15,000.0","15,000.1","Shared content changed")
        corrupt("index.html","<a href=\"interval.svg\"","<a href =\"javascript:alert(1)\"","Broken or unsafe link")
        corrupt("index.html","</svg>","<set attributeName=\"href\" to=\"javascript:alert(1)\"/></svg>","Content policy violation")
        check()
    end
end

# Each failed build gets a new process and reads the altered page from disk.
@testset "Source diagnostics" begin
    cmd=`$(Base.julia_cmd()) --startup-file=no --project=$tool $tool/build.jl docs index models`
    for (file,old,new,msg) in [
        ("src/index.md",raw"\leqslant",raw"\unknown",raw"Unsupported math '\unknown'"),
        ("src/index.md","[equal]","[missing]","Unknown manual label missing"),
        ("src/index.md","[equal]","the [equal]","Write [equal](@manual) without an article"),
        ("../src/Demo.jl","julia> using Demo\n\n","","`midpoint` not defined"),
        ("src/models.md","[transport](@model)","","Put [transport](@model) exactly once"),
        ("models.json","``f``",raw"``\\frac{f}{2}``","with a slash"),
        ("manual/manual.typ","#model(\"transport\")","","Include model transport exactly once")]
        path=joinpath(root,file)
        original=text(path)
        write(path,replace(original,old=>new))
        log=IOBuffer()
        proc=run(pipeline(ignorestatus(Cmd(cmd;dir=demo)),stdout=devnull,stderr=log))
        write(path,original)
        @test !success(proc)
        @test occursin(msg,String(take!(log)))
    end
end

@testset "Author regressions" begin
    # Automatic manual with dollar sign in code, ### subsection, inline code/math headings, wide table, and SVG alt.
    auto = joinpath(mktempdir(), "Auto")
    mkpath(joinpath(auto, "src")); mkpath(joinpath(auto, "docs", "src"))
    write(joinpath(auto, "Project.toml"), "name = \"Auto\"\nuuid = \"22222222-3333-4444-5555-666666666666\"\nauthors = [\"Dr. Denys Dutykh\"]\nversion = \"0.1.0\"\n")
    write(joinpath(auto, "LICENSE"), "MIT License\n")
    write(joinpath(auto, "src", "Auto.jl"), "# $credit\n\"\"\"\n    Auto\n\nTiny automatic manual test.\n\n```jldoctest\njulia> using Auto; g(1)\n1\n```\n\"\"\"\nmodule Auto\nexport g\n\"\"\"\n    g(x)\n\nReturn `x`.\n\n```jldoctest\njulia> using Auto; g(2)\n2\n```\n\"\"\"\ng(x) = x\nend\n")
    write(joinpath(auto, "docs", "src", "line.svg"), "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 80 20\"><line x1=\"0\" y1=\"10\" x2=\"80\" y2=\"10\" stroke=\"#17365d\"/></svg>\n")
    write(joinpath(auto, "docs", "src", "index.md"), """
    <!-- $credit -->
    # Speed ``c``

    Verify automatic books with shell variables, subsections and inline headings.

    ```text
    export TOOL="\$PWD"
    ```

    ## Using `g` for ``a \\leqslant b``

    ### Subheading

    For ``a \\leqslant b`` and ``\\langle u, v \\rangle`` and ``\\lvert x \\rvert`` see below.

    ![A level surface.](line.svg)

    | MethodNameLong | Order | FixedCost | AdaptiveCost | Description |
    | --- | --- | --- | --- | --- |
    | `GeneralizedLawson(LawsonDP54(), 2)` | 5(4) | 6 | 6 | Polynomial extrapolation |

    ## Public names

    ```@docs
    Auto.Auto
    g
    ```
    """)
    cmd = `$(Base.julia_cmd()) --startup-file=no -O0 --project=$tool $tool/build.jl docs index`
    run(Cmd(cmd; dir=auto))
    md_out = text(joinpath(auto, "docs", "build", "index.md"))
    html_out = text(joinpath(auto, "docs", "build", "index.html"))
    typ_out = text(joinpath(auto, "docs", "build", "manual.typ"))
    @test occursin("Auto 0.1.0 · Built", md_out)
    @test occursin("<title>Speed c · Auto</title>", html_out)
    @test occursin("Using g for a ⩽ b", html_out)
    @test occursin("aria-label=\"A level surface.\"", html_out)
    @test occursin("a lt.eq.slant b", typ_out) && occursin("abs(x)", typ_out) && occursin("columns: 5,", typ_out)
    # Build the local editions without making any licence or hosted-page claim.
    localbook = joinpath(mktempdir(), "Preview")
    cp(joinpath(@__DIR__, "Demo"), localbook)
    rm(joinpath(localbook, "CITATION.cff"))
    rm(joinpath(localbook, "LICENSE"))
    open(joinpath(localbook,"Project.toml"),"a") do io
        println(io,"\n[waterwavelab]\nprivate = true")
    end
    folder=mkpath(joinpath(localbook,"docs","data"))
    write(joinpath(folder,"wave.csv"),"# $credit\ntime,height\n1,2\n")
    write(joinpath(folder,"unused.csv"),"# $credit\ntime,height\n2,3\n")
    open(joinpath(localbook,"docs","src","index.md"),"a") do io
        println(io,"\nSee the [measurements](@data:wave).")
    end
    run(Cmd(`$cmd models`; dir=localbook))
    output=joinpath(localbook,"docs","build")
    html=text(joinpath(output,"index.html"))
    @test occursin("No public licence",html) && occursin("0.1.0-DEV",html)
    @test !occursin("github.com/WaterWaveLab/Demo",html)
    @test !occursin("https://waterwavelab.org/docs/Demo/",text(joinpath(output,"llms.txt")))
    @test isfile(joinpath(output,"manual-source","manual","manual.typ"))
    @test occursin("href=\"data/wave.csv\"",html)
    @test occursin("[measurements](data/wave.csv)",text(joinpath(output,"index.md")))
    @test readdir(joinpath(output,"data")) == ["wave.csv"]
    @test text(joinpath(output,"manual-source","data","wave.csv")) == text(joinpath(folder,"wave.csv"))
    # Authored manual without CITATION.cff, with formatted @drawing caption and Re/pi/cg/c_g_0 notation.
    book = joinpath(mktempdir(), "Book")
    cp(joinpath(@__DIR__, "Demo"), book)
    rm(joinpath(book, "CITATION.cff"))
    projectfile=joinpath(book,"Project.toml")
    write(projectfile,replace(text(projectfile),"-DEV"=>""))
    write(joinpath(book, "docs", "notation.json"), "{\"waves\":[[\"Re\",\"Reynolds number\",\"1\"],[\"pi\",\"Parameter\",\"1\"],[\"cg\",\"Group speed\",\"m/s\"],[\"c_g_0\",\"Base speed\",\"m/s\"]]}\n")
    manual_file = joinpath(book, "docs", "manual", "manual.typ")
    write(manual_file, replace(text(manual_file), "#reference()" => "#notation()\n#reference()",
          "manual.with(" => "manual.with(verso:[First example.], "))
    write(joinpath(book, "docs", "src", "index.md"), replace(text(joinpath(book, "docs", "src", "index.md")),
        "[The gauge lies halfway between two marks.](@drawing:interval)" => "[The gauge at `x = 5`.](@drawing:interval)\n\n[waves](@notation)"))
    run(Cmd(`$cmd models`; dir=book))
    @test occursin("The gauge at <code>x = 5</code>.", text(joinpath(book, "docs", "build", "index.html"))) ||
          occursin("The gauge at <code class=\"s\">x = 5</code>.", text(joinpath(book, "docs", "build", "index.html")))
    @test isfile(joinpath(book, "docs", "build", "manual.pdf"))
    source = joinpath(book, "docs", "build", "manual-source")
    @test isfile(joinpath(source, "shared.json"))
    @test success(Cmd(`typst compile --jobs 1 --root . manual/manual.typ check.pdf`; dir=source))
    setup=text(joinpath(book,"docs","build","llms.txt"))
    @test occursin("index.md",setup) && !occursin("Pkg.add",setup)
    # A name keeps its letters and one letter its slope: capitals of Greek stand upright as in the formulas.
    @test occursin("eval(s, mode:\"math\")", text(joinpath(tool, "manual.typ"))) && occursin("math.italic(s)", text(joinpath(tool, "manual.typ")))
    @test occursin("width:1px;height:1px;overflow:hidden", text(joinpath(tool, "book.css")))
    @test occursin("prefers-color-scheme:dark", text(joinpath(tool, "book.css")))
    @test occursin("ϕ: 'φ'", text(joinpath(tool, "reader.js")))
    # Multi-underscore example names (such as tut_stochastic_precision-1) must not fail CommonMark emphasis parsing.
    multi = joinpath(mktempdir(), "Multi")
    cp(joinpath(@__DIR__, "Demo"), multi)
    write(joinpath(multi, "docs", "examples", "tut_a_b.jl"), "# $credit\nprintln(\"ok-1\")\n##\nprintln(\"ok-2\")\n")
    open(joinpath(multi, "docs", "src", "index.md"), "a") do io
        println(io, "\n[tut_a_b-1](@example)\n\n[second](@example:tut_a_b-2)\n")
    end
    write(joinpath(multi, "docs", "manual", "manual.typ"),
          replace(text(joinpath(multi, "docs", "manual", "manual.typ")),
                  "#example(\"half\")" => "#example(\"half\")\n#example(\"tut_a_b-1\")\n#example(\"tut_a_b-2\")"))
    run(Cmd(`$cmd models`; dir=multi))
    @test occursin("ok-1", text(joinpath(multi, "docs", "build", "index.md")))
    @test occursin("ok-2", text(joinpath(multi, "docs", "build", "index.md")))
    # Docstring citations with readable REPL labels (@cite:key) and visible Bibliography sidebar link on earlier pages.
    cbook = joinpath(mktempdir(), "Cited")
    cp(joinpath(@__DIR__, "Demo"), cbook)
    cp(joinpath(@__DIR__, "refs.bib"), joinpath(cbook, "docs", "refs.bib"); force=true)
    write(joinpath(cbook, "src", "Demo.jl"),
          replace(text(joinpath(cbook, "src", "Demo.jl")),
                  "Return the point halfway between `a` and `b`." =>
                  "Return the point halfway between `a` and `b`, see [Dahlquist and Björck (2008)](@cite:Dahlquist2008)."))
    run(Cmd(`$cmd models`; dir=cbook))
    chtml = text(joinpath(cbook, "docs", "build", "index.html"))
    cmd_out = text(joinpath(cbook, "docs", "build", "index.md"))
    mhtml = text(joinpath(cbook, "docs", "build", "models.html"))
    @test occursin("href=\"models.html#cite-Dahlquist2008\">Dahlquist and Björck (2008)</a>", chtml)
    @test occursin("[Dahlquist and Björck (2008)](models.md#cite-Dahlquist2008)", cmd_out)
    @test occursin("<a href=\"models.html#bibliography\">Bibliography</a>", chtml)
    @test occursin("id=\"cite-Dahlquist2008\"", mhtml)
    # Synchronized @animation insert: GIF on web, static SVG montage in Typst PDF, toggle metadata and checks.
    abook = joinpath(mktempdir(), "Anim")
    cp(joinpath(@__DIR__, "Demo"), abook)
    gif_bytes = UInt8[0x47,0x49,0x46,0x38,0x39,0x61,0x01,0x00,0x01,0x00,0x80,0x00,0x00,0xfb,0xf9,0xf4,0x17,0x36,0x5d,0x21,0xf9,0x04,0x01,0x00,0x00,0x00,0x00,0x2c,0x00,0x00,0x00,0x00,0x01,0x00,0x01,0x00,0x00,0x02,0x02,0x44,0x01,0x00,0x3b]
    write(joinpath(abook, "docs", "figures", "wave_anim.gif"), gif_bytes)
    cp(joinpath(abook, "docs", "figures", "interval.svg"), joinpath(abook, "docs", "figures", "wave_anim.svg"); force=true)
    open(joinpath(abook, "docs", "src", "index.md"), "a") do io
        println(io, "\n[Wave crest moving right.](@animation:wave_anim)\n")
    end
    write(joinpath(abook, "docs", "manual", "manual.typ"),
          replace(text(joinpath(abook, "docs", "manual", "manual.typ")),
                  "#reference()" => "#animation(\"wave_anim\", placement:none, caption:[Wave crest moving right (animated online).]) <fig-wave_anim>\n#reference()"))
    run(Cmd(`$cmd models`; dir=abook))
    ahtml = text(joinpath(abook, "docs", "build", "index.html"))
    amd = text(joinpath(abook, "docs", "build", "index.md"))
    @test isfile(joinpath(abook, "docs", "build", "wave_anim.gif"))
    @test isfile(joinpath(abook, "docs", "build", "wave_anim.svg"))
    @test occursin("href=\"wave_anim.gif\" class=\"animation\" data-still=\"wave_anim.svg\"", ahtml)
    @test occursin("<img src=\"wave_anim.gif\"", ahtml)
    @test occursin("loading=\"lazy\" decoding=\"async\"", ahtml)
    @test occursin("![Wave crest moving right.](wave_anim.gif)", amd)
    @test occursin("[Static key-frames SVG](wave_anim.svg)", amd)
    @test occursin("Figure 2 of the manual", amd)
    # Missing synchronized SVG or GIF fails cleanly.
    rm(joinpath(abook, "docs", "figures", "wave_anim.gif"))
    alog = IOBuffer()
    aproc = run(pipeline(ignorestatus(Cmd(`$cmd models`; dir=abook)), stdout=devnull, stderr=alog))
    @test !success(aproc) && occursin("Supply the animation in docs/figures/wave_anim.gif", String(take!(alog)))
end
