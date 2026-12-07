from flask import Flask, render_template, request, abort

from db import query, scalar

app = Flask(__name__)

PER_PAGE = 8   # عدد الصفوف في كل صفحة جدول

# أيقونة لكل نوع فصل (للكروت في صفحة Classes)
CLASS_ICONS = {"Yoga": "fa-spa", "Boxing": "fa-hand-fist", "Spinning": "fa-bicycle", "CrossFit": "fa-dumbbell",
               "Pilates": "fa-child-reaching", "Zumba": "fa-music", "HIIT": "fa-bolt"}


# ---------------------------------------------------------------- دوال مساعدة
def fetch_page(select_sql, from_sql, where, params, order, page):
    """بتجيب صفحة واحدة (8 صفوف) من أي جدول، وبترجّع كمان أرقام الصفحات.
    where = قايمة شروط، params = قيمها بنفس الترتيب (علامة ? بتحمي من SQL injection)"""
    where_sql = ("WHERE " + " AND ".join(where)) if where else ""
    total = scalar(f"SELECT COUNT(*) {from_sql} {where_sql}", params)
    pages = max((total + PER_PAGE - 1) // PER_PAGE, 1)
    page = min(max(page, 1), pages)
    rows = query(
        f"SELECT {select_sql} {from_sql} {where_sql} ORDER BY {order} OFFSET ? ROWS FETCH NEXT ? ROWS ONLY",
        params + [(page - 1) * PER_PAGE, PER_PAGE])
    pg = {"total": total, "page": page, "pages": pages,
          "first": (page - 1) * PER_PAGE + 1 if total else 0, "last": min(page * PER_PAGE, total)}
    return rows, pg


def branch_options():
    """قايمة الفروع للفلاتر: [(id, اسم), ...]"""
    return [(b["branch_id"], b["branch_name"])
            for b in query("SELECT branch_id, branch_name FROM Branches ORDER BY branch_name")]


def name_or_id(name_expr, id_expr):
    """شرط البحث بالاسم أو الرقم"""
    return f"({name_expr} LIKE ? OR CAST({id_expr} AS VARCHAR(10)) = ?)"


# ---------------------------------------------------------------- الإنترو
@app.route("/")
def index():
    return render_template("index.html")


# ---------------------------------------------------------------- Dashboard
@app.route("/dashboard")
def dashboard():
    branch = request.args.get("branch", type=int)
    cond = " AND branch_id = ?" if branch else ""
    bp = [branch] if branch else []

    stats = [
        ("fa-users", scalar("SELECT COUNT(*) FROM Members WHERE 1=1" + cond, bp), "Total Members"),
        ("fa-user-check", scalar("SELECT COUNT(*) FROM Members WHERE is_active = 1" + cond, bp), "Active Members"),
        ("fa-dumbbell", scalar("SELECT COUNT(*) FROM Trainers WHERE 1=1" + cond, bp), "Total Trainers"),
        ("fa-calendar-day", scalar("SELECT COUNT(*) FROM Classes WHERE class_date = CAST(GETDATE() AS DATE) "
                                   "AND status_class <> 'Cancelled'" + cond, bp), "Today's Classes"),
        ("fa-door-open", scalar("SELECT COUNT(*) FROM Attendance WHERE CAST(check_in AS DATE) = CAST(GETDATE() AS DATE)" + cond, bp),
         "Today's Attendance"),
    ]
    bcond = " AND c.branch_id = ?" if branch else ""

    bookings = query(
        f"""SELECT TOP 5 m.first_name + ' ' + m.last_name AS member, c.class_name,
                   t.first_name + ' ' + t.last_name AS trainer, c.class_date, cb.booking_status
            FROM Class_Bookings cb
            JOIN Members m ON m.member_id = cb.member_id
            JOIN Classes c ON c.class_id = cb.class_id
            JOIN Trainers t ON t.trainer_id = c.trainer_id
            WHERE 1=1 {bcond}
            ORDER BY cb.booking_date DESC, cb.booking_id DESC""", bp)

    upcoming = query(
        f"""SELECT TOP 5 c.class_name, c.class_date, c.start_time, c.capacity,
                   t.first_name + ' ' + t.last_name AS trainer, b.branch_name,
                   (SELECT COUNT(*) FROM Class_Bookings cb
                    WHERE cb.class_id = c.class_id AND cb.booking_status = 'Booked') AS booked
            FROM Classes c
            JOIN Trainers t ON t.trainer_id = c.trainer_id
            JOIN Branches b ON b.branch_id = c.branch_id
            WHERE c.status_class = 'Scheduled' AND c.class_date >= CAST(GETDATE() AS DATE) {bcond}
            ORDER BY c.class_date, c.start_time""", bp)

    branches = query("SELECT branch_id, branch_name FROM Branches WHERE status = 'Active' ORDER BY branch_name")
    return render_template("dashboard.html", stats=stats, bookings=bookings, upcoming=upcoming,
                           branches=branches, branch=branch)


# ---------------------------------------------------------------- Members
@app.route("/members")
def members():
    q = request.args.get("q", "").strip()
    status = request.args.get("status", "")
    gender = request.args.get("gender", "")
    page = request.args.get("page", 1, type=int)

    where, params = [], []
    if q:
        where.append(name_or_id("first_name + ' ' + last_name", "member_id"))
        params += [f"%{q}%", q]
    if status in ("0", "1"):
        where.append("is_active = ?")
        params.append(int(status))
    if gender in ("Male", "Female"):
        where.append("gender = ?")
        params.append(gender)

    rows, pg = fetch_page("member_id, first_name + ' ' + last_name AS full_name, phone, email, gender, join_date, is_active",
                          "FROM Members", where, params, "member_id", page)
    return render_template("members.html", members=rows, q=q, status=status, gender=gender, **pg)


# ---------------------------------------------------------------- Trainers
@app.route("/trainers")
def trainers():
    q = request.args.get("q", "").strip()
    branch = request.args.get("branch", type=int)
    spec = request.args.get("spec", "")
    status = request.args.get("status", "")
    page = request.args.get("page", 1, type=int)

    where, params = [], []
    if q:
        where.append(name_or_id("t.first_name + ' ' + t.last_name", "t.trainer_id"))
        params += [f"%{q}%", q]
    if branch:
        where.append("t.branch_id = ?")
        params.append(branch)
    if spec:
        where.append("t.specialization = ?")
        params.append(spec)
    if status in ("0", "1"):
        where.append("t.is_active = ?")
        params.append(int(status))

    rows, pg = fetch_page(
        "t.trainer_id, t.first_name + ' ' + t.last_name AS full_name, t.specialization, t.phone, b.branch_name, t.is_active",
        "FROM Trainers t JOIN Branches b ON b.branch_id = t.branch_id", where, params, "t.trainer_id", page)
    specs = [(r["specialization"], r["specialization"])
             for r in query("SELECT DISTINCT specialization FROM Trainers ORDER BY specialization")]
    return render_template("trainers.html", rows=rows, pg=pg, q=q, branch=branch, spec=spec, status=status,
                           branches=branch_options(), specs=specs)


# ---------------------------------------------------------------- Payments
@app.route("/payments")
def payments():
    q = request.args.get("q", "").strip()
    method = request.args.get("method", "")
    status = request.args.get("status", "")
    page = request.args.get("page", 1, type=int)

    where, params = [], []
    if q:
        where.append(name_or_id("m.first_name + ' ' + m.last_name", "p.payment_id"))
        params += [f"%{q}%", q]
    if method:
        where.append("p.payment_method = ?")
        params.append(method)
    if status:
        where.append("p.payment_status = ?")
        params.append(status)

    rows, pg = fetch_page(
        "p.payment_id, m.first_name + ' ' + m.last_name AS member, p.amount, p.payment_date, p.payment_method, p.payment_status",
        """FROM Payments p
           JOIN Subscriptions s ON s.subscription_id = p.subscription_id
           JOIN Members m ON m.member_id = s.member_id""",
        where, params, "p.payment_date DESC, p.payment_id DESC", page)
    return render_template("payments.html", rows=rows, pg=pg, q=q, method=method, status=status)


# ---------------------------------------------------------------- Attendance
@app.route("/attendance")
def attendance():
    q = request.args.get("q", "").strip()
    branch = request.args.get("branch", type=int)
    page = request.args.get("page", 1, type=int)

    where, params = [], []
    if q:
        where.append("m.first_name + ' ' + m.last_name LIKE ?")
        params.append(f"%{q}%")
    if branch:
        where.append("a.branch_id = ?")
        params.append(branch)

    rows, pg = fetch_page(
        "m.first_name + ' ' + m.last_name AS member, b.branch_name, a.check_in, a.check_out",
        """FROM Attendance a
           JOIN Members m ON m.member_id = a.member_id
           JOIN Branches b ON b.branch_id = a.branch_id""",
        where, params, "a.check_in DESC, a.attendance_id DESC", page)

    stats = {
        "today": scalar("SELECT COUNT(*) FROM Attendance WHERE CAST(check_in AS DATE) = CAST(GETDATE() AS DATE)"),
        "inside": scalar("SELECT COUNT(*) FROM Attendance WHERE check_out IS NULL"),
        "avg": int(scalar("SELECT AVG(DATEDIFF(MINUTE, check_in, check_out)) FROM Attendance WHERE check_out IS NOT NULL") or 0),
    }
    return render_template("attendance.html", rows=rows, pg=pg, q=q, branch=branch, stats=stats,
                           branches=branch_options())


# ---------------------------------------------------------------- Plans & Subscriptions
@app.route("/plans")
def plans():
    plans_list = query(
        """SELECT p.plan_id, p.plan_name, p.duration_months, p.price, p.description,
                  (SELECT COUNT(*) FROM Subscriptions s WHERE s.plan_id = p.plan_id AND s.sub_status = 'Active') AS active_subs,
                  (SELECT COUNT(*) FROM Subscriptions s WHERE s.plan_id = p.plan_id) AS total_subs
           FROM Plans p ORDER BY p.duration_months""")
    return render_template("plans.html", plans=plans_list)


@app.route("/plans/<int:plan_id>")
def plan_subscriptions(plan_id):
    plan = query("SELECT plan_name FROM Plans WHERE plan_id = ?", [plan_id])
    if not plan:
        abort(404)
    q = request.args.get("q", "").strip()
    status = request.args.get("status", "")
    page = request.args.get("page", 1, type=int)

    where, params = ["s.plan_id = ?"], [plan_id]
    if q:
        where.append("m.first_name + ' ' + m.last_name LIKE ?")
        params.append(f"%{q}%")
    if status:
        where.append("s.sub_status = ?")
        params.append(status)

    rows, pg = fetch_page(
        "m.first_name + ' ' + m.last_name AS member, p.plan_name, s.starting_date, s.end_date, s.sub_status",
        """FROM Subscriptions s
           JOIN Members m ON m.member_id = s.member_id
           JOIN Plans p ON p.plan_id = s.plan_id""",
        where, params, "s.starting_date DESC, s.subscription_id DESC", page)

    counts = {r["sub_status"]: r["n"] for r in query(
        "SELECT sub_status, COUNT(*) AS n FROM Subscriptions WHERE plan_id = ? GROUP BY sub_status", [plan_id])}
    return render_template("plan-subscriptions.html", plan=plan[0], rows=rows, pg=pg, q=q, status=status, counts=counts)


# ---------------------------------------------------------------- Classes
@app.route("/classes")
def classes():
    types = query(
        """SELECT t.specialization AS class_type,
                  COUNT(DISTINCT t.trainer_id) AS trainers,
                  SUM(CASE WHEN c.status_class = 'Scheduled' AND c.class_date >= CAST(GETDATE() AS DATE)
                           THEN 1 ELSE 0 END) AS upcoming,
                  AVG(c.capacity) AS avg_capacity
           FROM Trainers t LEFT JOIN Classes c ON c.trainer_id = t.trainer_id
           GROUP BY t.specialization ORDER BY t.specialization""")
    return render_template("classes.html", types=types, icons=CLASS_ICONS)


@app.route("/classes/<class_type>")
def class_schedule(class_type):
    if scalar("SELECT COUNT(*) FROM Trainers WHERE specialization = ?", [class_type]) == 0:
        abort(404)
    q = request.args.get("q", "").strip()
    branch = request.args.get("branch", type=int)
    status = request.args.get("status", "")
    page = request.args.get("page", 1, type=int)

    where, params = ["t.specialization = ?"], [class_type]
    if q:
        where.append("(c.class_name LIKE ? OR t.first_name + ' ' + t.last_name LIKE ?)")
        params += [f"%{q}%", f"%{q}%"]
    if branch:
        where.append("c.branch_id = ?")
        params.append(branch)
    if status:
        where.append("c.status_class = ?")
        params.append(status)

    rows, pg = fetch_page(
        """c.class_name, t.first_name + ' ' + t.last_name AS trainer, b.branch_name, c.class_date,
           c.start_time, c.end_time, c.capacity, c.status_class,
           (SELECT COUNT(*) FROM Class_Bookings cb
            WHERE cb.class_id = c.class_id AND cb.booking_status = 'Booked') AS booked""",
        """FROM Classes c
           JOIN Trainers t ON t.trainer_id = c.trainer_id
           JOIN Branches b ON b.branch_id = c.branch_id""",
        where, params, "c.class_date DESC, c.start_time", page)

    counts = {r["status_class"]: r["n"] for r in query(
        """SELECT c.status_class, COUNT(*) AS n FROM Classes c
           JOIN Trainers t ON t.trainer_id = c.trainer_id
           WHERE t.specialization = ? GROUP BY c.status_class""", [class_type])}
    return render_template("class-schedule.html", class_type=class_type, rows=rows, pg=pg, q=q, branch=branch,
                           status=status, counts=counts, branches=branch_options())


# ---------------------------------------------------------------- Equipment
@app.route("/equipment")
def equipment():
    cards = query(
        """SELECT b.branch_id, b.branch_name, b.address, b.status,
                  COUNT(be.equipment_id) AS types,
                  ISNULL(SUM(be.quantity), 0) AS items,
                  SUM(CASE WHEN be.condition_status <> 'Good' THEN 1 ELSE 0 END) AS attention
           FROM Branches b LEFT JOIN Branch_Equipment be ON be.branch_id = b.branch_id
           WHERE b.status = 'Active'
           GROUP BY b.branch_id, b.branch_name, b.address, b.status
           ORDER BY b.branch_name""")
    return render_template("equipment.html", cards=cards)


@app.route("/equipment/<int:branch_id>")
def equipment_branch(branch_id):
    branch = query("SELECT branch_name FROM Branches WHERE branch_id = ?", [branch_id])
    if not branch:
        abort(404)
    q = request.args.get("q", "").strip()
    category = request.args.get("category", "")
    condition = request.args.get("condition", "")

    where, params = ["be.branch_id = ?"], [branch_id]
    if q:
        where.append("e.equipment_name LIKE ?")
        params.append(f"%{q}%")
    if category:
        where.append("e.category = ?")
        params.append(category)
    if condition:
        where.append("be.condition_status = ?")
        params.append(condition)

    rows = query(
        f"""SELECT e.equipment_name, e.category, be.quantity, be.condition_status, be.last_updated
            FROM Branch_Equipment be JOIN Equipments e ON e.equipment_id = be.equipment_id
            WHERE {' AND '.join(where)} ORDER BY e.category, e.equipment_name""", params)
    cats = [(r["category"], r["category"]) for r in query("SELECT DISTINCT category FROM Equipments ORDER BY category")]
    return render_template("equipment-branch.html", branch=branch[0], branch_id=branch_id, rows=rows,
                           q=q, category=category, condition=condition, cats=cats)


# ---------------------------------------------------------------- Branches
@app.route("/branches")
def branches():
    rows = query(
        """SELECT b.branch_id, b.branch_name, b.address, b.phone, b.opening_date, b.status,
                  (SELECT COUNT(*) FROM Members m WHERE m.branch_id = b.branch_id) AS members,
                  (SELECT COUNT(*) FROM Trainers t WHERE t.branch_id = b.branch_id) AS trainers
           FROM Branches b ORDER BY b.status, b.branch_name""")
    return render_template("branches.html", branches=rows)


if __name__ == "__main__":
    app.run(debug=True)
