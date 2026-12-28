# Dr. Denys Dutykh (WaterWaveLab, https://waterwavelab.org)
# Run the given programs one after the other, as if each were pasted at the prompt of the same session.
import REPL
for file in ARGS
    try
        Base.include_string(REPL.softscope, Main, read(file, String), basename(file))
    catch e
        print("\f\f", sprint(showerror, e isa LoadError ? e.error : e))
        break
    end
    println("\f")
end
