# Dr. Denys Dutykh (WaterWaveLab, https://waterwavelab.org)
using Documenter, TOML
const D, M, JSON = Documenter, Documenter.MarkdownAST, Documenter.HTMLWriter.JSON
const credit = "Dr. Denys Dutykh (WaterWaveLab, https://waterwavelab.org)"
const stamp = "<!-- $credit -->\n"
const project = isfile("Project.toml") ? TOML.parsefile("Project.toml") : Dict()
haskey(project,"name") && haskey(project,"version") ||
    error("Run build.jl from the library whose Project.toml gives its name and version. To try Demo, run make -C test/Demo docs from WaterWaveDocs.")
# An explicit private preview must never bypass the licence check at release.
function private_preview(project)
    get(get(project, "waterwavelab", Dict()), "private", false) === true || return false
    endswith(project["version"], "-DEV") || error("Remove the private preview flag and choose a licence before release.")
    true
end
const preview = private_preview(project)
const unfinished = endswith(project["version"], "-DEV")
preview || (project["version"] = chopsuffix(project["version"], "-DEV"))
const lib,version = project["name"],project["version"]
const base = preview ? "" : "https://waterwavelab.org/docs/$lib/"
length(ARGS)>1 && first(ARGS) in ("docs","check") || error("Use build.jl docs|check index [pages...] in the library.")
const pages = ARGS[2:end]
const root = abspath("docs")
const terms = isfile("LICENSE") ? read("LICENSE",String) : ""
const site = joinpath(root,"build")
const tool = @__DIR__
const policy = "default-src 'self'; script-src 'self'; style-src 'self'; img-src 'self' data:; font-src 'self'; object-src 'none'; base-uri 'self'; frame-ancestors 'none'"
text(file) = read(file,String)
slug(s) = replace(s,r"[^\pL0-9_.-]+"=>"-")
esc(s) = replace(s,"&"=>"&amp;","<"=>"&lt;",">"=>"&gt;","\""=>"&quot;")
for file in ("math","writer","shared","models","render","check")
    include(file*".jl")
end

function build(mod)
    first(pages)=="index" || error("Put index first in the Makefile page list.")
    config=TOML.parsefile(joinpath(tool,"Project.toml"))
    version=config["compat"]["Documenter"]
    "="*string(D.DOCUMENTER_VERSION)==version || error("Use Documenter $version.")
    for (name,v) in config["tools"]
        Sys.which(name) === nothing && error("Put $name $v on PATH before building the book.")
        first(split(read(`$name --version`,String)),2)==[name,v] || error("Use $name $v.")
    end
    sort(pages .* ".md") == filter(endswith(".md"),readdir(joinpath(root,"src"))) ||
        error("List each page of docs/src once in the Makefile.")
    read_models()
    (authored || !isempty(models)) && prepare()
    D.makedocs(;root,modules=[mod],sitename=lib,remotes=nothing,pages=pages .* ".md",
        format=Book(),doctest=true,checkdocs=:exports,warnonly=false)
    cd(site) do
        missing = setdiff(string.(names(mod)),first.(api))
        isempty(missing) || error("Add docstrings and include these public names in @docs: $missing")
        render()
    end
end
if first(ARGS)=="docs"
    pushfirst!(LOAD_PATH,pwd())
    @eval using $(Symbol(lib))
    build(getfield(Main,Symbol(lib)))
end
isdir(site) || error("Missing docs/build. Run the docs command before check, with the same list of pages.")
cd(check,site)
