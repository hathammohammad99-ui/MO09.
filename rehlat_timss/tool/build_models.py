"""يبني مجسمات المختبر والأسئلة (glb) ويكتب assets/models/models.json بأرقام الأجزاء ومعلوماتها.

التشغيل:  python3 -I tool/build_models.py
"""
import json
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import numpy as np  # noqa: E402
from glb import (Material as M, Scene, T, S, R, chain, sphere, lathe, cylinder, torus, box,  # noqa: E402
                 flat_faces, rounded_box, tube, merge)

OUT = Path(__file__).resolve().parent.parent / "assets" / "models"
OUT.mkdir(parents=True, exist_ok=True)
CATALOG = {}


def part(n, name, info, pos, normal=(0, 1, 0)):
    return {"n": n, "name": name, "info": info, "pos": list(pos), "normal": list(normal)}


def ell(rx, ry, rz, x=0, y=0, z=0, seg=28, rings=16):
    return sphere(1.0, seg, rings).apply(chain(T(x, y, z), S(rx, ry, rz)))


def ellr(rx, ry, rz, x, y, z, deg, axis=(0, 0, 1), seg=28, rings=16):
    """مجسم ناقص مائل حول مركزه ثم منقول إلى مكانه."""
    return sphere(1.0, seg, rings).apply(chain(T(x, y, z), R(axis, deg), S(rx, ry, rz)))


def register(key, title, exam_mode, parts, orbit, scene, scale="1 1 1", fov="30deg"):
    scene.save(OUT / f"{key}.glb")
    orbit = " ".join(orbit.split()[:2] + ["auto"])
    CATALOG[key] = {"title": title, "exam_hotspots": exam_mode, "parts": parts, "orbit": orbit, "fov": fov}


# ============================================================
# المكعبات والمجسمات الهندسية
# ============================================================
def cubes_prism():
    sc = Scene()
    mats = [M("#4F8EF7", 0.5), M("#FFC857", 0.5)]
    items = {0: [], 1: []}
    for yy in range(2):
        for xx in range(4):
            for zz in range(3):
                items[yy].append((box(0.9, 0.9, 0.9).apply(T(xx - 1.5, yy * 1.0 + 0.45, zz - 1.0)), mats[yy]))
    for yy in range(2):
        sc.add(f"layer{yy}", items[yy])
    register("cubes_prism", "منشور من مكعبات", "none", [], "35deg 65deg 8m", sc)


def cubes_steps():
    sc = Scene()
    m = [M("#EF476F", 0.5), M("#06D6A0", 0.5), M("#118AB2", 0.5)]
    for col, height in enumerate((3, 2, 1)):
        items = []
        for h in range(height):
            for zz in range(2):
                items.append((box(0.9, 0.9, 0.9).apply(T(col - 1.0, h + 0.45, zz - 0.5)), m[col]))
        sc.add(f"col{col}", items)
    register("cubes_steps", "درج من مكعبات", "none", [], "40deg 65deg 8m", sc)


def square_pyramid():
    h = 2.0
    a, b, c, d = (-1, 0, -1), (1, 0, -1), (1, 0, 1), (-1, 0, 1)
    apex = (0, h, 0)
    cols = ["#9AA5B1", "#4F8EF7", "#FFC857", "#EF476F", "#06D6A0"]
    faces = [[a, b, c, d], [a, b, apex], [b, c, apex], [c, d, apex], [d, a, apex]]
    sc = Scene()
    for i, f in enumerate(faces):
        sc.add(f"face{i}", [(flat_faces([f], center=(0, h / 3, 0)).apply(T(0, -h / 3, 0)), M(cols[i], 0.5))])
    register("square_pyramid", "هرم رباعي", "none", [], "35deg 65deg 9m", sc)


