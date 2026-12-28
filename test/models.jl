# Dr. Denys Dutykh (WaterWaveLab, https://waterwavelab.org)
@testset "One description per model" begin
    m=only(models)
    for field in keys(m)
        copy=deepcopy(m)
        delete!(copy,field)
        @test_throws field model_records([copy])
        copy[field]=field in ("symbols","covers") ? [] : "   "
        @test_throws field model_records([copy])
    end
    for bad in ([["u","height",""]],[["u","height"]])
        @test_throws "symbol" model_records([merge(m,Dict("symbols"=>bad))])
    end
    @test_throws "twice" model_records([m,m])
    @test_throws "absent" coverage([m],["midpoint","absent"])
    @test_throws "midpoint" coverage([m],String[])
    @test_throws "only once" coverage([m,m],["midpoint"])
    @test_throws "unknown" model_insert("model","unknown")
    @test_throws "missing" model_words("[`missing`](@ref)",:html)
    @test_throws "missing" model_words("[missing](@number)",:md)
    @test model_words("[Dahlquist2008](@cite), p. 8.",:book)=="[@Dahlquist2008], p. 8."
    @test model_words("[Dahlquist2008](@cite), p. 8.",:md)=="[Dahlquist and Björck (2008)](models.md#cite-Dahlquist2008), p. 8."
    @test model_words("[Dahlquist2008](@cite), p. 8.",:plain)=="Dahlquist and Björck (2008), p. 8."
    @test cited("Zakharov2001")=="Zakharov et al. (2001)"
    @test_throws "absent2020" cited("absent2020")
    powers=merge(m,Dict("symbols"=>[["S","Weight","L^(β/4)"],["c","Dispersion","L^α/T"],["g","Gravity","m/s²"]]))
    @test all(s->occursin(s,model_text(powers,false,:html)),["(L^β/4^)","(L^α^/T)","(m/s²)"])
    @test all(s->occursin(s,model_text(powers,false,:md)),["(L^(β/4))","(L^α/T)","(m/s²)"])
    @test symbolmath.(["v","ω_c","η̂_k","Ê_k","η₁","|∂ₓ|","G(η)"])==["\$v\$","\$ω_c\$","\$\\hat{η}_k\$","\$\\hat{E}_k\$","\$η_1\$","\$|∂_x|\$","\$G(η)\$"]
    @test occursin("\$g\$ · Gravity",model_text(powers,false,:book)) && occursin("*g* · Gravity",model_text(powers,false,:html))
    @test webmath("<mo accent=\"true\">\u0302</mo>")=="<mo accent=\"true\" stretchy=\"false\">ˆ</mo>"
    @test webmath("<msup><mi>b</mi><mo>′</mo></msup>")=="<mrow><mi>b</mi><mo lspace=\"0\" rspace=\"0\">′</mo></mrow>"
    empty!(refs)
    cd(site) do
        entry=only(JSON.parse(text("models.json")))
        @test entry["equation"]["latex"]==m["equation"]
        @test occursin(entry["equation"]["unicode"],text("models.md"))
        @test occursin(entry["equation"]["mathml"],text("models.html"))
        @test entry["web"]==base*"models.html#model-transport"
        @test entry["pdf"]==base*"manual.pdf#page=5"
        @test occursin("3.00 metres",entry["use"]) && !occursin("`",entry["use"])
        @test occursin("f(x − c t)",entry["solutions"])
        @test occursin("index.html#Demo.midpoint",text("models.html"))
        @test occursin("models.md#model-transport",text("index.md"))
        @test occursin(sentence(m["suits"]),text("index.md"))
        @test !occursin(m["suits"],text("index.md"))
        @test all(s->occursin(s,text("llms.txt")),["models.json","models.md","index.md"])
        @test all(f->occursin("**$(last(f)).**",text("models.md")),facts)
    end
end
