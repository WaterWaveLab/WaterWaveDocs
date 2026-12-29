// Dr. Denys Dutykh (WaterWaveLab, https://waterwavelab.org)
#let data = json("/shared.json")
#let navy = rgb("17365d")
#let sea = rgb("0a6a78")
// A number keeps its power of ten on the same line.
#let number(key) = data.numbers.at(key).replace(" × ","\u{a0}×\u{a0}")
#let example(key) = {
  let (code, answer) = data.examples.at(key)
  let lines = code.split("\n").len() + answer.split("\n").len()
  block(breakable: lines > 36)[#raw(code, block:true, lang:"julia")#text(fill:sea,raw(answer,block:true))]
}
// Columns of numbers stand to the right. A compact table is smaller, and a method name in its
// heading may break between two words.
#let numbers-table(key,compact:false) = {
  let (head,..rows) = data.tables.at(key)
  let numeric(s) = s.match(regex("^[−–]?[\d.,]*( × 10)?[⁻⁰¹²³⁴⁵⁶⁷⁸⁹]*$")) != none
  let side(j) = if rows.all(r=>numeric(r.at(j))) {right} else {left}
  set text(size:9pt) if compact
  set table(inset:(x:4pt,y:4pt)) if compact
  set par(justify:false)
  if compact {
    // A long name breaks before a capital. An empty box leaves nothing in a copied name.
    head = head.map(h=>{
      show regex("([a-z(])([A-Z][a-z])"): m=>m.text.slice(0,1)+box()+m.text.slice(1)
      h
    })
  }
  // A table of up to 24 rows stays on one page.
  block(breakable:rows.len()>24,table(columns:head.len(),align:range(head.len()).map(side),
    table.header(..head.map(strong)),..rows.flatten()))
}
#let atom(s) = if s.clusters().len() == 1 { eval(s, mode:"math") } else if s.match(regex("^[0-9]+$")) != none { s } else { math.italic(s) }
#let symbol-of(text) = {
  let (base,..lower) = text.split("_")
  // A name of several letters, such as Ur for the number of Ursell, stands upright.
  let b = if base.clusters().len() > 1 { math.upright(base) } else { atom(base) }
  if lower.len() == 0 { $#b$ } else { $#math.attach(b,b:lower.map(atom).join("_"))$ }
}
// A long list of symbols stands in two halves, side by side.
#let notation(key:"waves") = {
  let (head,..rows) = data.tables.at(key)
  let part(rows) = table(columns:(auto,1fr,auto),align:left,inset:(x:5pt,y:4pt),
    table.header(..head.map(strong)),
    ..rows.map(((mark,meaning,unit))=>(symbol-of(mark),meaning,unit)).flatten())
  if rows.len() <= 12 { return part(rows) }
  let half = calc.ceil(rows.len()/2)
  set text(size:9.5pt)
  set par(justify:false)
  block(breakable:false,grid(columns:(1fr,1fr),gutter:6mm,part(rows.slice(0,half)),part(rows.slice(half))))
}
#let model(key) = {
  let file = "/models/" + key + ".typ"
  assert(key in data.at("models",default:()), message:"Supply model " + key + " in docs/models.json.")
  include file
}
#let models() = context {
  assert(data.models.len()>0, message:"Supply docs/models.json before calling models().")
  for key in data.models {
    assert(query(label("model-"+key)).len()==1, message:"Include model "+key+" exactly once in the book.")
  }
  include "/list.typ"
}
#let drawing(key,caption:none,width:90%,placement:auto) = figure(image("/figures/"+key+".svg",width:width),caption:caption,placement:placement)
#let animation(key,caption:none,width:98%,placement:auto) = figure(image("/figures/"+key+".svg",width:width),caption:caption,placement:placement)
#let name(key) = {
  assert(data.api.any(e=>e.first()==key),message:"Unknown public name "+key)
  link(label("api-"+key),raw(key))
}
#let reference() = {
  let several = data.api.any(e=>e.at(1) != data.api.first().at(1))
  let last-page = none
  let last-group = none
  for (key,page,group,summary,call) in data.api {
    if several and page != last-page {
      heading(level:2,page)
      last-page = page
      last-group = none
    }
    if group != last-group and group != "" {
      heading(level:3,numbering:none,outlined:false,group)
      last-group = group
    }
    // The call stands on its own line, so that its options can be read, and one sentence says what it gives.
    block(width:100%,breakable:false,spacing:11pt)[
      #set par(spacing:6pt,justify:false)
      #metadata(key)#label("api-"+key)#par(justify:false,text(fill:navy,raw(if call == "" {key} else {call})))
      // A name inside the sentence keeps its code letters.
      #pad(left:6mm,{for (i,part) in summary.split("`").enumerate() {if calc.odd(i) {raw(part)} else {part}}})
    ]
  }
}
#let section(loc) = counter(heading).at(loc).first()
#let serial(n) = context numbering("1.1",section(here()),n)
#let eqnum(n) = context numbering("(1.1)",section(here()),n)
#let statement(title,body) = figure(body,kind:"statement",supplement:title,numbering:serial)
#let theorem = statement.with("Theorem")
#let definition = statement.with("Definition")
// The square stays on the line of the last word.
#let proof(body) = block(width:100%,breakable:true)[#emph[Proof.] #body#h(1fr)#sym.wj#sym.space.nobreak□]
#let lemma = statement.with("Lemma")
#let proposition = statement.with("Proposition")
#let remark = statement.with("Remark")
#let destination(it) = {
  let loc=it.location()
  let kind=it.func()
  if kind==heading and it.numbering!=none {"Section "+numbering("1.1",..counter(heading).at(loc))}
    else if kind==math.equation {"Equation "+numbering("(1.1)",section(loc),..counter(math.equation).at(loc))}
    else if kind==figure and it.kind=="statement" {it.supplement.text+" "+numbering("1.1",section(loc),..it.counter.at(loc))}
    else if kind==figure {(if it.kind==table {"Table "} else {"Figure "})+str(it.counter.at(loc).first())}
    else {str(it.label)}
}
#let manual(title:none,subtitle:none,opening:none,verso:none,guide:none,body) = {
  let project=data.project
  let author=project.at("authors",default:()).map(a=>a.split("<").first().trim()).join(", ")
  let official=project.name+".jl"
  let cover-subtitle=if subtitle!=none {subtitle} else if title!=none and title!=official and title!=project.name {title} else {none}
  let doc-title=if cover-subtitle!=none {official+": "+cover-subtitle} else {official}
  set document(title:doc-title,author:author)
  set page(paper:"a4",margin:(x:26mm,y:25mm))
  set text(font:"Libertinus Serif",size:11pt,fill:rgb("1b2733"),lang:"en")
  set par(leading:0.58em,justify:true)
  show link: set text(fill:sea)
  // Keep a short DOI together, including its last check character.
  show link: it => context {
    if type(it.dest) == str and it.dest.starts-with("https://doi.org/") and measure(it.body).width < 145mm {
      box(it)
    } else { it }
  }
  show bibliography: set par(justify:false)
  show heading: set text(fill:navy)
  show heading.where(level:1): set text(size:22pt)
  show heading.where(level:2): set text(size:15pt)
  show heading.where(level:3): set text(size:12pt)
  // Inside a line of text a fraction is written with a slash, and no line ends after a slash.
  show math.equation.where(block:false): set math.frac(style:"horizontal")
  show math.frac.where(style:"horizontal"): it => math.attach(it,t:[])
  show math.equation.where(block:false): it => { show "/": s => math.class("normal",s); it }
  set raw(theme:"code.tmTheme")
  // The exponent of a power of ten in the data gets the size that a formula gives it.
  show regex("10[⁻⁰¹²³⁴⁵⁶⁷⁸⁹]+"): it => [10#super(typographic:false,it.text.slice(2).clusters().map(c=>
    "0123456789−".clusters().at("⁰¹²³⁴⁵⁶⁷⁸⁹⁻".clusters().position(u=>u==c))).join())]
  show raw: set text(size:9pt)
  show raw.where(block:true): it => block(width:100%,fill:rgb("f1f5f6"),inset:8pt,it)
  set table(stroke:(x:none,y:0.4pt+rgb("cdd7da")),inset:(x:9pt,y:4pt))
  // Tables move to the top or the foot of a page as the drawings do, and the text fills the rest.
  show figure.where(kind:table): set figure(placement:auto)
  show figure.caption: set text(size:10pt)
  show figure.caption: set par(justify:false)
  v(4mm)
  text(size:14pt,fill:sea)[WaterWaveLab #h(1fr) Version #project.version · Built #data.built]
  line(length:100%,stroke:1pt+sea)
  v(4mm)
  text(size:32pt,fill:navy,official)
  if cover-subtitle!=none {
    v(1.5mm)
    text(size:17pt,fill:sea,style:"italic",cover-subtitle)
  }
  v(3mm)
  text(size:13pt,author)
  v(5mm)
  opening
  if data.licence!=none or verso!=none {pagebreak()}
  verso
  v(1fr)
  [
    #set text(size:10pt)
    #if data.licence==none [
      This book describes a private development version of #project.name.
      No public licence has been selected.
    ] else [
    This book describes version #project.version of the library #project.name. If the library serves your research, please cite it as

    #author, #emph(project.name+".jl"), version #project.version, WaterWaveLab, #data.built.slice(0,4).

    The library is free software under the #data.licence licence. Its home is #link("https://waterwavelab.org")[waterwavelab.org].
    ]
  ]
  pagebreak()
  set page(numbering:"1",header:context {
    let chapters=query(heading.where(level:1)).filter(h=>h.location().page()<=here().page())
    text(10pt,fill:navy)[#project.name #h(1fr) #if chapters.len()>0 {chapters.last().body}]
    line(length:100%,stroke:0.5pt+sea)
  })
  outline(depth:2,indent:auto)
  guide
  pagebreak()
  set heading(numbering:"1.1")
  let statements=figure.where(kind:"statement")
  show heading.where(level:1): it => {
    counter(math.equation).update(0)
    counter(statements).update(0)
    it
  }
  show statements: it => block(width:100%,breakable:true)[#set align(left)
    #text(weight:"semibold",fill:navy)[#it.supplement #context it.counter.display(serial).] #it.body
  ]
  set math.equation(numbering:eqnum)
  show math.equation.where(block:true): it => {
    if it.has("label") or it.numbering==none {it} else {
      counter(math.equation).update(n=>n - 1)
      math.equation(block:true,numbering:none,it.body)
    }
  }
  show ref: it => {
    let target=it.element
    if target!=none and it.form=="normal" and (target.func()==math.equation or
        (target.func()==figure and target.kind=="statement")) {
      link(it.target,destination(target))
    } else if target!=none {text(fill:sea,it)} else {it}
  }
  body
  context {
    let entries=query(selector(heading).or(math.equation,figure,metadata)).filter(i=>i.has("label"))
    // A figure may float to another page than its place in the text. Its caption travels with it.
    let captions=query(figure.caption)
    let page-of(it)={
      let own=if it.func()==figure and it.at("caption",default:none)!=none {captions.find(c=>c.body==it.caption.body)}
      (if own==none {it} else {own}).location().page()
    }
    [#metadata(entries.map(it=>{
      (str(it.label),destination(it),page-of(it))
    })) <wwd-index>]
  }
}