def triangular_prism():
    L = 2.4
    t0 = [(-1.0, 0, -0.6), (1.0, 0, -0.6), (0, 1.6, -0.6)]
    t1 = [(x, y, L - 0.6) for x, y, _ in t0]
    cols = ["#06D6A0", "#06D6A0", "#4F8EF7", "#FFC857", "#EF476F"]
    faces = [t0, t1, [t0[0], t0[1], t1[1], t1[0]], [t0[1], t0[2], t1[2], t1[1]], [t0[2], t0[0], t1[0], t1[2]]]
    sc = Scene()
    for i, f in enumerate(faces):
        sc.add(f"face{i}", [(flat_faces([f], center=(0, 0.55, L / 2 - 0.6)).apply(T(0, -0.55, -L / 2 + 0.6)),
                             M(cols[i], 0.5))])
    register("triangular_prism", "منشور ثلاثي", "none", [], "35deg 65deg 9m", sc)


def cylinder_model():
    sc = Scene()
    sc.add("body", [(cylinder(0.6, 0.6, 2.0, 64).apply(T(0, 1.0, 0)), M("#4F8EF7", 0.4, 0.1))])
    register("cylinder", "أسطوانة", "none", [], "35deg 65deg 8m", sc)


# ============================================================
# المجموعة الشمسية
# ============================================================
def solar_system():
    sc = Scene()
    sc.add("sun", [(sphere(0.6, 40, 24), M("#FFB703", 0.4, emissive="#FF8800"))])
    data = [
        ("mercury", "عطارد", 1.0, 0.08, "#9C9C9C", 20,
         "أقرب الكواكب إلى الشمس وأصغرها، يكمل دورة حول الشمس في حوالي 88 يوما."),
        ("venus", "الزهرة", 1.4, 0.13, "#E8C07A", 100,
         "أسخن الكواكب، حرارة سطحها حوالي 465 درجة سلسيوس بسبب غلافها الجوي الكثيف من ثاني أكسيد الكربون."),
        ("earth", "الأرض", 1.85, 0.14, "#2F80ED", 200,
         "الكوكب الوحيد المعروف الذي توجد فيه حياة، وفيه ماء سائل على سطحه، وتدور حول الشمس في حوالي 365 يوما."),
        ("mars", "المريخ", 2.3, 0.1, "#D1495B", 300,
         "الكوكب الأحمر بسبب أكسيد الحديد في تربته، وله قمران صغيران هما فوبوس وديموس."),
        ("jupiter", "المشتري", 3.2, 0.36, "#D9A066", 60,
         "أكبر الكواكب، وهو كوكب غازي، وفيه البقعة الحمراء العظيمة وهي عاصفة هائلة."),
        ("saturn", "زحل", 4.2, 0.3, "#E9D8A6", 150,
         "كوكب غازي تحيط به حلقات واسعة من الجليد والصخور."),
        ("uranus", "أورانوس", 5.1, 0.2, "#7FD1D6", 250,
         "كوكب جليدي لونه أزرق مخضر، يدور على جانبه تقريبا لأن محوره مائل كثيرا."),
        ("neptune", "نبتون", 5.9, 0.19, "#3A5BD9", 330,
         "أبعد الكواكب عن الشمس، لونه أزرق، وفيه رياح هي الأسرع بين الكواكب."),
    ]
    parts = [part(0, "الشمس", "نجم، هي مصدر الضوء والحرارة للمجموعة الشمسية، وتحتوي على معظم كتلتها.",
                  (0, 0.75, 0))]
    ring_mat = M("#6B7280", 0.9, alpha=0.5)
    for i, (key, name, dist, r, color, ang, info) in enumerate(data, start=1):
        a = math.radians(ang)
        x, z = dist * math.cos(a), dist * math.sin(a)
        items = [(sphere(r, 32, 18).apply(T(x, 0, z)), M(color, 0.6))]
        if key == "saturn":
            items.append((torus(0.5, 0.045, 48, 10).apply(chain(T(x, 0, z), S(1, 0.15, 1), R((1, 0, 0), 22))),
                          M("#CDB68A", 0.7)))
        sc.add(key, items)
        sc.add(f"orbit_{key}", [(torus(dist, 0.004, 96, 6), ring_mat)])
        parts.append(part(i, name, info, (x, r + 0.12, z)))
    register("solar_system", "المجموعة الشمسية", "none", parts, "0deg 55deg 17m", sc, fov="35deg")


