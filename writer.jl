# Dr. Denys Dutykh (WaterWaveLab, https://waterwavelab.org)
struct Book <: D.Writer end
abstract type BookFormat <: D.FormatSelector end
D.Selectors.order(::Type{BookFormat}) = 0.0
D.Selectors.matcher(::Type{BookFormat}, f, _) = f isa Book
const api = Tuple{String,String,String,String}[]
const sections = Dict(p=>Pair{String,String}[] for p in pages)
const help = Dict{String,String}()
sentence(s)=match(r"^(?:`[^`]*`|[^`])*?(?:[!?]|(?<!\bEq)(?<!\bEqs)(?<!\bp)(?<!\bpp)(?<!\bSec)(?<!\bFig)(?<!\bCh)(?<!\bVol)(?<!\bNo)(?<!\bal)\.|(?<=\bEq|\bEqs|\bp|\bpp|\bSec|\bFig|\bCh|\bVol|\bNo)\.(?!\s+[\d(])|(?<=\bet al)\.(?!\s+\())(?=\s|$)|(?s:.*)",strip(s)).match
function shorthelp(asts,p,mode)
    para=first(x for a in asts for x in a.children if x.element isa M.Paragraph)
    s=replace(sentence(md(para,p,mode)),r"\[([^\]]+)\]\([^)]+\)"=>s"\1")
    if para.next!==nothing && para.next.element isa M.CodeBlock && !occursin(r"[.?!]$",s)
        display=replace(strip(para.next.element.code),"\n"=>" ")
        s*=" `$display`"
    end
    replace(s,r",`$"=>s"`.",r", where$"=>".",r", with the fields$"=>".")
end
# The calls that open a help text, each on one line, for the list of names in the book.
signatures(asts)=join((replace(strip(n.element.code),r"\s*\n\s+"=>" ") for a in asts
    for n in Iterators.take(a.children,1) if n.element isa M.CodeBlock),"\n")
const calls = Dict{String,String}()
const firstheading = Dict{String,String}()
const displayids = IdDict{Any,String}()
const numbers = Dict{String,Int}()
const titles = Dict{String,String}()
const refs = String[]
const chapters = Dict{Tuple{String,Symbol},String}()

# Reconstruct a plain insert key even when multiple underscores trigger Markdown emphasis.
rawlabel(n) = join(c.element isa M.Text ? c.element.text :
                   c.element isa M.Emph ? "_" * rawlabel(c) * "_" :
                   c.element isa M.Strong ? "__" * rawlabel(c) * "__" :
                   c.element isa M.Code ? c.element.code :
                   error("Use a simple name inside $(n.element.destination).")
                   for c in n.children)

# Reserve citation links before Documenter resolves ordinary page links.
abstract type Citations <: D.Builder.DocumentPipeline end
D.Selectors.order(::Type{Citations}) = 2.5
function D.Selectors.runner(::Type{Citations}, doc::D.Document)
    function visit(n,signature=false)
        e=n.element
        if e isa M.Link && (e.destination=="@cite" || startswith(e.destination,"@cite:"))
            key=e.destination=="@cite" ? rawlabel(n) : String(chopprefix(e.destination,"@cite:"))
            key==slug(key) || error("Use a simple bibliography key instead of $key.")
            e.destination="#cite-$key"
            key in refs || push!(refs,key)
        elseif e isa M.Link && startswith(e.destination,"@") && !startswith(e.destination,"@ref")
            parts=split(e.destination,':';limit=2)
            kind=parts[1][2:end]
            key=length(parts)==2 ? last(parts) : rawlabel(n)
            occursin(r"^[\w.-]+$",key) || error("Use a simple name for $key.")
            if kind in ("model","models")
                model_insert(kind,key)
            elseif !authored || !(kind in ("manual","example","number","table","notation","drawing","animation","data"))
                error("Unknown insert $(e.destination).")
            elseif kind=="data" && !occursin(r"^[\w-]+$",key)
                error("Use a CSV basename without its extension for $key.")
            end
            inserts[n]=(kind,key)
            e.destination="#shared"
        elseif e isa D.DocsNode
            any(a->any(c->c.element isa M.CodeBlock && startswith(c.element.info,"jldoctest"),a.children),e.mdasts) ||
                error("Include a jldoctest in the help for $(e.object.binding).")
            for a in e.mdasts
                for (i,c) in enumerate(a.children)
                    # An indented formula after the signature is prose in Julia help.
                    if i>1 && c.element isa M.CodeBlock && c.element.info=="julia" &&
                       occursin(r"^[\w.]+\(.*::.*\) = | = .*[,.](?:\n|$)|\p{L}[₀-₉₊₋ₐ-ₜⱼ]+\([^)]*\) = ",c.element.code)
                        c.element.info="text"
                    end
                    visit(c,i==1)
                end
            end
        elseif !signature && e isa M.CodeBlock && !startswith(e.info,"jldoctest") && e.info!="text"
            error("Use jldoctest (saw $(repr(e.info))) with expected output for $(e.code).")
        end
        foreach(visit,n.children)
    end
    for p in pages
        visit(doc.blueprint.pages[p*".md"].mdast)
    end
end

function D.Selectors.runner(::Type{BookFormat}, f, doc)
    for mode in (:collect,editions...), p in pages
        chapters[p,mode]=replace(md(doc.blueprint.pages[p*".md"].mdast,p,mode),replace(strip(stamp),"--"=>"–")=>"")
    end
