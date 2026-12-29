# Dr. Denys Dutykh (WaterWaveLab, https://waterwavelab.org)
using Printf
const authored = isdir(joinpath(root,"manual"))
const editions = authored ? (:md,:html) : (:md,:html,:typst)
const data = Dict{String,Any}("project"=>project,"examples"=>Dict(),"numbers"=>Dict(),"tables"=>Dict())
const inserts = IdDict()
const groups = Dict{String,String}()
const shared = Dict(p=>Any[] for p in pages)
const destinations = Dict{String,String}()
rows(file) = isfile("docs/$file") ? JSON.parse(text("docs/$file")) : Dict()
# Write 1.03e-12 and 0.00021 with a power of ten and group the digits of ten thousand or more in threes.
const superscript=Dict(zip("-0123456789","⁻⁰¹²³⁴⁵⁶⁷⁸⁹"))
raised(n)=join(superscript[c] for c in string(parse(Int,n)))
power(m)=(m[1]=="1" ? "" : m[1]*" × ")*"10"*raised(m[2])
minus(s)=replace(s,r"(?<![\w.])-(?=\d)"=>"−")
function fmt(x::AbstractString,_)
    m=match(r"^(-?\d+(?:\.\d+)?)[eE]([-+]?\d+)$",x)
    z=match(r"^(-?)0\.(000+)([1-9])(\d*)$",x)
    z===nothing || (m=(z[1]*z[3]*(isempty(z[4]) ? "" : "."*z[4]),"-$(length(z[2])+1)"))
    minus(m===nothing ? x : power(m))
end
function fmt(x,d)
    s=@sprintf("%.*f",d,x)
    minus(length(match(r"\d+",s).match)<5 ? s : replace(s,r"^-?\d+"=>m->replace(m,r"(?<=\d)(?=(\d{3})+$)"=>",")))
end

# Run a program once in the given folder. The lines ## divide it into parts, each with its own answer.
function answers(f,folder)
    parts=split(chomp(replace(text(f),"# $credit\n"=>"")),"\n##\n")
    if length(parts)>1
        f=joinpath(folder,basename(f))
        write(f,join(parts,"\nprintln('\\f')\n"))
    end
    out=read(Cmd(`$(Base.julia_cmd()) --startup-file=no --project=$(pwd()) $(abspath(f))`;dir=folder),String)
    outs=chomp.(split(out,"\f\n"))
    length(outs)==length(parts) || error("Expected $(length(parts)) answers from $(basename(f)), got $(length(outs)).")
    any(isempty∘strip,outs) && error("Print an answer in each part of $(basename(f)).")
    name=first(splitext(basename(f)))
    [(length(parts)==1 ? name : "$name-$i")=>(string(c),string(o)) for (i,(c,o)) in enumerate(zip(parts,outs))]
end

# The programs in the order in which the pages show them, then those which only the book prints.
function reading_order()
    files=filter(endswith(".jl"),isdir("docs/examples") ? readdir("docs/examples";join=true) : String[])
    order=String[]
    for p in pages, m in eachmatch(r"^\[([^\]]+)\]\(@example(?::([^)]+))?\)"m,text("docs/src/$p.md"))
        k=m[2]===nothing ? m[1] : m[2]
        f=joinpath("docs/examples",k*".jl")
        push!(order,f in files ? f : replace(f,r"-\d+\.jl$"=>".jl"))
    end
    union(filter(in(files),order),files)
end

# A reader pastes the programs of all pages into one session. Run them so, and return the answers.
function session(files)
    out=read(Cmd(`$(Base.julia_cmd()) --startup-file=no --project=$(pwd()) $tool/session.jl $(abspath.(files))`;dir=mktempdir()),String)
    # The loop stops at a failure, whose message follows two form feeds.
    before,fault...=split(out,"\f\f";limit=2)
    outs=split(before,"\f\n")
    isempty(fault) || error("Readers paste all programs into one session. There $(basename(files[length(outs)])) stops, after the programs before it: $(only(fault))\nUse a name that no other program, Julia or a library gives to something else.")
    chomp.(outs[1:length(files)])