# ============================================================
# البركان
# ============================================================
def volcano():
    sc = Scene()
    rb, rt, hc = 2.2, 0.25, 1.6
    half = (math.pi, 2 * math.pi)
    rock = M("#7A5A44", 0.9)
    sc.add("cone", [(lathe([(rb, 0), (rt, hc)], 64, *half), rock),
                    (lathe([(rt, hc), (0.18, hc - 0.1), (0.0, hc - 0.12)], 24, *half), M("#2B2B2B", 0.9))])
    sc.add("ground", [(lathe([(0, -0.7), (2.8, -0.7), (2.8, 0)], 64, *half), M("#5C4331", 0.95)),
                      (lathe([(rb, 0.001), (2.8, 0.001)], 64, *half), M("#5E9C4A", 0.9))])

    def rad(y):
        return rb - (rb - rt) * y / hc

    bands = [(0.0, 0.5, "#8C6A50"), (0.5, 1.0, "#6F523E"), (1.0, hc, "#8C6A50")]
    cut = []
    for y0, y1, col in bands:
        poly = [(-rad(y0), y0, 0), (rad(y0), y0, 0), (rad(y1), y1, 0), (-rad(y1), y1, 0)]
        cut.append((flat_faces([poly], center=(0, y0, -1)), M(col, 0.9)))
    cut.append((flat_faces([[(-2.8, -0.7, 0), (2.8, -0.7, 0), (2.8, 0, 0), (-2.8, 0, 0)]], center=(0, -0.3, -1)),
                M("#4A372A", 0.95)))
    sc.add("layers", cut)

    magma = M("#F25C05", 0.35, emissive="#FF4500")
    sc.add("conduit", [(cylinder(0.12, 0.12, 2.1, 28).apply(T(0, 0.55, 0)), magma)])
    sc.add("chamber", [(ell(0.95, 0.45, 0.22, 0, -0.38, 0), M("#E8420C", 0.35, emissive="#FF3300"))])

    th0 = 1.92 * math.pi
    pts, rads = [], []
    for i in range(9):
        t = i / 8
        y = hc - 0.05 - t * 1.15
        r = rad(y) + 0.03
        th = th0 + 0.05 * math.sin(6 * t)
        pts.append((r * math.cos(th), y, r * math.sin(th)))
        rads.append(0.045 + 0.075 * math.sin(math.pi * min(t * 1.2, 1)) + 0.02)
    sc.add("lava", [(tube(pts, rads, 14), M("#FF6A00", 0.3, emissive="#FF5500"))])
    mid = pts[4]
    ash = M("#767680", 0.95, alpha=0.92)
    sc.add("ash", [(ell(0.38, 0.3, 0.3, 0.0, 2.15, -0.05), ash), (ell(0.32, 0.26, 0.28, -0.38, 2.45, 0.0), ash),
                   (ell(0.34, 0.27, 0.3, 0.4, 2.5, 0.0), ash), (ell(0.42, 0.32, 0.34, 0.0, 2.85, 0.0), ash)])

    parts = [
        part(1, "فوهة البركان", "فتحة في قمة البركان تخرج منها الحمم والغازات والرماد أثناء الثوران.", (0.0, 1.65, 0.05)),
        part(2, "المدخنة", "قناة تصعد فيها الصهارة من غرفة الصهارة إلى الفوهة.", (0.0, 0.85, 0.14)),
        part(3, "غرفة الصهارة", "مكان تحت سطح الأرض تتجمع فيه الصخور المنصهرة، ويسمى هذا المنصهر صهارة.",
             (0.0, -0.38, 0.24)),
        part(4, "سحابة الرماد", "غازات وقطع صغيرة من الصخور تندفع إلى الجو أثناء الثوران.", (0.0, 3.2, 0.1)),
        part(5, "اللابة (الحمم البركانية)",
             "الصهارة بعد خروجها إلى سطح الأرض، وعندما تبرد تتصلب وتكون صخورا نارية.",
             (mid[0], mid[1], mid[2]), (math.cos(th0), 0.5, math.sin(th0))),
        part(6, "طبقات الصخور", "طبقات من اللابة والرماد المتصلب تتراكم فوق بعضها بعد ثورانات متتالية فتبني المخروط.",
             (-1.0, 0.25, 0.02), (0, 0, 1)),
    ]
    register("volcano", "البركان", "numbers", parts, "50deg 72deg 11m", sc)


