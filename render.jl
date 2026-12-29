# Dr. Denys Dutykh (WaterWaveLab, https://waterwavelab.org)
using Dates
const build_date = string(today())
const summaries = Dict{String,String}()

function pandoc(src,to)
    reader="markdown-auto_identifiers-raw_html-raw_tex-smart"
    to=="html5" && (reader*="-implicit_figures")
    # Let the browser and Typst choose column widths rather than forcing equal percentages.
    cmd=`pandoc --fail-if-warnings --mathml --no-highlight --wrap=none --columns=10000 -f $reader -t $to`
    read(pipeline(cmd,stdin=IOBuffer(src)),String)
end

# Older journal identifiers can include balanced parentheses in the suffix.
valid_doi(doi) = occursin(r"^10\.\d{4,9}/(?:[-._;:/a-zA-Z0-9]|\([-._;:/a-zA-Z0-9]+\))+$",doi)

# The works of docs/refs.bib by their keys, read once.
const works = Dict{String,Any}()
function work(key)
    if isempty(works)
        for x in JSON.parse(read(`pandoc -f biblatex -t csljson $(joinpath(root,"refs.bib")) --fail-if-warnings`,String))
            haskey(works,x["id"]) && error("Supply exactly one entry for $(x["id"]) in docs/refs.bib.")
            works[x["id"]]=x
        end
    end
    x=get(()->error("Supply exactly one entry for $key in docs/refs.bib."),works,key)
    # A book names its publisher where an article names its journal.
    all(k->haskey(x,k),["title","issued","author"]) && any(k->haskey(x,k),["container-title","publisher"]) &&
        any(k->haskey(x,k),["DOI","URL"]) ||
        error("Supply author, year, title, journal or publisher, and DOI for $key in refs.bib. An old work without a DOI takes a url.")
    x
end
year(x) = x["issued"]["date-parts"][1][1]
name_of(a,parts...) = join(filter(!isempty,[strip(get(a,k,"")) for k in parts])," ")
# A work inside a sentence, as the book prints it: Dean and Dalrymple (1991).
function cited(key)
    x=work(key)
    names=[name_of(a,"non-dropping-particle","family","literal") for a in x["author"]]
    (length(names)>2 ? first(names)*" et al." : join(names," and "))*" ($(year(x)))"
end

function bibliography(mode)
    isempty(refs) && return ""
    s=mode==:typst ? "## Bibliography\n\n" : heading("bibliography",mode,"## Bibliography")
    for (i,key) in enumerate(refs)
        x=work(key)
        place=get(()->x["publisher"],x,"container-title")
        author=join([name_of(a,"given","dropping-particle","non-dropping-particle","family","literal","suffix") for a in x["author"]],", "," and ")
        details=""
        if haskey(x,"container-title")
            range_text(field)=replace(string(get(x,field,"")),r"(?<=\d)--?(?=\d)"=>"–")
            volume,issue,pages=range_text.(("volume","issue","page"))
            isempty(volume) || (details*=" $volume")
            isempty(issue) || (details*=isempty(volume) ? " ($issue)" : "($issue)")
            isempty(pages) || (details*=", $pages")
        end
        # Works of the nineteenth century seldom have a DOI. A public scan takes its place.
        doi,url=get(x,"DOI",""),get(x,"URL","")
        isempty(doi) ? startswith(url,"https://") || error("Start the url of $key with https://.") :
            valid_doi(doi) || error("Check the DOI for $key.")
        place_on_web=isempty(doi) ? (occursin("github.com",url) ? "[Repository]($url)" : "[Scan]($url)") : "[doi:$doi](https://doi.org/$doi)"
        title=replace(x["title"],r"(?<=[.!?] )\p{Ll}"=>uppercase)
        s*=anchor("cite-"*key,mode)*"**[$i]** $author ($(year(x))). $title. *$place*$details. $place_on_web\n\n"
    end
    s
end

