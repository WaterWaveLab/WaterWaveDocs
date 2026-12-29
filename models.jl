# Dr. Denys Dutykh (WaterWaveLab, https://waterwavelab.org)
const facts = ("describes"=>"Describes", "assumes"=>"Assumes", "suits"=>"Suits",
    "conserves"=>"Conserves", "solutions"=>"Exact solutions", "source"=>"Source", "use"=>"Call")
const models = Any[]
const web_models = String[]
const model_pages = Dict{String,Int}()

function model_records(records)
    filled(x) = x isa AbstractString && !isempty(strip(x))
    records isa AbstractVector && !isempty(records) || error("Give docs/models.json a nonempty list of models.")
    seen=Set{String}()
    for (i,m) in enumerate(records)
        m isa AbstractDict && filled(get(m,"key",nothing)) || error("Give model $i a key.")
        k=m["key"]
        occursin(r"^[\w-]+$",k) || error("Use letters, digits, underscores or hyphens for model $k.")
        k in seen && error("Model key $k occurs twice.")
        push!(seen,k)
        for field in ("name","equation",first.(facts)...)
            filled(get(m,field,nothing)) || error("Fill in $field for model $k.")
        end
        rs=get(m,"symbols",nothing)
        rs isa AbstractVector && !isempty(rs) && all(r->r isa AbstractVector && length(r)==3 && all(filled,r),rs) ||
            error("Give each symbol a meaning and a unit in symbols for model $k.")
        allunique(first.(rs)) || error("Define each symbol once in model $k.")
        names=get(m,"covers",nothing)
        names isa AbstractVector && !isempty(names) && all(filled,names) || error("Fill in covers for model $k.")
        unicode(m["equation"])
    end
    records
end

function coverage(records,names)
    owner=Dict{String,String}()
    for m in records, n in m["covers"]
        haskey(owner,n) && error("Cover $n only once. Check $(owner[n]) and $(m["key"]).")
        owner[n]=m["key"]
    end
    isnothing(names) && return
    any(isempty,names) && error("Remove blank lines from the output of docs/models.jl.")
    missing=setdiff(names,keys(owner))
    extra=setdiff(keys(owner),names)
    isempty(missing) || error("Add a model covering $(join(missing,", ")).")
    isempty(extra) || error("No such name in docs/models.jl: $(join(extra,", ")). Check covers.")
end

function read_models()
    isfile("docs/models.json") || return
    append!(models,model_records(rows("models.json")))
    "models" in pages || error("Add models.md to docs/src and models to the page list.")
    names=isfile("docs/models.jl") ? strip.(readlines(`$(Base.julia_cmd()) --startup-file=no --project=. docs/models.jl`)) : nothing
    coverage(models,names)
end

# Reserve citations in the order of the pages. Links to functions wait for the full list of public names.
function model_insert(kind,key)
    entries=kind=="models" ? models : filter(m->m["key"]==key,models)
    isempty(entries) && error("Supply $key in docs/models.json.")
    for m in entries, (field,_) in facts
        kind=="models" && field!="suits" && continue
        model_words(kind=="models" ? sentence(m[field]) : m[field],:collect)
    end
end

function model_words(words,mode)
    function readword(n)
        e=n.element
        inside()=join(readword(c) for c in n.children)
        if e isa M.Link
            if startswith(e.destination,"https://")
                return mode==:plain ? inside() : md(n,"models",mode)
            end
            length(n.children)==1 && only(n.children).element isa Union{M.Code,M.Text} ||
                error("Give $(e.destination) a single name in docs/models.json.")
            key=only(n.children).element
            tag=key isa M.Code ? key.code : key.text
            if e.destination=="@cite" || startswith(e.destination,"@cite:")
                tag=e.destination=="@cite" ? tag : String(chopprefix(e.destination,"@cite:"))
                tag==slug(tag) || error("Use a simple bibliography key instead of $tag.")
                tag in refs || push!(refs,tag)
                mode==:book && return "[@$tag]"
                mode==:plain && return cited(tag)
                id="cite-$tag"
                label=cited(tag)
                page=last(pages)
            elseif e.destination=="@ref"
                mode==:collect && return ""
                i=findfirst(a->first(a)==tag,api)
                isnothing(i) && error("Unknown public name $tag in docs/models.json.")
                mode==:plain && return tag
                mode==:book && return "[`$tag`](#api-$tag)"
                _,page,id,_=api[i]
                label="`$tag`"
            elseif e.destination=="@number"
                return get(data["numbers"],tag) do
                    error("Supply $tag in docs/numbers.json.")
                end
            else
                error("Check $(e.destination) in docs/models.json.")
            end
            url=mode==:typst ? "#$id" : page*(mode==:md ? ".md" : ".html")*"#$id"
            return "[$label]($url)"
        end
        e isa M.Strong && return mode==:plain ? inside() : "**$(inside())**"
        e isa M.Emph && return mode==:plain ? inside() : "*$(inside())*"
        # A book sets \frac inside a line with a bare slash, and 3a/4d would then have two meanings.
        e isa M.InlineMath && occursin("\\frac",e.math) &&
            error("Write the fraction in $(e.math) with a slash, as in 3a/(4d^3). See docs/models.json.")
        mode==:plain && e isa M.Code && return e.code
        mode==:plain && e isa M.InlineMath && return unicode(e.math)
        md(n,"models",mode)
    end
    ast=convert(M.Node,D.Markdown.parse(replace(strip(words),r"\s*\n\s*"=>" ")))
    length(ast.children)==1 && only(ast.children).element isa M.Paragraph ||
        error("Use one paragraph per model fact: $words")
    join(readword(c) for c in only(ast.children).children)