# ============================================================
# الدارة الكهربائية
# ============================================================
def circuit():
    sc = Scene()
    sc.add("board", [(box(3.6, 0.1, 2.2).apply(T(0, -0.05, 0)), M("#2F6B3A", 0.8))])
    red, black, metal = M("#D62828", 0.4), M("#222831", 0.5), M("#B8BCC4", 0.25, 0.9)
    bat = [(cylinder(0.17, 0.17, 0.6, 36).apply(chain(T(0, 0.19, -0.8), R((0, 0, 1), -90))), black),
           (cylinder(0.175, 0.175, 0.12, 36).apply(chain(T(0.2, 0.19, -0.8), R((0, 0, 1), -90))), red),
           (cylinder(0.06, 0.06, 0.1, 20).apply(chain(T(0.35, 0.19, -0.8), R((0, 0, 1), -90))), metal),
           (cylinder(0.12, 0.12, 0.05, 20).apply(chain(T(-0.3, 0.19, -0.8), R((0, 0, 1), -90))), metal)]
    sc.add("battery", bat)
    sw = [(box(0.7, 0.08, 0.3).apply(T(0, 0.04, 0.8)), black),
          (cylinder(0.04, 0.04, 0.18, 16).apply(T(-0.2, 0.16, 0.8)), metal),
          (cylinder(0.04, 0.04, 0.18, 16).apply(T(0.2, 0.16, 0.8)), metal),
          (box(0.46, 0.025, 0.07).apply(T(0, 0.27, 0.8)), M("#B87333", 0.3, 0.9))]
    sc.add("switch", sw)
    glass = M("#FFE88A", 0.1, alpha=0.6, emissive="#FFD84D")
    bulb = [(cylinder(0.13, 0.13, 0.2, 24).apply(T(1.4, 0.1, 0)), metal),
            (ell(0.24, 0.26, 0.24, 1.4, 0.42, 0), glass),
            (tube([(1.37, 0.22, 0), (1.37, 0.36, 0), (1.43, 0.36, 0), (1.43, 0.22, 0)], 0.01, 8), M("#FFF4C2", 0.2,
                                                                                               emissive="#FFFFFF"))]
    sc.add("bulb", bulb)
    w_red, w_blk = M("#C1121F", 0.5), M("#3A3A40", 0.5)
    wires = [
        (tube([(0.36, 0.19, -0.8), (1.4, 0.19, -0.8), (1.4, 0.19, -0.2), (1.4, 0.1, -0.12)], 0.03, 12), w_red),
        (tube([(1.4, 0.1, 0.12), (1.4, 0.19, 0.2), (1.4, 0.19, 0.8), (0.2, 0.19, 0.8), (0.2, 0.22, 0.8)], 0.03, 12),
         w_red),
        (tube([(-0.2, 0.22, 0.8), (-0.2, 0.19, 0.8), (-1.5, 0.19, 0.8), (-1.5, 0.19, -0.8), (-0.36, 0.19, -0.8)],
              0.03, 12), w_blk),
    ]
    sc.add("wires", wires)
    parts = [
        part(1, "البطارية", "مصدر الطاقة الكهربائية، تدفع التيار في الدارة، ولها قطب موجب وقطب سالب.", (0.0, 0.5, -0.8)),
        part(2, "المفتاح", "عند إغلاقه تكتمل الدارة ويمر التيار، وعند فتحه تنقطع الدارة ويتوقف التيار.", (0.0, 0.42, 0.8)),
        part(3, "المصباح", "تتحول فيه الطاقة الكهربائية إلى ضوء وحرارة، ويضيء عندما يمر فيه تيار كهربائي.",
             (1.4, 0.78, 0.0)),
        part(4, "الأسلاك", "فلز موصل، غالبا النحاس، ينقل التيار بين عناصر الدارة، ويغلف بمادة عازلة.",
             (-1.5, 0.3, 0.0), (-1, 0, 0)),
    ]
    register("circuit", "الدارة الكهربائية", "numbers", parts, "30deg 55deg 9m", sc)


