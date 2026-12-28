# Dr. Denys Dutykh (WaterWaveLab, https://waterwavelab.org)
"""
Find the middle of an interval with two real endpoints.

```jldoctest
julia> using Demo

julia> midpoint(0, 1)
0.5
```
"""
module Demo
export midpoint

"""
    midpoint(a, b)

Return the point halfway between `a` and `b`.

```jldoctest
using Demo
midpoint(2, 8)

# output

5.0
```
"""
midpoint(a::Real, b::Real) = a/2 + b/2
end