end

function prepare()
    order=reading_order()
    together=@async isempty(order) ? String[] : session(order)
    # The examples run one after the other in one temporary folder. One may read the file that another wrote.
    folder=mktempdir()
    alone=Dict{String,String}()
    for f in sort(order)
        parts=answers(f,folder)
        merge!(data["examples"],Dict(parts))
        alone[f]=join((out for (_,(_,out)) in parts),"\n")
    end
    for (f,out) in zip(order,fetch(together))
        out==alone[f] || error("$(basename(f)) prints something else when the other programs ran before it:\n$out\nalone:\n$(alone[f])")
    end
    for (key,v) in rows("numbers.json")
        if haskey(v,"value")
            data["numbers"][key]=fmt(v["value"],v["digits"])
        else
            all(r->length(r)==length(v["header"])==length(v["digits"]),v["rows"]) || error("Check the column counts in $key.")
            data["tables"][key]=[v["header"],[fmt.(r,v["digits"]) for r in v["rows"]]...]
        end
    end
    for (key,rs) in rows("notation.json")
        all(r->length(r)==3,rs) || error("Give each symbol a meaning and unit in $key.")
        symbols=first.(rs)
        allunique(symbols) && all(s->occursin(r"^[\pL\pN]+(?:_[\pL\pN]+)*$",s),symbols) ||
            error("Give each symbol one plain Unicode spelling in $key.")
        haskey(data["tables"],key) && error("Give $key a unique table name.")
        data["tables"][key]=[["Symbol","Meaning","SI unit"],rs...]
    end
end

function insert(n,p,mode)
    kind,key=inserts[n]
    kind=="models" && return "«models»"
    if kind=="model"
        p=="models" || error("Put [$key](@model) on models.md.")
        if mode==:md
            push!(web_models,key)
            push!(sections[p],"model-$key"=>only(m["name"] for m in models if m["key"]==key))
        end
        return "«model:$key»"
    end
    kind=="manual" && return "«manual:$key»"
    if kind=="data"
        label=join(md(c,p,mode) for c in n.children)
        return "[$label](data/$key.csv)"
    end
    if kind=="number"
        value=data["numbers"][key]
        mode==:md && push!(shared[p],value)
        # The name of a method is written as code.
        return endswith(value,"()") ? "`$value`" : value
    end
    if kind=="example"
        code,out=data["examples"][key]
        mode==:md && push!(shared[p],code,out)
        return fence("julia",code)*fence("text",out)
    elseif kind=="drawing"
        id="fig-"*key
        number(id,"fig-",mode)
        cap=join(md(c,p,mode) for c in n.children)
        alt=plain(cap)
        return anchor(id,mode)*"![$alt]($key.svg)\n\n**«caption:$id».** $cap"
    elseif kind=="animation"
        id="fig-"*key
        number(id,"fig-",mode)
        cap=join(md(c,p,mode) for c in n.children)
        alt=plain(cap)
        if mode==:md
            return anchor(id,mode)*"![$alt]($key.gif)\n\n**«caption:$id».** $cap ([Animation GIF]($key.gif) · [Static key-frames SVG]($key.svg))"
        end
        return anchor(id,mode)*"![$alt]($key.gif)\n\n**«caption:$id».** $cap"
    end
    rs=data["tables"][key]
    mode==:md && append!(shared[p],rs[2:end])
    # On the web pages a symbol is italic and carries its index below the line.
    if mode==:html && kind=="notation"
        rs=[first(rs),([replace("*$(first(r))*",r"_(\w+)\*"=>s"*~\1~"),r[2:end]...] for r in rs[2:end])...]
    end
    line(r)="|"*join(r,"|")*"|\n"
    line(first(rs))*line(fill("---",length(first(rs))))*join(line.(rs[2:end]))
end

function strict(cmd)
    log=IOBuffer()
    out=IOBuffer()
    proc=run(pipeline(ignorestatus(cmd),stdout=out,stderr=log))
    msg=String(take!(log))
    success(proc) && isempty(msg) || error("Fix the Typst diagnostics:\n$msg")
    String(take!(out))
