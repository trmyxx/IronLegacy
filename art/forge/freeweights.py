"""Two stepped, paired dumbbell racks. Dimensions are in Studio studs, +Z faces the aisle."""


def freeweight_rack(bank, center_x, first_kg):
    graphite, steel, alloy = "171C24", "394451", "B9C7D3"
    rubber, red, ivory = "10141B", "E62639", "F2F4F6"
    rear = -44.79
    root = "DB" + bank

    # Full-depth feet, end frames and replaceable pads under the steel shoes.
    for side in (-1, 1):
        x = center_x + side * 2.66
        box(root + "Isolator", (x, .16, -44), (.34, .12, 2.06), rubber, "SmoothPlastic")
        box(root + "Foot", (x, .31, -44), (.30, .18, 2.02), steel)
        box(root + "Upright", (x, 1.84, rear), (.23, 2.94, .28), graphite)
        box(root + "Brace", (x, 1.17, -44.11), (.18, .18, 2.06), steel, rot=(51, 0, 0))
        cyl(root + "Pivot", (x + side * .127, 1.95, rear + .06), .044, .135, "X", alloy)

    box(root + "Header", (center_x, 3.17, rear), (5.61, .44, .29), graphite)
    box(root + "HeaderKey", (center_x - 2.62, 3.17, rear + .15), (.14, .33, .026), red)
    label(root + "Title", (center_x, 3.17, rear + .151), 4.9, .255, "Back",
          f"IRON LEGACY     /     {bank}      {first_kg:02d} - {first_kg + 15} KG", ivory)

    # Four bells per shelf, in pairs. Upper row sits further back for hand clearance.
    for level, top, z in ((0, 2.035, -44.18), (1, .845, -43.82)):
        box(root + "Deck", (center_x, top - .105, z), (5.64, .15, 1.67), steel)
        box(root + "Liner", (center_x, top - .015, z), (5.53, .03, 1.61), rubber, "SmoothPlastic")
        box(root + "FrontLip", (center_x, top - .025, z + .817), (5.66, .235, .056), graphite)
        box(root + "SafetyLine", (center_x, top + .055, z + .848), (5.52, .038, .016), red)
        box(root + "BackLip", (center_x, top + .05, z - .809), (5.58, .14, .048), graphite)
        for offset in (-1.24, 0, 1.24):
            box(root + "Stop", (center_x + offset, top + .05, z), (.075, .10, 1.31), steel)

        for slot in range(4):
            kg = first_kg + 10 * level + 5 * (slot // 2)
            x = center_x + (slot - 1.5) * 1.24
            dia = .66 + kg * .007
            y = top + dia / 2
            length = .22 + kg * .003
            stem = f"{root}_{kg}kg_{slot}_"
            cyl(stem + "Grip", (x, y, z), .84, .137, "Z", alloy)
            for side in (-1, 1):
                cyl(stem + "Head", (x, y, z + side * (.4 + length / 2)),
                    length, dia, "Z", graphite, "SmoothPlastic")
            face = z + .4 + length
            cyl(stem + "Ring", (x, y, face + .009), .024, dia * .757, "Z", red)
            cyl(stem + "Cap", (x, y, face + .024), .022, dia * .658, "Z", rubber, "SmoothPlastic")
            label(stem + "KG", (x, y, face + .042), dia * .46, dia * .30,
                  "Back", str(kg), ivory)


freeweight_rack("01", -12, 5)
freeweight_rack("02", 12, 25)
