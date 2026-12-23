"""IL / PRO 20. 1 unit = 1 stud. Plate stack starts exactly at 3.0."""
def olympic():
    silver, gun, red, black = 'DFE5EA','697687','E62639','141922'
    def lathe(n,x,l,d,c):
        cyl(n,(x,3.71,-37.85),l,d,'X',c)
    lathe('Chrome',0,5.97,.15,silver)
    lathe('Centre knurl',0,.56,.158,gun)
    for side in (-1,1):
        face='Right' if side>0 else 'Left'
        def ring(n,x,l,d,c):
            lathe(n,x*side,l,d,c)
        ring('Grip zone',1.66,1.88,.159,'85919F')
        for x in (.73,1.34,1.74,2.58):
            ring('Index',x,.036,.165,silver)
        for x in (.34,2.7):
            ring('Cerakote',x,.062,.156,red)
        ring('Shoulder',2.84,.10,.28,gun)
        ring('Flange',2.94,.12,.42,silver)
        ring('Thrust race',2.936,.056,.429,black)
        ring('Load sleeve',3.69,1.39,.22,silver)
        for j in range(6):
            ring('Sleeve groove',4.12+j*.034,.013,.224,gun)
        ring('Lock lip',4.376,.04,.255,black)
        ring('Plug',4.403,.023,.217,red)
        label('Rating',(side*4.419,3.71,-37.85),.156,.105,face,'20','FFFFFF')
olympic()