# The words on the second page of the manual, and the same for a file of references. No word is in
# italics, since the first page of most libraries would fetch the italic letters for this name alone.
function citation(mode, internal=preview)
    if internal
        return heading("cite",mode,"## Internal development")*
            "$lib.jl is a private development version. No public licence has been selected."
    end
    authors=replace.(project["authors"],r" *<.*>$"=>"")
    names=replace.(authors,r"^Dr\.? "=>"")
    year=first(build_date,4)
    licence=occursin("MIT License",terms) ? "MIT licence" : occursin("GNU AFFERO",terms) ? "GNU Affero licence, version 3" :
        error("Give $lib a file LICENSE with the MIT licence or the GNU Affero licence.")
    s="$lib is free software under the $licence. If it serves your research, please cite it as $(join(authors,", "," and ")), $lib.jl, version $version, WaterWaveLab, $year. In BibTeX this reads as follows."
    entry="""
        @misc{$lib,
          author       = {$(join(names," and "))},
          title        = {{$lib.jl}},
          howpublished = {WaterWaveLab},
          note         = {Version $version},
          year         = {$year},
          url          = {$(base)v$(join(split(version,'.')[1:2],'.'))/}
        }"""
    heading("cite",mode,"## Cite the library")*s*"\n\n"*fence("bibtex",entry)
end

# The frame of a page stands in page.html. One pass fills it, so that a brace in the text stays.
function webpage(i,body)
    p=pages[i]
    contents=join("<a href=\"$q.html\""*(q==p ? " aria-current=\"page\"" : "")*">$(esc(titles[q]))</a>"*
        (q==p ? join("<a class=\"section\" href=\"#$id\">$(esc(t))</a>" for (id,t) in sections[q]) : "") for q in pages)*
        (!isempty(refs) && p!=last(pages) ? "<a href=\"$(last(pages)).html#bibliography\">Bibliography</a>" : "")
    step(j,rel,sign)=checkbounds(Bool,pages,j) ? "<a rel=\"$rel\" href=\"$(pages[j]).html\">$(replace(sign,"·"=>esc(titles[pages[j]])))</a>" : ""
    frame=text(joinpath(tool,"page.html"))
    if preview
        # The private checkout has no remote page or sharing card.
        frame=replace(frame,r"""(?s)<link rel="canonical".*?<meta name="twitter:creator"[^>]+>"""=>
                            """<meta name="robots" content="noindex">""")
    end
    replace(frame,"{title}"=>esc(titles[p]),"{description}"=>esc(summaries[p]),"{library}"=>lib,
        "{version}"=>version,"{base}"=>base,"{address}"=>base*(p=="index" ? "" : p*".html"),"{page}"=>p,
        "{source}"=>(preview ? "$p.md" : "https://github.com/WaterWaveLab/$lib.jl"),"{contents}"=>contents,"{body}"=>body,
        "{turn}"=>step(i-1,"prev","← ·")*step(i+1,"next","· →"),
        "{built}"=>build_date,"{day}"=>Dates.format(Date(build_date),"d U Y"))
end

# The words of a section as the search shows them, without fences, links and stars. The table that
# opens a page of names repeats the sections below it and is left out, and so are the cells of a
# table that hold a number alone. Outside a table a bar belongs to a formula or a program and stays.
function plain(s)
    s=replace(s,r"(?m)^\|Name\|Description\|\n\|---\|---\|\n(?:\|\[`.*(?:\n|$))*"=>"",r"!?\[([^\]]*)\]\([^)]*\)"=>s"\1")
    s=replace(s,r"(?m)^\|.*\|\n\|[-|]+\|\n(?:\|.*\|(?:\n|$))*"=>t->replace(replace(t,r"(?<=\|)[ \d.,∞–−-]+(?=\|)"=>""),"|"=>" "))
    s=replace(s,r"(?m)^```.*$|^\|[-|]+\|$|^#+ |^> |<a id=\"[^\"]*\"></a>|\*\*|`"=>"")
    strip(replace(s,r"\s+"=>" "))
end