# ============================================================
# الخلايا
# ============================================================
def plant_cell():
    sc = Scene()
    sc.add("wall", [(rounded_box(3.2, 2.1, 2.1, 6), M("#5FB24F", 0.5, alpha=0.28))])
    sc.add("membrane", [(rounded_box(2.96, 1.86, 1.86, 6), M("#B5E8C9", 0.4, alpha=0.2))])
    sc.add("vacuole", [(ell(1.0, 0.62, 0.6, 0.55, 0.0, -0.1, 36, 20), M("#7EC8E3", 0.2, alpha=0.65))])
    sc.add("nucleus", [(ell(0.4, 0.4, 0.4, -0.75, 0.15, 0.15), M("#8E6BBF", 0.5)),
                       (ell(0.13, 0.13, 0.13, -0.68, 0.18, 0.46), M("#5B3E8C", 0.5))])
    green = M("#2E8B57", 0.5)
    chl = [(-0.2, -0.7, 0.45), (0.9, -0.72, 0.4), (1.1, 0.7, 0.5), (-0.1, 0.78, 0.35), (0.3, 0.1, 0.72),
           (-1.15, -0.55, -0.35)]
    sc.add("chloroplast", [(ellr(0.22, 0.11, 0.11, x, y, z, 20 * i), green)
                           for i, (x, y, z) in enumerate(chl)])
    orange = M("#F28C28", 0.5)
    mit = [(-1.1, -0.35, 0.5), (1.15, -0.1, 0.65), (-1.2, 0.55, -0.1)]
    sc.add("mitochondria", [(ellr(0.2, 0.09, 0.09, x, y, z, 30 * i + 10), orange)
                            for i, (x, y, z) in enumerate(mit)])
    parts = [
        part(1, "الجدار الخلوي", "طبقة قوية خارج الغشاء البلازمي تعطي الخلية النباتية شكلها وتدعمها، ولا يوجد في الخلية الحيوانية.", (1.2, 0.78, 1.04), (0, 0, 1)),
        part(2, "الغشاء البلازمي", "غشاء رقيق يحيط بالسيتوبلازم ويتحكم في دخول المواد إلى الخلية وخروجها.", (-1.25, -0.72, 0.94), (0, 0, 1)),
        part(3, "النواة", "مركز التحكم في الخلية، وفيها المادة الوراثية.", (-0.95, 0.4, 0.5), (0, 0, 1)),
        part(4, "الفجوة العصارية المركزية", "كبيرة في الخلية النباتية، تخزن الماء والمواد وتساعد على بقاء الخلية ممتلئة.", (0.5, 0.15, 0.5), (0, 0, 1)),
        part(5, "البلاستيدات الخضراء", "تحتوي الكلوروفيل وتقوم بعملية البناء الضوئي لصنع الغذاء، وهي من مميزات الخلية النباتية.", (0.3, 0.1, 0.84), (0, 0, 1)),
        part(6, "الميتوكندريا", "تطلق الطاقة من الغذاء في عملية التنفس الخلوي.", (-1.1, -0.35, 0.62), (0, 0, 1)),
        part(7, "السيتوبلازم", "مادة شبه سائلة تملأ الخلية وتحمل العضيات، وتحدث فيها تفاعلات كثيرة.", (1.0, -0.5, 0.8), (0, 0, 1)),
    ]
    register("plant_cell", "الخلية النباتية", "numbers", parts, "20deg 75deg 9m", sc)


