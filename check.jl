# Dr. Denys Dutykh (WaterWaveLab, https://waterwavelab.org)
const assets=("reader.js","theme.js","book.css","emblem.svg")
function checklink(page,url,targets)
    occursin(r"^https://[\w.-]+(?:/\S*)?$",url) && return # No network access.
    parts=split(url,'#',limit=2)
    path=isempty(first(parts)) ? page : first(parts)
    occursin(r"^[\w./-]+$",path) && !startswith(path,"/") && !occursin("..",path) &&
        isfile(path) || error("Broken or unsafe link '$url' on $page. Use a local file or HTTPS link.")
    length(parts)==1 || last(parts) in get(targets,path,String[]) ||
        error("Broken fragment '$url' on $page. Check the heading or label.")
end

function checklinks(page,s,targets,pattern)
    for m in eachmatch(pattern,s)
        checklink(page,m[1],targets)
    end
end

function check()
    for file in ("llms.txt","llms-full.txt","policy.txt","search.js","manual.pdf")
        isfile(file) || error("Missing $file. Run make docs.")
    end
    if isfile("../models.json")
        isfile("models.json") || error("Missing models.json. Rebuild the model entries.")
        records=JSON.parse(text("models.json"))
        keys_of(rs)=[r["key"] for r in rs]
        keys_of(records)==keys_of(JSON.parse(text("../models.json"))) ||
            error("The model list has changed. Rebuild models.json.")
    end
    readlines("policy.txt")[end]==policy || error("Restore the required policy in policy.txt.")
    for f in assets
        text(f)==text(joinpath(tool,f)) || error("Unexpected $f. Rebuild the documentation.")
    end
    css=text("book.css")
    occursin(r"@import"i,css) && error("Remove CSS imports. Use the local fonts.")
    checklinks("book.css",css,Dict(),r"url\((.*?)\)")
    targets=Dict{String,Vector{String}}()
    if authored
        info=JSON.parse(text("manual.json"))
        targets["manual.pdf"]=["page=$i" for i in info["pages"]]
    end
    for p in pages, ext in (".html",".md")
        f=p*ext
        isfile(f) || error("Missing edition $f. Run make docs.")
        ids=[String(m[1]) for m in eachmatch(r"""\sid="([^"]+)""",text(f))]
        allunique(ids) || error("Use unique anchors in $f.")
        targets[f]=ids
    end
    entries=JSON.parse(chopsuffix(last(split(text("search.js"),"] = ";limit=2)),";\n"))
    foreach(e->checklink("search.js",first(e),targets),entries)
    index,full=text("llms.txt"),text("llms-full.txt")
    for p in pages
        f=p*".html"
        any(startswith(first(e),"$f#") for e in entries) || error("Rebuild the words of the search: $f is missing.")
        html=text(f)
        count(r"""<h3 id="[^"]+"><code""",html)==count(r"""<td><a href="#""",html) || error("Check the summary table on $p for broken rows.")
        scripts=("""<script src="theme.js"></script>""","""<script src="reader.js" defer></script>""")
        address=preview ? """<meta name="robots" content="noindex">""" : "<link rel=\"canonical\" href=\"$base$(p=="index" ? "" : f)\">"
        bad=r"""(?i)<\s*(script|style|base|object|embed|iframe|foreignObject|video|audio|source|form|set|animate|animateTransform|animateMotion|mpath|handler)\b|<[^>]*\s(?:style|on[\w-]+|srcset|http-equiv)\s*=|(?:href|src)\s*=\s*[^"]"""
        all(s->count(s,html)==1,scripts) && !occursin(bad,replace(html,(s=>"" for s in scripts)...)) ||
            error("Content policy violation in $f. Remove inline or unapproved content.")
        count(address,html)==1 || error("Give the address of $f once in its head.")
        occursin(r"""<meta name="description" content="[^"]{20,300}">""",html) ||
            error("Open $p.md with a sentence of 20 to 300 characters. It describes the page where it is shared.")
        for m in eachmatch(r"""<(?:img|link)\b[^>]*?\s(?:src|href)\s*=\s*"([^"]+)""",replace(html,address=>""))
            occursin(r"^[\w.-]+$",m[1]) || error("Use local assets in $f instead of $(m[1]).")
        end
        occursin(r"""href\s*=\s*"https?://[^"]+\.svg" """,html) && error("Use local assets for drawings.")
        links=replace(html,r"""<image xlink:href="data:image/png;base64,iVBORw0KGgo[A-Za-z0-9+/=]+(?=")"""=>"<image")
        checklinks(f,links,targets,r"""(?:href|src|data-still)\s*=\s*"([^"]+)""")
        twin=text("$p.md")
        cells=replace(html,r"<td [^>]*>"=>"<td>","\u00a0"=>" ",r"<em>([^<]+)</em><sub>(\w+)</sub>"=>s"\1_\2",
            r"<td><em>([^<]+)</em></td>"=>s"<td>\1</td>",r"<span class=\"[cvkd]\">([^<]*)</span>"=>s"\1")
        if authored
            for s in info["shared"][p]
                row=s isa AbstractVector
                expected=row ? join(("<td>$(esc(x))</td>" for x in s),"\n") : replace(esc(s),"'"=>"&#39;")
                plain=row ? "|"*join(s,"|")*"|" : s
                occursin(plain,twin) && occursin(expected,cells) || error("Shared content changed on $p. Rebuild the manual and pages.")
            end
        end
        prose=replace(html,r"(?s)<svg\b.*?</svg>"=>"")
        ids=Set(m[1] for m in eachmatch(r"""\sid="([^"]+)""",prose))
        setdiff(ids,["search","find","contents","theme-toggle"])==Set(targets[p*".md"]) || error("Anchors differ on $p. Check both editions.")
        checklinks("$p.md",twin,targets,r"\]\(((?:[^()\n]|\([^()\n]*\))+)\)")
        occursin("]($base$p.md)",index) && occursin(replace(twin,stamp=>""),full) ||
            error("Restore $p in both reading lists.")
    end
    count_text=length(pages)==1 ? "one page and its twin" : "$(length(pages)) pages and twins"
    println("$lib: $count_text checked. Open $site/index.html.")
end
