"""يحول بنك الأسئلة إلى ملف SQL جاهز للصق في Supabase، ويفحص البنك قبل ذلك.

التشغيل:  python3 tool/build_content_sql.py
الناتج:   supabase/sql/02_content.sql
"""
import hashlib
import json
import random
import re
import sys
from collections import Counter
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from question_bank import DOMAINS, Q  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "supabase" / "sql" / "02_content.sql"
MODELS = {"plant_cell", "animal_cell", "respiratory", "solar_system", "volcano", "circuit",
          "cubes_prism", "square_pyramid", "triangular_prism", "cubes_steps", "cylinder"}


def sql(text):
    return "'" + text.replace("'", "''") + "'"


def first_number(text):
    m = re.search(r"-?\d+(?:\.\d+)?", text.replace("−", "-"))
    return float(m.group()) if m else None


def arrange(q):
    """يرتب خيارات سؤال الاختيار من متعدد ويرجع (الخيارات، رقم الإجابة الصحيحة)."""
    correct = q["choices"][0]
    choices = list(q["choices"])
    if q["ordered"]:
        keyed = [(first_number(c), c) for c in choices]
        if any(k is None for k, _ in keyed):
            raise ValueError(f"{q['id']}: خيارات مرتبة لكن بعضها بلا رقم")
        choices = [c for _, c in sorted(keyed, key=lambda kc: kc[0])]
    else:
        seed = int(hashlib.sha256(q["id"].encode()).hexdigest(), 16)
        random.Random(seed).shuffle(choices)
    return choices, choices.index(correct)


def validate():
    errors = []
    ids = [q["id"] for q in Q]
    for i, n in Counter(ids).items():
        if n > 1:
            errors.append(f"معرف مكرر: {i}")
    keys = {d[0]: d for d in DOMAINS}
    for q in Q:
        m = re.fullmatch(r"g([48])([ms])\d\d", q["id"])
        if not m:
            errors.append(f"معرف غير صالح: {q['id']}")
            continue
        if q["domain"] not in keys:
            errors.append(f"{q['id']}: مجال غير معروف {q['domain']}")
            continue
        _, dgrade, dsubject, *_ = keys[q["domain"]]
        if str(dgrade) != m.group(1) or ("math" if m.group(2) == "m" else "science") != dsubject:
            errors.append(f"{q['id']}: المعرف لا يطابق المجال {q['domain']}")
        if q.get("model3d") and q["model3d"] not in MODELS:
            errors.append(f"{q['id']}: نموذج غير معروف {q['model3d']}")
        if q["type"] == "mcq":
            ch = q["choices"]
            if not 3 <= len(ch) <= 4 or len(set(ch)) != len(ch):
                errors.append(f"{q['id']}: خيارات غير صالحة")
        if not q["explanation"].strip():
            errors.append(f"{q['id']}: بلا شرح")
        if q["type"] == "essay" and "علامتان" not in q["rubric"]:
            errors.append(f"{q['id']}: معيار التصحيح لا يصف العلامتين")
    per = Counter((q["id"][:3], q["type"]) for q in Q)
    for g in ("g4m", "g4s", "g8m", "g8s"):
        total = sum(n for (p, _), n in per.items() if p == g)
        essays = per.get((g, "essay"), 0)
        if total != 30:
            errors.append(f"{g}: عدد الأسئلة {total} وليس 30")
        if essays < 3:
            errors.append(f"{g}: المقالي {essays} فقط")
    return errors


def main():
    errors = validate()
    if errors:
        print("\n".join(errors))
        sys.exit(1)

    lines = ["-- رحلة تيمز: المجالات وبنك الأسئلة. مولد تلقائيا من tool/build_content_sql.py، لا يعدل يدويا.",
             "-- آمن للتشغيل أكثر من مرة: يحدث الأسئلة الموجودة ولا يمس إجابات الطلاب.", ""]

    lines.append("insert into public.domains (key, grade, subject, name_ar, tip_ar, sort_order) values")
    rows = [f"  ({sql(k)}, {g}, {sql(s)}, {sql(n)}, {sql(t)}, {o})" for k, g, s, n, t, o in DOMAINS]
    lines.append(",\n".join(rows))
    lines.append("on conflict (key) do update set grade = excluded.grade, subject = excluded.subject,\n"
                 "  name_ar = excluded.name_ar, tip_ar = excluded.tip_ar, sort_order = excluded.sort_order;\n")

    lines.append("insert into public.questions (id, grade, subject, domain, cognitive, type, prompt, choices, "
                 "answer, accepted, unit, rubric, explanation, model3d, points) values")
    rows = []
    for q in Q:
        grade = int(q["id"][1])
        subject = "math" if q["id"][2] == "m" else "science"
        if q["type"] == "mcq":
            choices, idx = arrange(q)
            choices_sql, answer = sql(json.dumps(choices, ensure_ascii=False)) + "::jsonb", str(idx)
        else:
            choices_sql, answer = "null", q["answer"]
        accepted = sql(json.dumps(q.get("accepted", []), ensure_ascii=False)) + "::jsonb"
        unit = sql(q["unit"]) if q.get("unit") else "null"
        rubric = sql(q["rubric"]) if q.get("rubric") else "null"
        model = sql(q["model3d"]) if q.get("model3d") else "null"
        points = 2 if q["type"] == "essay" else 1
        rows.append(
            f"  ({sql(q['id'])}, {grade}, {sql(subject)}, {sql(q['domain'])}, {sql(q['cognitive'])}, "
            f"{sql(q['type'])}, {sql(q['prompt'])}, {choices_sql}, {sql(answer)}, {accepted}, {unit}, "
            f"{rubric}, {sql(q['explanation'])}, {model}, {points})")
    lines.append(",\n".join(rows))
    lines.append(
        "on conflict (id) do update set grade = excluded.grade, subject = excluded.subject, domain = excluded.domain,\n"
        "  cognitive = excluded.cognitive, type = excluded.type, prompt = excluded.prompt, choices = excluded.choices,\n"
        "  answer = excluded.answer, accepted = excluded.accepted, unit = excluded.unit, rubric = excluded.rubric,\n"
        "  explanation = excluded.explanation, model3d = excluded.model3d, points = excluded.points;\n")

    OUT.write_text("\n".join(lines), encoding="utf-8")
    print(f"تم: {len(Q)} سؤالا، {len(DOMAINS)} مجالا -> {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
