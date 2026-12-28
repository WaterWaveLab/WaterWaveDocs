# Dr. Denys Dutykh (WaterWaveLab, https://waterwavelab.org)
const symbols = Dict(zip(split("alpha beta gamma delta epsilon zeta eta theta iota kappa lambda mu nu xi pi rho sigma tau phi varphi chi psi omega Delta Gamma Lambda Omega Phi Psi partial nabla infty to times cdot pm approx leqslant geqslant neq sum int ldots cdots equiv propto ll gg in star"),
    string.(collect("αβγδεζηθικλμνξπρστϕφχψωΔΓΛΩΦΨ∂∇∞→×·±≈⩽⩾≠∑∫…⋯≡∝≪≫∈⋆"))))
const functions = split("lim sin cos tan sinh cosh tanh log ln exp min max")
const accents = Dict("hat"=>'̂',"bar"=>'̄',"tilde"=>'̃',"dot"=>'̇')
const fences = Dict("("=>(")", "(", ")"), "["=>("]", "[", "]"),
    "\\lvert"=>("\\rvert","|","|"), "\\lVert"=>("\\rVert","‖","‖"), "\\langle"=>("\\rangle","⟨","⟩"))
# Protect sums in numerators and products in denominators. Delimited terms are atoms.
function unicode(tex)
    fail(x) = error("Unsupported math '$x' in $tex. Use the subset in GUIDE.md under Unicode mathematics and Julia help.")
    grid=match(r"(?s)^\s*\\begin\{(aligned|[bp]?matrix)\}(.*?)\\end\{\1\}\s*$",tex)
    if grid!==nothing
        rows=filter(!isempty,strip.(split(strip(grid[2]),r"\\\\(?:\s*\[[^\]]*\])?")))
        isempty(rows) && fail("empty argument")
        if grid[1]=="aligned"
            # A row that opens with & continues the line above it.
            return join(((startswith(row,"&") ? "    " : "")*unicode(replace(row,r"\s*&\s*"=>" ")) for row in rows),"\n")
        end
        cells=[split(row,'&') for row in rows]
        all(r->length(r)==length(first(cells)),cells) || fail("unequal row lengths")
        return "["*join((join(unicode.(r)," ") for r in cells),"; ")*"]"
    end
    tokens=[String(m.match) for m in eachmatch(r"\\[a-zA-Z]+|\\.|."s,tex)]
    pos=1
    peek()=pos>length(tokens) ? "" : tokens[pos]
    take()=(x=peek(); pos+=1; x)
    function group(stop="")
        out=""; rank=3; atoms=0
        function arg()
            take()=="{" || fail("expected braces")
            group("}")
        end
        while peek()!=stop
            t=take()
            isempty(t) && fail("expected $stop")
            if isspace(first(t)) || t in ("\\,","\\quad")
                out=rstrip(out)*(t=="\\quad" || endswith(out,"  ") ? "  " : " ")
                continue
            end
            c=chopprefix(t,"\\")
            if t in ("\\left","\\right")
                continue
            elseif haskey(fences,t)
                stopat,left,right=fences[t]
                t=left*first(group(stopat))*right
            elseif t=="{"
                b,r=group("}")
                t=r<3 ? "($b)" : b
            elseif t in ("^","_")
                a=peek()=="{" ? arg()[1] : occursin(r"^[\pL0-9]$",peek()) ? take() : fail(t)
                digits=Dict(zip("0123456789−",t=="^" ? "⁰¹²³⁴⁵⁶⁷⁸⁹⁻" : "₀₁₂₃₄₅₆₇₈₉₋"))
                # Derivatives are written u_xx, as in the text of the pages.
                bare=length(a)==1 || t=="_" && occursin(r"^[xyzt]{2,}$",a) && !occursin(r"^[\pL\d]",peek())
                derivative=t=="_" && endswith(out,"∂") && a in ("x","t")
                out*=derivative ? (a=="x" ? "ₓ" : "ₜ") : occursin(r"^−?[0-9]+$",a) ? join(digits[i] for i in a) : t*(bare ? a : "($a)")
                continue
            elseif startswith(t,"\\")
                if c=="frac"
                    a,r=arg(); b,s=arg()
                    derivative=startswith(a,r"[d∂]") && occursin(r"^[d∂]\pL$",b)
                    t=(r<2 ? "($a)" : a)*"/"*(s<3 && !derivative ? "($b)" : b)
                    if endswith(rstrip(out),"/") || occursin(r"^[\pL\d^_(\[{]",peek()) || startswith(peek(),"\\") &&
                        !(peek() in ("\\,","\\quad","\\right","\\cdot","\\times",stop))
                        t="($t)"
                    else
                        rank=min(rank,2)
                    end
                elseif c in ("sqrt","overline","mathrm","mathcal","mathbb") || haskey(accents,c)
                    a,r=arg()
                    if c=="sqrt"
                        # One letter or one number needs no parentheses unless something is multiplied behind it.
                        bare=occursin(r"^(\pL|\d+)$",a) && !occursin(r"^[\pL\d^_({\\]",peek())
                        t=bare || r==3 && startswith(a,"(") && endswith(a,")") ? "√$a" : "√($a)"
                    elseif c=="overline"
                        t=(r<3 ? "($a)" : a)*"*"
                    elseif c=="mathrm" && occursin(r"^[a-zA-Z]+$",a)
                        t=a
                        length(a)>1 && (rank=min(rank,2))
                    elseif c=="mathcal" && a=="H" || c=="mathbb" && a=="R"
                        t=a=="H" ? "ℋ" : "ℝ"
                    elseif haskey(accents,c) && length(a)==1
                        t=Base.Unicode.normalize(a*accents[c])
                    else
                        fail(t)
                    end
                elseif c in functions
                    t=(endswith(out,r"[\pL\d)]$") ? " " : "")*c
                    occursin(r"^[\\\pL\d]",peek()) && (t*=" ")
                else
                    t=get(()->fail(t),symbols,c)
                end
            elseif t=="'"
                t="′"
            elseif !(isletter(first(t)) || isdigit(first(t)) || first(t) in "+-*/=,.<>|:!")
                fail(t)
            end
            atoms+=1
            atoms>1 && (rank=min(rank,2))
            t in ("+","-","=","<",">","±","≈","⩽","⩾","≠","≡","≪","≫","∈","∝",",") && (rank=1)
            out*=t=="-" ? "−" : t
        end
        take()
        atoms>0 || any(f->first(f)==stop,values(fences)) || fail("empty argument")
        out=replace(strip(out),"′′′"=>"‴","′′"=>"″")
        out,occursin(r"^\d+(?:\.\d+)?$",out) ? 3 : rank
    end
    first(group())
end