end

manual_link(key)=get(destinations,key) do
    error("Unknown manual label $key.")
end

function manual()
    for (kind,key) in values(inserts)
        kind=="drawing" && cp("../figures/$key.svg","$key.svg";force=true)
        if kind=="animation"
            gif="../figures/$key.gif"
            still="../figures/$key.svg"
            isfile(gif) && !islink(gif) || error("Supply the animation in docs/figures/$key.gif.")
            isfile(still) && !islink(still) || error("Supply the synchronized static key-frame figure in docs/figures/$key.svg.")
            cp(gif,"$key.gif";force=true)
            cp(still,"$key.svg";force=true)
        end
        if kind=="data"
            # Copy only measurements explicitly linked by the author.
            src="../data/$key.csv"
            isfile(src) && !islink(src) || error("Supply the observations in docs/data/$key.csv.")
            mkpath("data")
            cp(src,"data/$key.csv";force=true)
        end
    end
    data["built"]=build_date
    cff=isfile("../../CITATION.cff") ? match(r"^license: (\S+)"m,read("../../CITATION.cff",String)) : nothing
    data["licence"]=preview ? nothing : cff!==nothing ? cff[1] : occursin("MIT License",terms) ? "MIT" :
        occursin("GNU AFFERO",terms) ? "AGPL-3.0-only" : error("Add CITATION.cff with a license line, or LICENSE with the MIT or GNU Affero licence.")
    data["api"]=[(name,titles[p],groups[name],s,calls[name]==name ? "" : calls[name]) for (name,p,_,s) in api]
    labels=mktempdir() do dir
        for part in ("manual","figures","refs.bib")
            ispath("../$part") && cp("../$part","$dir/$part")
        end
        mkdir("$dir/WaterWaveDocs")
        for file in ("manual.typ", "references.csl", "code.tmTheme")
            cp("$tool/$file","$dir/WaterWaveDocs/$file")
        end
        data["models"]=[m["key"] for m in models]
        write("$dir/shared.json",JSON.json(data))
        isempty(models) || model_files(dir)
        # Keep the inputs of the actual typesetting run beside every authored book.
        cp(dir,"manual-source";force=true)
        isdir("data") && cp("data","manual-source/data";force=true)
        src="$dir/manual/manual.typ"
        strict(`typst compile --jobs 1 --root $dir $src manual.pdf`)
        query="query(<wwd-index>).first().value"
        JSON.parse(strict(`typst eval --root $dir --in $src $query`))
    end
    for (key,title,page) in labels
        haskey(destinations,key) && error("Duplicate manual label $key.")
        startswith(key,"model-") && (model_pages[chopprefix(key,"model-")]=page)
        destinations[key]="[$title of the manual, p. $page](manual.pdf#page=$page)"
        if startswith(key,"fig-") && haskey(numbers,key) && startswith(title,"Figure ")
            numbers[key]=parse(Int,last(split(title)))
        end
    end
    for (name,_,_,_) in api
        haskey(destinations,"api-"*name) || error("Include #reference() for $name.")
    end
    write("manual.json",JSON.json((pages=unique(last.(labels)),shared=shared)))
    for p in pages, mode in (:html,:md)
        # The link prints as the name of a section or a theorem, which takes no article.
        article=match(r"\b(?:the|an?|its|our|this|these) «manual:([^»]+)»"i,chapters[p,mode])
        article===nothing || error("Write [$(article[1])](@manual) without an article on $p. It prints as the number of a section.")
        # A caption names the place of its figure in the manual, whose number it shares.
        chapters[p,mode]=replace(chapters[p,mode],r"«figure:[^»]+»"=>m->string(numbers[chop(m;head=8)]),
            r"«caption:[^»]+»"=>m->get(destinations,chop(m;head=9),"Figure $(numbers[chop(m;head=9)])"),
            r"«manual:[^»]+»"=>m->manual_link(chop(m;head=8)))
    end
end
