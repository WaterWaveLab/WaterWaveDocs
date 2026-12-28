// Dr. Denys Dutykh (WaterWaveLab, https://waterwavelab.org)
#pagebreak()
= Index of functions and names
#columns(2,gutter:10mm,context {
  let entries=query(heading.where(level:3)).filter(h=>h.body.has("text") and h.body.func()==raw)
  for entry in entries.sorted(key:h=>lower(h.body.text)) {
    let loc=entry.location()
    link(loc)[#entry.body #h(1fr) #counter(page).at(loc).first()]
    parbreak()
  }
})