# The programs take the colours of the printed manual: c for a comment, v for a string, k for a word
# of the language or the prompt, d for a number.
const words="using|import|export|module|function|macro|return|end|do|begin|let|if|else|elseif|for|while|in|isa|where|break|continue|try|catch|finally|struct|mutable|abstract|type|primitive|const|global|local|quote|true|false|nothing"
const signs=Regex(raw"(?<c>(?<!&)#[^\n<]*)|(?<v>&quot;(?:\\.|(?!&quot;)[^\n<])*&quot;)|(?<k>(?:^|(?<=<code>))julia&gt;|(?<![\w.@:!])(?:"*words*raw")(?![\w!]))|(?<d>(?<![\w.&#])(?:0x[\da-fA-F]+|\d[\d_]*(?:\.\d+)?(?:[eE][+-]?\d+)?(?:im\b)?))","m")
function coloured(s)
    m=match(signs,s)
    "<span class=\"$(first(k for k in ("c","v","k","d") if m[k]!==nothing))\">$s</span>"
end
# The lines that install a library do not run with the examples and come as plain text.
colour(html)=replace(replace(html,"<pre class=\"text\"><code>using "=>"<pre class=\"julia\"><code>using "),
    r"(?s)<pre class=\"julia.*?</pre>"=>x->replace(x,signs=>coloured))

function webmath(html)
    # Pandoc flattens the slanted inequalities.
    html=replace(html,"<mo>≤</mo>"=>"<mo>⩽</mo>","<mo>≥</mo>"=>"<mo>⩾</mo>")
    # Its accents are combining signs, which Chromium sets beside the letter. A free-standing sign sits above it.
    html=replace(html,(Regex("<mo accent=\"true\">$sign</mo>")=>"<mo accent=\"true\" stretchy=\"false\">$free</mo>"
        for (sign,free) in ('\u0302'=>'ˆ','\u0303'=>'˜','\u0304'=>'¯','\u0307'=>'˙'))...)
    # A prime is drawn high and small already and stands beside its letter. As a superscript it would be raised twice.
    html=replace(html,r"<msup>(<mi>[^<]+</mi>)<mo>([′″‴])</mo></msup>"=>s"<mrow>\1<mo lspace=\"0\" rspace=\"0\">\2</mo></mrow>")
    # Pandoc uses invisible function application and inline styles on matrix cells.
    thin="""<mspace width="0.167em"></mspace>"""
    html=replace(html,r"(?s)<colgroup>.*?</colgroup>"=>"",r"""(<mtd columnalign="\w+") style="[^"]+"(>)"""=>s"\1\2")
    html=replace(html,raw"""<mrow><mi mathvariant="normal">R</mi><mi mathvariant="normal">e</mi></mrow>"""=>"<mrow><mi>Re</mi><mo>&#8289;</mo></mrow>")
    fn=r"<mrow><mi>[a-zA-Z]+</mi><mo>&#8289;</mo></mrow>"
    html=replace(html,"<munder><mi>lim"=>"$thin<munder><mi>lim")
    html=replace(html,fn=>s->replace(s,"<mrow>"=>"<mrow>$thin"))
    replace(html,r"(<mi>[a-zA-Z]+</mi><mo>&#8289;</mo></mrow>|</munder>)(?!<mo[^>]*>\(|<mrow><mo[^>]*>\()"=>s->s*thin)
end
function summarytable(p)
    rows=["|[`$name`](#$id)|$s|" for (name,q,id,s) in api if q==p]
    isempty(rows) ? "" : "|Name|Description|\n|---|---|\n"*join(rows,"\n")*"\n\n"
end
# A column of numbers and its heading stand to the right. Tables with code or long entries
# stack on narrow screens, where each value keeps the heading of its column.
const quantity=r"^[\d.,×⁰¹²³⁴⁵⁶⁷⁸⁹⁻∞–−%\s]*$"
function column_labels(table)
    names=[m[1] for m in eachmatch(r"(?s)<th>(.*?)</th>",table)]
    cells=[m[1] for m in eachmatch(r"(?s)<td>(.*?)</td>",table)]
    n=length(names)
    n>0 && length(cells)%n==0 || return table
    numeric=[any(!isempty,cells[j:n:end]) && all(c->occursin(quantity,c),cells[j:n:end]) for j in 1:n]
    stacked=(n>2 && occursin("<code>",table)) || (n>=5 && allunique(names) && any(c->length(c)>20,cells))
    j=0
    replace(table,r"<t[hd]>"=>tag->begin
        j=mod1(j+1,n)
        heading=replace(names[j],r"<[^>]*>"=>"","\""=>"&quot;")
        chop(tag)*(numeric[j] ? " class=\"n\"" : "")*(stacked && tag=="<td>" ? " data-column=\"$heading\"" : "")*">"
    end)
