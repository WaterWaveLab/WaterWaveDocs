# Dr. Denys Dutykh (WaterWaveLab, https://waterwavelab.org)
using Test

@testset "Journal identifiers in a Markdown link" begin
    for doi in ("10.1016/s0167-2789(01)00194-4", "10.1017/S002211206700045X")
        @test valid_doi(doi)
        html = pandoc("[doi:$doi](https://doi.org/$doi)", "html5")
        @test occursin("href=\"https://doi.org/$doi\"", html)
    end
    for doi in ("10.1016/a(b", "10.1016/a)b", "10.1016/a)(b", "10.1016/a b",
                "10.1016/a<", "10.1016/", "101016/a")
        @test !valid_doi(doi)
    end
end

@testset "Articles and a book" begin
    cp(joinpath(@__DIR__,"refs.bib"),joinpath(root,"refs.bib"))
    append!(refs,["Benjamin1967a","Zakharov2001","Dahlquist2008"])
    cd(site) do
        md=bibliography(:md)
        html=pandoc(bibliography(:html),"html5")
        @test occursin("Society for Industrial and Applied Mathematics",md)
        @test occursin("Journal of Fluid Mechanics",md)
        @test occursin("*Journal of Fluid Mechanics* 27(3), 417–430.",md)
        @test occursin("152–153, 573–619.",md)
        @test occursin("27(3), 417–430.",html)
        @test occursin("152–153, 573–619.",html)
        @test occursin("Part 1. Theory.",md)
        @test occursin("Part 1. Theory.",html)
        for doi in ("10.1017/S002211206700045X","10.1016/s0167-2789(01)00194-4","10.1137/1.9780898717785")
            @test occursin("](https://doi.org/$doi)",md)
            @test occursin("href=\"https://doi.org/$doi\"",html)
        end
    end
end