def animal_cell():
    sc = Scene()
    sc.add("membrane", [(ell(1.7, 1.35, 1.35, 0, 0, 0, 48, 28), M("#F4A6B7", 0.4, alpha=0.24))])
    sc.add("nucleus", [(ell(0.52, 0.52, 0.52, -0.3, 0.1, 0.0), M("#7B5EA7", 0.5)),
                       (ell(0.16, 0.16, 0.16, -0.2, 0.15, 0.48), M("#4B3573", 0.5))])
    orange = M("#F28C28", 0.5)
    mit = [(0.9, 0.55, 0.45), (-1.1, -0.45, 0.5), (0.3, -0.85, 0.5), (1.1, -0.2, -0.3), (-0.9, 0.7, -0.4)]
    sc.add("mitochondria", [(ellr(0.27, 0.13, 0.13, x, y, z, 35 * i - 20), orange)
                            for i, (x, y, z) in enumerate(mit)])
    er = M("#E8B4D0", 0.6)
    sc.add("er", [(ellr(0.55, 0.045, 0.4, -0.35, 0.78 - 0.14 * k, 0.15 + 0.05 * k, -8), er)
                  for k in range(1, 5)] +
           [(ellr(0.4, 0.04, 0.3, -0.35, -0.55 - 0.13 * k, 0.1, 6), er) for k in range(3)])
    gol = M("#F6D55C", 0.5)
    sc.add("golgi", [(ellr(0.4 - 0.03 * k, 0.045, 0.22, 0.85, -0.2 + 0.11 * k, 0.55, -15), gol)
                     for k in range(5)])
    sc.add("lysosome", [(ell(0.13, 0.13, 0.13, -1.0, 0.0, 0.7), M("#8DB255", 0.5)),
                        (ell(0.11, 0.11, 0.11, 0.2, 0.95, 0.55), M("#8DB255", 0.5))])
    rng = np.random.default_rng(7)
    dots = []
    for _ in range(40):
        v = rng.normal(size=3)
        v = v / np.linalg.norm(v) * rng.uniform(0.2, 1.1)
        dots.append((ell(0.035, 0.035, 0.035, v[0] * 1.2, v[1], v[2] * 0.9, 10, 6), M("#3A3A40", 0.6)))
    sc.add("ribosomes", dots)
    parts = [
        part(1, "الغشاء البلازمي", "يحيط بالخلية ويتحكم في دخول المواد وخروجها، وليس للخلية الحيوانية جدار خلوي فشكلها غير ثابت.", (1.2, 0.95, 0.75), (0, 0, 1)),
        part(2, "السيتوبلازم", "مادة شبه سائلة تملأ الخلية وتحمل العضيات، وتحدث فيها تفاعلات كثيرة.", (-1.35, 0.05, 0.4), (0, 0, 1)),
        part(3, "النواة", "مركز التحكم في الخلية، وفيها المادة الوراثية.", (-0.3, 0.45, 0.5), (0, 0, 1)),
        part(4, "الميتوكندريا", "تطلق الطاقة من الغذاء في عملية التنفس الخلوي.", (0.3, -0.85, 0.65), (0, 0, 1)),
        part(5, "الشبكة الإندوبلازمية", "شبكة من الأغشية تنقل المواد داخل الخلية وتشارك في بناء البروتينات والدهون.", (-0.35, 0.55, 0.55), (0, 0, 1)),
        part(6, "جهاز غولجي", "يعدل المواد ويعبئها ويرسلها إلى خارج الخلية أو إلى أماكن أخرى فيها.", (0.85, 0.2, 0.7), (0, 0, 1)),
        part(7, "الريبوسومات", "أجسام دقيقة جدا تصنع البروتينات.", (-0.6, -0.3, 0.7), (0, 0, 1)),
        part(8, "الجسيم الحال (الليسوسوم)", "يهضم المواد الكبيرة والتالفة داخل الخلية.", (-1.0, 0.15, 0.82), (0, 0, 1)),
    ]
    register("animal_cell", "الخلية الحيوانية", "numbers", parts, "20deg 75deg 9m", sc)