end
# A line may break inside the long name of a method in a heading, but not inside a short
# formula, a power of ten or a reference. In a longer command each option stays in one piece.
function lines(html)
    hard="\u00a0"
    prose(s)=replace(s,r" × 10(?=[⁻⁰¹²³⁴⁵⁶⁷⁸⁹])"=>"$(hard)×$(hard)10",r"(?<=\d) %"=>"$hard%",
        r"(?<=Section|Figure|Equation|Table|Theorem|Proposition|Lemma|p\.) (?=\d)"=>hard)
    html=replace(html,r"(?s)<th[ >].*?</th>"=>s->replace(s,r"(?<=[a-z])(?=[A-Z][a-z])"=>"<wbr>"))
    replace(html,r"(?s)<pre.*?</pre>|<svg.*?</svg>|<code>.*?</code>|[^<]+"=>s->
        !startswith(s,"<") ? prose(s) :
        startswith(s,"<code>") && length(s)<=43 ? replace(s,"<code>"=>"<code class=\"s\">") :
        startswith(s,"<code>") ? replace(s,r"(?<= )--?\w[\w=.-]*"=>s"<span class=\"s\">\0</span>") : s)
end

function typeset(s)
    typ=pandoc(s,"typst")
    replace(typ,r"(?s)```.*?```|`[^`\n]+`|\$(?:\\.|[^$])+\$"=>x->startswith(x,"\$") ?
        replace(x,"angle.l"=>"⟨","angle.r"=>"⟩","lt.eq"=>"lt.eq.slant","gt.eq"=>"gt.eq.slant",r"\\\| ([^|]+?) \\\|"=>s"abs(\1)") : x)
end

