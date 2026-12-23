"""IRON LEGACY / Training hall retrofit. World coordinates in Roblox studs.
Run inside the forge generator. Original shell, lights and mirrors stay in place.
"""
import math


def build_training_hall():
    frame, steel, alloy = "171C24", "36404B", "687682"
    shadow, red, white = "0B1016", "E62639", "F2F4F6"

    # Two shallow Warren trusses fastened to the existing joists. Their upper
    # chords pass beneath the lamp diffusers; the web leaves the middle open.
    for z in (-30, -42):
        for y in (10.44, 11.26):
            box("TrussChord", (0, y, z), (27.6, .15, .24), frame)
        for x in (-13.6, -6.8, 0, 6.8, 13.6):
            box("TrussHanger", (x, 11.08, z), (.13, 1.43, .17), steel)
        pitch = 27.2 / 12
        for i in range(12):
            x = (i - 5.5) * pitch
            a = math.degrees(math.atan2(.82, pitch))
            box("TrussWeb", (x, 10.85, z), (math.hypot(pitch, .82), .105, .13),
                steel, rot=(0, 0, a if i % 2 else -a), bevel=.01)
        for s in (-1, 1):
            box("TaskStrip", (s * 7.2, 10.34, z), (8.7, .056, .14), "D5E4F1", "Neon")
            box("TrussEnd", (s * 12.67, 10.44, z + .13), (2.05, .14, .026), red)

    for s in (-1, 1):
        # Suspended steel ducts, joined with clamp bands. The diffuser cap
        # stops short of the entry portal and the baffles on the back wall.
        x = s * 15
        cyl("Duct", (x, 10.98, -38.16), 18.4, 1.0, "Z", steel)
        for z in (-46, -42, -38, -34, -30):
            cyl("DuctBand", (x, 10.98, z), .115, 1.085, "Z", alloy)
            box("DuctStrap", (x, 11.53, z), (.15, .48, .13), frame)
        cyl("DuctEnd", (x, 10.98, -28.94), .08, 1.075, "Z", alloy)
        cyl("DuctMouth", (x, 10.98, -28.88), .052, .87, "Z", shadow)

        # Framed impellers mounted on the acoustic fins, clear of the sign.
        x, y = s * 12.3, 7.55
        box("AirHandler", (x, y, -47.33), (4.18, 4.18, .39), frame, bevel=.095)
        cyl("InletFlange", (x, y, -47.1), .13, 3.76, "Z", alloy)
        cyl("InletWell", (x, y, -47.01), .1, 3.53, "Z", shadow)
        for i in range(7):
            a = i * math.tau / 7
            center = (x + 1.01 * math.cos(a), y + 1.01 * math.sin(a), -46.91)
            box("FanBlade", center, (1.16, .41, .11), steel,
                rot=(0, 0, math.degrees(a) - 21), bevel=.048)
        cyl("MotorHousing", (x, y, -46.83), .26, 1.09, "Z", frame)
        cyl("HubDisc", (x, y, -46.68), .075, .54, "Z", red)
        cyl("HubBolt", (x, y, -46.63), .04, .21, "Z", alloy)
        for level in (-1, -.5, 0, .5, 1):
            length = 2 * math.sqrt(1.84 ** 2 - level ** 2)
            box("IntakeGuard", (x, y + level, -46.56), (length, .05, .05),
                frame, bevel=.008)
        for side in (-1, 1):
            box("GuardRail", (x + side * 1.22, y, -46.82), (.08, 3.03, .57), frame)

        # Athletic wayfinding above the mirrors, with a red lane-number tile.
        face = "Right" if s < 0 else "Left"
        box("ZoneFascia", (s * 16.59, 8.83, -38), (.24, 2.28, 15.4), frame)
        box("ZonePinstripe", (s * 16.45, 7.79, -38), (.045, .08, 15.36), red)
        label("ZoneWord", (s * 16.445, 8.9, -39.15), 10.4, 1.26,
              face, "FREE WEIGHTS" if s < 0 else "STRENGTH", white)
        label("ZoneCode", (s * 16.444, 8.9, -31.57), 1.63, 1.58,
              face, "A" if s < 0 else "B", white, red)

        # Entry legs sit just inside the return walls; the floor stays clear.
        x = 16.05 * s
        box("PortalColumn", (x, 6.18, -28.42), (1.23, 12.2, .82), frame)
        box("PortalGuard", (x, 1.57, -28.36), (1.32, 2.94, 1.02), steel, "DiamondPlate")
        box("PortalBand", (x, 3.1, -28.36), (1.37, .16, 1.06), red)
        box("PortalReveal", (x - .46 * s, 7.4, -27.99), (.12, 8.43, .068), red, "Neon")
        for i in range(3):
            box("ColumnSlash", (x, 4.09 + .38 * i, -27.975), (.85, .16, .07),
                white, rot=(0, 0, -s * 24))
        for y_bolt in (.47, 2.62):
            cyl("GuardBolt", (x, y_bolt, -27.83), .07, .145, "Z", alloy)

        # Platform markings printed just above the top of the rubber tiles.
        # The short interval markers stay outside the existing white lane.
        for i in range(7):
            w = .58 if i % 3 == 0 else .3
            box("Interval", (s * (5.55 + w / 2), .112, -31.5 - i * 1.5),
                (w, .02, .07), white if i % 3 == 0 else alloy, "SmoothPlastic", bevel=0)
        for i in range(3):
            box("StartSlash", (s * (3.53 + i * .42), .114, -30.8), (.23, .02, .92),
                red, "SmoothPlastic", rot=(0, -s * 24, 0), bevel=0)

    box("EntranceBeam", (0, 11.98, -28.39), (31.1, 1.18, .73), frame)
    box("EntranceReveal", (0, 11.37, -28.39), (30.95, .067, .18), red, "Neon")
    label("EntranceWord", (0, 11.98, -28), 10.95, .87, "Back", "TRAINING HALL", white)
    label("PlatformCode", (-2.4, .139, -30.8), 1.15, .92, "Top", "01", white, red)
    label("PlatformName", (.72, .139, -30.8), 4.72, .88, "Top", "BENCH PRESS", white)


build_training_hall()