end

# A power in a unit, such as L^α or L^(β/4), is raised in the book and on the page.
unitpowers(unit)=replace(unit,r"\^\([^()\s]+\)|\^\w"=>p->"^"*strip(p,['^','(',')'])*"^")

# In a book a symbol of the list stands in mathematics, in the letters of the formula above it.
function symbolmath(mark)
    s=Base.Unicode.normalize(mark,:NFD)
    for (name,accent) in accents
        s=replace(s,Regex("(\\pL)$accent")=>SubstitutionString("\\\\$name{\\1}"))
    end
    "\$"*replace(s,r"[₀-₉]"=>d->"_$(only(d)-'₀')","ₓ"=>"_x","ₜ"=>"_t")*"\$"
end

function model_text(m,short,mode)
    id="model-"*m["key"]
    title=m["name"]
    tex=m["equation"]
    eq=mode==:md ? fence("text",unicode(tex)) : "\$\$\n$tex\n\$\$\n\n"
    if short
        path=mode==:md ? "models.md" : mode==:html ? "models.html" : ""
        return "**[$title]($path#$id)**\n\n"*eq*model_words(sentence(m["suits"]),mode)*"\n\n"
    end
    s=heading(id,mode,"## $title")*eq
    for (mark,meaning,unit) in m["symbols"]
        sym=mode==:md ? "`$mark`" : mode==:book ? symbolmath(mark) : replace("*$mark*",r"_(\w+)\*"=>s"*~\1~")
        s*="$sym · $(model_words(meaning,mode)) ($(mode==:md ? unit : unitpowers(unit)))  \n"
    end
    s*="\n"
    for (field,label) in facts
        s*="**$label.** "*model_words(m[field],mode)*"\n\n"
    end
    s
end

function expand_models()
    for m in models
        k=m["key"]
        count(==(k),web_models)==1 || error("Put [$k](@model) exactly once on models.md.")
    end
    for p in pages, mode in editions
        chapters[p,mode]=replace(chapters[p,mode],r"«models»"=>_->join(model_text(m,true,mode) for m in models),
            r"«model:[\w-]+»"=>s->model_text(only(m for m in models if m["key"]==chop(s;head=7)),false,mode))
    end
end

function model_files(dir)
    mkdir("$dir/models")
    list=IOBuffer()
    header="// Dr. Denys Dutykh (WaterWaveLab, https://waterwavelab.org)\n"
    println(list,header)
    for m in models
        k=m["key"]
        typ=typeset(model_text(m,false,:book))
        # The heading, the equation and its symbols stay together on one page. The space above
        # them is the space above any heading of a section.
        head,rest=split(typ,r"^(?=#strong\[)"m;limit=2)
        facts=replace(rest,r"(?m)^#strong\[.*$"=>s"#block(breakable:false)[\0]")
        write("$dir/models/$k.typ",header*"#block(width:100%,breakable:false,above:1.65em)[\n$head\n]\n$facts")
        println(list,"#block(width:100%,breakable:false)[\n",typeset(model_text(m,true,:book)),"]")
    end
    write("$dir/list.typ",take!(list))
end

function publish_models()
    out=Any[]
    html=text("models.html")
    for m in models
        k=m["key"]
        page=get(model_pages,k,nothing)
        isnothing(page) && error("Include #model(\"$k\") in the book.")
        tex=m["equation"]
        # Copy the very formula that the browser reads.
        found=match(Regex("(?s)<h2 id=\"model-$k\">.*?</h2>\\s*<p>(<math .*?</math>)"),html)
        isnothing(found) && error("Put [$k](@model) in its own paragraph in models.md.")
        mathml=found[1]
        entry=Dict{String,Any}(field=>model_words(m[field],:plain) for (field,_) in facts)
        merge!(entry,Dict(f=>m[f] for f in ("key","name","covers")))
        entry["symbols"]=[[mark,model_words(meaning,:plain),unit] for (mark,meaning,unit) in m["symbols"]]
        entry["equation"]=(latex=tex,unicode=unicode(tex),mathml=mathml)
        entry["web"]=base*"models.html#model-$k"
        entry["pdf"]=base*"manual.pdf#page=$page"
        push!(out,entry)
    end
    write("models.json",JSON.json(out))
end