function render()
    isempty(models) || expand_models()
    for file in ("fonts",assets...)
        cp(joinpath(tool,file),file;force=true)
    end
    # A telephone wants a square picture of 180 pixels for its home screen and rounds the corners itself.
    write("icon.svg",replace(text("emblem.svg")," rx=\"13\""=>""))
    write("icon.typ","#set page(width:45pt,height:45pt,margin:0pt)\n#image(\"icon.svg\",width:45pt)\n")
    strict(`typst compile --ppi 288 icon.typ icon.png`)
    foreach(rm,("icon.svg","icon.typ"))
    write("policy.txt","# $credit\n$policy\n")
    authored && manual()
    entries=Vector{String}[]
    push!(sections["index"],"cite"=>(preview ? "Internal development" : "Cite the library"))
    foreach(mode->chapters["index",mode]*=citation(mode),editions)
    isempty(refs) || push!(sections[last(pages)],"bibliography"=>"Bibliography")
    descriptions=String[]
    for p in pages
        table=summarytable(p)
        for mode in editions
            p==last(pages) && (chapters[p,mode]*=bibliography(mode))
            marker=mode==:md ? r"(?m)^<a id=.*\n\n##" : r"(?m)^##"
            isempty(table) || (chapters[p,mode]=replace(chapters[p,mode],marker=>m->table*m;count=1))
        end
        twin=strip(chapters[p,:md])
        opening=sentence(split(twin,"\n\n")[3])
        summaries[p]=plain(opening)
        parts=join(last.(sections[p]),"; ")
        push!(descriptions,"- [$(titles[p])]($base$p.md) · "*opening*(isempty(parts) ? "" : " Sections: $parts."))
        intro="# $(titles[p])\n\n$lib $version · Built $build_date · [Web page]($base$p.html)\n\n<a id=\"$p\"></a>"
        write("$p.md",stamp,replace(twin,r"^<a id=\"[^\"]+\"></a>\n\n# [^\n]+"=>intro;count=1),"\n")
        for m in eachmatch(r"""(?s)<a id="([^"]+)"></a>\s*(?:#+ ([^\n]+)\n)?(.*?)(?=<a id="[^"]+"></a>\s*#|\z)""",text("$p.md"))
            id,title,body=m.captures
            title=title===nothing ? titles[p] : replace(title,"`"=>"")
            push!(entries,["$p.html#$id",title,titles[p],plain(body)])
        end
    end
    write("search.js","// $credit\n(window.waterWaveSearch ??= {})[$(JSON.json(lib))] = $(JSON.json(entries));\n")
    setup=authored ? "See the [first page]($(base)index.md) for installation and examples." :
        !unfinished ? "Install it in Julia with `using Pkg; Pkg.add(\"$lib\")`." :
        "From the library checkout run `julia` and install the local copy with `using Pkg; Pkg.develop(path=pwd()); using $lib`."
    isempty(models) || (setup*=" See the [models]($(base)models.md) and [models.json]($(base)models.json).")
    write("llms.txt",stamp,"# $lib $version · Built $build_date\n\n$setup\n\n",join(descriptions,"\n"),"\n\n[Full text]($(base)llms-full.txt)\n")
    write("llms-full.txt",stamp,join((replace(text("$p.md"),stamp=>"") for p in pages),"\n"))
    book=authored ? "" : replace(text(joinpath(tool,"book.typ")),"LIBRARY"=>lib)
    for (i,p) in enumerate(pages)
        html=webmath(pandoc(chapters[p,:html],"html5"))
        html=lines(replace(html,r"(?s)<table>.*?</table>"=>t->"<div class=\"table\">$(column_labels(t))</div>"))
        html=replace(html,r"""<img src="[\w-]+\.svg"[^>]*>""" => x->begin
            file=split(x,'"')[2]
            svg=replace(strip(text(file)),strip(stamp)=>"")
            alt=match(r"\balt=\"([^\"]+)\"",x)
            label=alt===nothing || occursin(r"(?i)\baria-label=|<title\b",svg) ? "" : " aria-label=\"$(alt[1])\""
            """<a href="$file" class="drawing"$label>$svg</a>"""
        end)
        html=replace(html,r"""<img src="([\w-]+)\.(gif|webp)"([^>]*)>""" => x->begin
            m=match(r"""<img src="([\w-]+)\.(gif|webp)"([^>]*)>""",x)
            stem,ext=m[1],m[2]
            rest=rstrip(replace(m[3],r"\s*/\s*$"=>""))
            file="$stem.$ext"
            still=isfile("$stem.svg") ? """ data-still="$stem.svg\"""" : ""
            """<a href="$file" class="animation"$still><img src="$file"$rest loading="lazy" decoding="async"></a>"""
        end)
        write("$p.html",webpage(i,colour(html)))
        authored && continue
        typ=typeset(chapters[p,:typst])
        # Keep a signature, its explanation and its example on the same page.
        typ=replace(typ,r"(?ms)^=== `.*?(?=^= |\z|^==+ )"=>x->"#block(breakable:false)[\n$x\n]\n")
        typ=replace(typ,r"(?s)#figure\(\s*align\(center\)\[(#table\(.*?)\]\s*, kind: table\s*\)"=>s"#align(left)[\1]")
        book*="\n#pagebreak()\n"*typ
    end
    authored || write("manual.typ",book,"\n",text(joinpath(tool,"index.typ")))
    target=joinpath(root,"help.jl")
    marker="# $credit\n# Unicode help for Julia\n"
    if isfile(target) && startswith(text(target),marker)
        mod=getfield(Main,Symbol(lib))
        owned(name)=(v=getfield(mod,Symbol(name)); v isa Function && parentmodule(v)===mod)
        guide=marker*join("Base.Docs.getdoc(::typeof($name)) = Markdown.parse($(repr(body)))\n" for (name,body) in sort(collect(help)) if owned(name))
        text(target)==guide || write(target,guide)
    end
    authored || strict(`typst compile --jobs 1 manual.typ manual.pdf`)
    if !isempty(models)
        if !authored
            query="query(heading).filter(h=>h.has(\"label\")).map(h=>(str(h.label),h.location().page()))"
            for (id,page) in JSON.parse(strict(`typst eval --in manual.typ $query`))
                startswith(id,"model-") && (model_pages[chopprefix(id,"model-")]=page)
            end
        end
        publish_models()
    end
end
