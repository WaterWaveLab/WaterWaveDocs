// Dr. Denys Dutykh (WaterWaveLab, https://waterwavelab.org)
#let navy = rgb("17365d")
#let sea = rgb("0a6a78")
#let title = "LIBRARY"
#set document(title: title, author: "Dr. Denys Dutykh")
#set page(paper:"a4",margin:(x:25mm,y:23mm))
#set text(font:"Libertinus Serif",size:11pt,fill:rgb("1b2733"),lang:"en")
#set par(leading:0.57em)
#show link: set text(fill:sea)
#show heading: set text(fill:navy)
#show heading.where(level:1): set text(size:23pt)
#show heading.where(level:2): set text(size:14pt)
#v(16%)
#text(18pt, fill:sea)[WaterWaveLab]
#v(1em)
#line(length:100%,stroke:1pt+sea)
#v(1em)
#text(39pt,fill:navy)[#title]
#v(1em)
#text(18pt)[Julia library manual]
#v(1fr)
#for n in range(6) {
  let a = 2.4mm
  curve(curve.move((0mm,a*calc.sin(n*10deg))),..range(1,161).map(i => curve.line((i*1mm, a*calc.sin(i*5deg+n*10deg)))),stroke: (1.5pt-n*0.15pt)+navy.lighten(10%*n))
  v(-1mm)
}
#v(2em)
Dr. Denys Dutykh, WaterWaveLab, #link("https://waterwavelab.org")
#pagebreak()
#set page(numbering:"1",header: context {
  let chapter=query(heading.where(level:1)).filter(h=>h.location().page()<=here().page())
  text(10pt, fill:navy)[#title #h(1fr) #if chapter.len()>0 {chapter.last().body}]
  line(length:100%,stroke:0.5pt+sea)
})
#outline(depth:2,indent:auto)
#set heading(numbering:"1.1")
#show heading.where(level:2): set heading(numbering:none)
#show heading.where(level:3): set heading(numbering:none)
#show heading.where(level:3): set text(size:12pt)
#set math.equation(numbering:"(1)")
#show raw: set text(size:8.9pt)
#show raw.where(block:true): it => block(width:100%, fill:rgb("f1f5f6"), inset:7pt, radius:2pt, {
  set text(size:8.5pt)
  for (i,s) in it.text.split("\n").enumerate() {
    if i>0 {linebreak()}
    let chars=s.clusters()
    for j in range(0,chars.len(),step:84) {
      if j>0 {linebreak()}
      raw(chars.slice(j, calc.min(j+84,chars.len())).join())
    }
  }
})
#show table: it => {
  set text(size:9.6pt)
  // A long name breaks before a capital. An empty box leaves nothing in a copied name.
  show regex("([a-z(])([A-Z][a-z])"): m => m.text.slice(0,1) + box() + m.text.slice(1)
  it
}
#set table(stroke:(x:none,y:0.4pt+rgb("cdd7da")),inset:(x:6pt,y:3pt))
#show figure.caption: set text(size:10pt)
#show quote: it => block(stroke:(left:1.5pt+sea),inset:(left:10pt),it.body)