# ============================================================
# الجهاز التنفسي
# ============================================================
def respiratory():
    sc = Scene()
    beige = M("#E8C9A8", 0.6)
    sc.add("larynx", [(box(0.34, 0.32, 0.3).apply(T(0, 2.35, 0)), M("#D9A98A", 0.6)),
                      (cylinder(0.12, 0.17, 0.2, 24).apply(T(0, 2.15, 0)), M("#D9A98A", 0.6))])
    trachea = [(tube([(0, 2.05, 0), (0, 1.05, 0)], 0.115, 24), beige)]
    for i in range(9):
        trachea.append((torus(0.118, 0.02, 24, 8).apply(T(0, 2.0 - i * 0.11, 0)), M("#F5E3CE", 0.5)))
    sc.add("trachea", trachea)
    sc.add("bronchi", [(tube([(0, 1.05, 0), (-0.25, 0.85, 0), (-0.5, 0.6, 0)], 0.075, 16), beige),
                       (tube([(0, 1.05, 0), (0.25, 0.85, 0), (0.5, 0.6, 0)], 0.075, 16), beige)])
    pink = M("#F2A1A1", 0.6, alpha=0.42)
    sc.add("lungs", [(ell(0.68, 1.2, 0.5, -0.88, 0.1, 0, 40, 24), pink), (ell(0.72, 1.25, 0.52, 0.88, 0.1, 0, 40, 24), pink)])
    bron = M("#D9774F", 0.6)
    branches = []
    alv = []
    mat_alv = M("#E5546B", 0.5)
    for side in (-1, 1):
        base = (side * 0.5, 0.6, 0)
        ends = [(side * 1.0, 0.45, 0.05), (side * 0.95, -0.05, 0.1), (side * 0.85, -0.55, 0.05), (side * 0.7, 0.9, 0.0)]
        for e in ends:
            mid = ((base[0] + e[0]) / 2, (base[1] + e[1]) / 2 + 0.05, e[2] / 2)
            branches.append((tube([base, mid, e], 0.035, 10), bron))
            for k in range(7):
                a = k * 2.4
                off = (0.07 * math.cos(a), 0.07 * math.sin(a) * 0.8 + 0.02, 0.06 * math.sin(a * 1.7))
                alv.append((sphere(0.052, 12, 8).apply(T(e[0] + off[0], e[1] + off[1], e[2] + off[2])), mat_alv))
    sc.add("bronchioles", branches)
    sc.add("alveoli", alv)
    dome = lathe([(math.cos(a) * 1.0, math.sin(a) * 1.0) for a in np.linspace(0, math.pi / 2, 16)], 40)
    sc.add("diaphragm", [(dome.apply(chain(T(0, -1.5, 0), S(2.0, 0.5, 0.8))), M("#B5483A", 0.6))])
    parts = [
        part(1, "الحنجرة", "تحتوي الأحبال الصوتية وتنتج الصوت، وتحمي مدخل القصبة الهوائية.", (0.0, 2.65, 0.1)),
        part(2, "القصبة الهوائية", "أنبوب تدعمه حلقات غضروفية، ينقل الهواء من الحنجرة إلى الشعبتين.", (0.0, 1.6, 0.15), (0, 0, 1)),
        part(3, "الشعبتان الهوائيتان", "تتفرع القصبة الهوائية إلى شعبتين، واحدة لكل رئة.", (0.32, 0.78, 0.12), (0, 0, 1)),
        part(4, "الرئتان", "عضوان إسفنجيان يحدث فيهما تبادل الغازات بين الهواء والدم.", (-1.0, 0.95, 0.46), (0, 0, 1)),
        part(5, "القصيبات الهوائية", "أنابيب دقيقة تتفرع من الشعب داخل الرئة وتوصل الهواء إلى الحويصلات.", (0.85, 0.2, 0.12), (0, 0, 1)),
        part(6, "الحويصلات الهوائية", "أكياس صغيرة جدا جدرانها رقيقة تحيط بها شعيرات دموية، وفيها ينتقل الأكسجين إلى الدم ويخرج ثاني أكسيد الكربون.", (0.9, -0.55, 0.16), (0, 0, 1)),
        part(7, "الحجاب الحاجز", "عضلة تحت الرئتين، ينقبض وينزل عند الشهيق فيدخل الهواء، ويرتخي ويرتفع عند الزفير.", (0.0, -1.25, 0.55), (0, 0, 1)),
    ]
    register("respiratory", "الجهاز التنفسي", "numbers", parts, "0deg 80deg 12m", sc)


def main():
    for fn in (cubes_prism, cubes_steps, square_pyramid, triangular_prism, cylinder_model, solar_system, volcano,
               circuit, plant_cell, animal_cell, respiratory):
        fn()
    (OUT / "models.json").write_text(json.dumps(CATALOG, ensure_ascii=False, indent=1), encoding="utf-8")
    total = sum(p.stat().st_size for p in OUT.glob("*.glb"))
    print(f"تم: {len(CATALOG)} مجسما، الحجم الكلي {total / 1024:.0f} كيلوبايت")


if __name__ == "__main__":
    main()
