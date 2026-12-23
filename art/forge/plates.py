"""Reference stack at 40 kg. Right-hand trim becomes the runtime template."""
for s in (1,-1):
    face='Right' if s==1 else 'Left'
    def disc(n,d,l,r,c,mat='Metal'):
        cyl(n,(s*(3.15+d),3.71,-37.85),l,r,'X',c,mat)
    disc('Core',-.075,.15,1.95,'1CAD70','SmoothPlastic')
    disc('Rim',.006,.032,1.82,'10232A','SmoothPlastic')
    disc('Enamel',.024,.026,1.74,'1CAD70','SmoothPlastic')
    disc('Fluting',.039,.020,1.30,'121A20','SmoothPlastic')
    disc('Dish',.052,.021,1.23,'1CAD70','SmoothPlastic')
    disc('Insert',.068,.037,.81,'1D242C')
    disc('Boss',.092,.055,.64,'B6BFC7')
    disc('Collar',.169,.22,.46,'181D25')
    disc('Lock',.220,.084,.472,'E62639')
    disc('Washer',.286,.031,.35,'C0CBD4')
    box('Lever',(s*3.32,3.96,-37.85),(.167,.101,.32),'2D353F',rot=(14,0,0))
    for n,dy,dz,w,h,t in [('Wordmark',.749,0,.86,.14,'IRON LEGACY'),('Unit',-.75,0,.41,.14,'KG'),
                         ('Mass',0,.518,.22,.192,'10'),('Mass',0,-.518,.22,.192,'10')]:
        label(n,(s*3.223,3.71+dy,-37.85+dz),w,h,face,t,'F9FCFF')