end
fence(lang,s) = "```$lang\n$(rstrip(s))\n```\n\n"
anchor(id,mode) = mode==:md ? "<a id=\"$id\"></a>\n\n" : "[]{#$id}\n\n"
function number(id,kind,mode)
    if mode==:collect
        haskey(numbers,id) && error("Give repeated $id a unique label.")
        numbers[id]=1+count(startswith(kind),keys(numbers))
    end
    numbers[id]
end
function md(n,p,mode)
    haskey(inserts,n) && return insert(n,p,mode)
    e=n.element
    inner()=join(md(ch,p,mode) for ch in n.children)
    twin,printable = mode==:md,mode==:typst
    e isa Union{M.Document,D.AnchoredHeader,D.DocsNodesBlock,M.TableBody,M.TableCell} && return inner()
    e isa M.Text && return e.text
    # Julia 1.14 reads the credit as an HTML block. Keep rejecting other raw HTML.
    e isa M.HTMLBlock && strip(e.html)==strip(stamp) && return "\n\n"
    e isa M.Code && return "`$(e.code)`"
    if e isa M.CodeBlock
        lang=isempty(e.info) ? "julia" : e.info
        # A program without prompts gives its answer after the line "# output". The pages show the answer apart.
        parts=startswith(lang,"julia") ? split(e.code,r"\n+# output\n+";limit=2) : [e.code]
        return fence(lang,first(parts))*join(fence("text",answer) for answer in parts[2:end])
    end
    e isa M.Paragraph && return inner()*"\n\n"
    if e isa M.Heading
        n.parent.element isa D.AnchoredHeader || return "**$(inner())**\n\n"
        id=slug(n.parent.element.anchor.id)
        title=inner()
        e.level==2 && twin && push!(sections[p],id=>plain(title))
        if e.level==1
            firstheading[p]=id
            twin && (titles[p]=plain(title))
            id=p
        end
        return heading(id,mode,repeat("#",e.level)*" $title")
    end
    e isa M.Item && return "- "*strip(inner())*"\n"
    e isa M.List && e.type==:bullet && return inner()*"\n"
    e isa M.Strong && return "**$(inner())**"
    e isa M.Emph && return "*$(inner())*"
    e isa M.Admonition && return "> **$(e.title).** "*replace(strip(inner()),"\n"=>"\n> ")*"\n\n"
    e isa M.Table && return inner()*"\n"
    e isa M.TableHeader && return inner()*"|"*repeat("---|",length(n.parent.element.spec))*"\n"
    e isa M.TableRow && return "|"*join([md(c,p,mode) for c in n.children],"|")*"|\n"
    if e isa D.PageLink
        id=slug(e.fragment)
        dest=splitext(basename(e.page.source))[1]
        get(firstheading,dest,nothing)==id && (id=dest)
        label=inner()
        if startswith(id,"cite-")
            dest=last(pages)
            label=cited(id[6:end])
        elseif haskey(numbers,id)
            k=authored && startswith(id,"fig-") ? "«figure:$id»" : string(numbers[id])
            label*=startswith(id,"eq-") ? " ($k)" : " (Figure $k)"
        end
        url=printable ? "#"*(isempty(id) ? dest : id) :
            dest*(twin ? ".md" : ".html")*(isempty(id) ? "" : "#$id")
        return "[$label]($url)"
    end
    if e isa M.Link && startswith(e.destination,"https://")
        # A reader of Markdown stays in Markdown on the pages of another library.
        url=twin ? replace(e.destination,r"^(https://waterwavelab\.org/docs/\w+/[\w.-]+)\.html(?=#|$)"=>s"\1.md") : e.destination
        return "[$(inner())]($url)"
    end
    e isa M.InlineMath && return twin ? "`$(unicode(e.math))`" : "\$$(e.math)\$"
    if e isa M.DisplayMath
        m=match(r"(?s)^(.+?)\\label\{(eq-[a-zA-Z0-9-]+)\}\s*$",e.math)
        tex=isnothing(m) ? strip(e.math) : strip(m[1])
        id=get!(displayids,n,isnothing(m) ? "eq-$(length(displayids)+1)" : string(m[2]))
        k=number(id,"eq-",mode)
        twin && return anchor(id,mode)*fence("text","$(unicode(tex))    ($k)")
        math="\$\$\n$tex\n\$\$"
        return printable ? "$math []{#$id}\n\n" : "::: {#$(id) .equation}\n$math [($k)]{.number}\n:::\n\n"
    end
    if e isa D.LocalImage
        id="fig-"*slug(splitext(basename(e.path))[1])
        k=number(id,"fig-",mode)
        cap=inner()
        printable && return "![$(cap)]($(e.path)){#$id width=69%}"
        return anchor(id,mode)*"![$cap]($(e.path))\n\n**Figure $k.** $cap"
    end
    if e isa D.DocsNode
        id=slug(e.anchor.id)
        name=string(e.object.binding.var)
        body=join(md(a,p,mode) for a in e.mdasts)
        if twin
            groups[name]=isempty(sections[p]) ? "" : last(sections[p]).second
            push!(api,(name,p,id,shorthelp(e.mdasts,p,mode)))
            calls[name]=signatures(e.mdasts)
            help[name]=replace(body,r"(?m)^<a id=.*\n\n"=>"")
        end
        return heading(id,mode,"### `$name`")*body
    end
    error("Replace unsupported Markdown element $(typeof(e)) on $p.")
end

heading(id,mode,s) = mode==:md ? anchor(id,mode)*s*"\n\n" : "$s {#$id}\n\n"
