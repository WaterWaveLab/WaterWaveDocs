// Dr. Denys Dutykh (WaterWaveLab, https://waterwavelab.org)
#import "/WaterWaveDocs/manual.typ": *
#show: manual.with(title:"Halfway", opening:[
  Place a gauge at equal distances from two marks on a straight line.
  #drawing("interval", placement:none, caption:[The gauge lies halfway between two marks.]) <fig-interval>
], guide:[#v(8mm)#models()])

= Where does the gauge go? <gauge>

#theorem[For $a ⩽ b$ the only point between the marks at equal distances from them is $m=(a+b)/2$.] <equal>

#proof[Equating $m-a$ to $b-m$ gives $2m=a+b$. The proposed point lies in the interval since both distances are $(b-a)/2 ⩾ 0$.]

Use #name("midpoint") to find the position in metres.

#example("half")

The first interval gives a distance of #number("distance") metres to each mark.

#numbers-table("points")

#pagebreak()
= A wave at constant speed

#model("transport")

For a point travelling with the wave the chain rule gives
$ (dif)/(dif t) u(x_0+c t,t) = u_t + c u_x = 0. $
The signal keeps its value along this line. At half the travel time the point
has covered half the distance, so the gauge belongs at the midpoint.

#pagebreak()
#reference()
