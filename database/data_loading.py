import random
from datetime import date, datetime, time, timedelta

import pyodbc

# ====== Settings ======
CONN_STR = (
    "DRIVER={ODBC Driver 17 for SQL Server};"
    "SERVER=localhost;"
    "DATABASE=uni;"
    "Trusted_Connection=yes;"
)


random.seed(42)
today = date.today()

conn = pyodbc.connect(CONN_STR)
cur = conn.cursor()

# ---------- Name pools ----------
MALE_NAMES = ["Ahmed", "Mohamed", "Mahmoud", "Omar", "Ali", "Youssef", "Karim", "Hassan",
              "Khaled", "Mostafa", "Ibrahim", "Tarek", "Amr", "Hossam", "Sherif", "Ziad",
              "Adel", "Hany", "Ramy", "Mazen", "Fady", "Ayman", "Samir", "Hazem", "Waleed"]
FEMALE_NAMES = ["Mona", "Sara", "Salma", "Nour", "Dina", "Hana", "Mariam", "Yasmin", "Farida",
                "Laila", "Rana", "Aya", "Nada", "Heba", "Reem", "Jana", "Mai", "Rawan",
                "Shahd", "Menna", "Habiba", "Nourhan", "Esraa", "Amira", "Hagar"]
LAST_NAMES = ["Hassan", "Ibrahim", "Mostafa", "Abdelrahman", "Elsayed", "Mahmoud", "Farouk",
              "Saleh", "Nabil", "Gamal", "Fouad", "Samir", "Khaled", "Adel", "Ashraf", "Said",
              "Wael", "Hegazy", "Mansour", "Salem", "Abdallah", "Younis", "Shawky", "Zaki",
              "Attia", "Lotfy", "Soliman", "Hamdy", "Kamel", "Eissa", "Helmy"]

# gmails
DOMAINS = ["gmail.com"] * 6 + ["yahoo.com"] * 2 + ["hotmail.com", "outlook.com"]

used_phones, used_emails = set(), set()
txn_counter = 0


def insert(sql, params):
    """Runs an INSERT and returns the ID that was generated"""
    cur.execute("SET NOCOUNT ON; " + sql + "; SELECT CAST(SCOPE_IDENTITY() AS INT);", params)
    return cur.fetchone()[0]


def make_phone():
    """Egyptian mobile number (010 / 011 / 012 / 015), never repeated"""
    while True:
        p = "01" + random.choice("0125") + "".join(random.choices("0123456789", k=8))
        if p not in used_phones:
            used_phones.add(p)
            return p


def make_person():
    """Returns (first_name, last_name, gender)"""
    gender = random.choice(["Male", "Female"])
    first = random.choice(MALE_NAMES if gender == "Male" else FEMALE_NAMES)
    return first, random.choice(LAST_NAMES), gender


def make_email(first, last):
    """Realistic looking email, never repeated"""
    f, l = first.lower(), last.lower()
    while True:
        local = random.choice([f"{f}.{l}", f"{f}{l}", f"{f}_{l}", f"{f[0]}{l}"])
        suffix = random.choice(["", "", str(random.randint(1, 99)), str(random.randint(1985, 2004))])
        email = f"{local}{suffix}@{random.choice(DOMAINS)}"
        if email not in used_emails:
            used_emails.add(email)
            return email


def next_txn():
    global txn_counter
    txn_counter += 1
    return f"TXN-{today.year}{txn_counter:06d}"


try:
    # 1. Branches (3 active + 1 closed with nothing attached to it)
    branch_defs = [
        ("Maadi Branch", "15 Road 9, Maadi, Cairo", "0225260101", "Active"),
        ("Nasr City Branch", "42 Abbas El Akkad St, Nasr City, Cairo", "0222610202", "Active"),
        ("Tanta Branch", "8 El Geish St, Tanta, Gharbia", "0403320303", "Active"),
        ("Old Downtown Branch", "21 Talaat Harb St, Downtown, Cairo", "0225750404", "Closed"),
    ]
    active_branches = []
    for name, address, phone, status in branch_defs:
        bid = insert(
            "INSERT INTO Branches (branch_name, address, phone, opening_date, status) VALUES (?,?,?,?,?)",
            (name, address, phone, today - timedelta(days=random.randint(600, 2500)), status),
        )
        if status == "Active":
            active_branches.append(bid)

    # 2. Trainers (4 per branch with different specializations, the last one is inactive)
    specializations = ["Yoga", "Boxing", "Spinning", "CrossFit", "Pilates", "Zumba", "HIIT"]
    trainers = []
    for b in active_branches:
        for i, spec in enumerate(random.sample(specializations, 4)):
            first, last, _ = make_person()
            is_active = 0 if i == 3 else 1
            tid = insert(
                """INSERT INTO Trainers (branch_id, first_name, last_name, phone, email,
                   specialization, hire_date, salary, is_active) VALUES (?,?,?,?,?,?,?,?,?)""",
                (b, first, last, make_phone(), make_email(first, last), spec,
                 today - timedelta(days=random.randint(60, 550)),
                 random.randrange(6000, 14001, 500), is_active),
            )
            trainers.append({"id": tid, "branch": b, "active": bool(is_active), "spec": spec})

    # 3. Plans
    plans = []  # (plan_id, months, price)
    for name, months, price in [("Monthly", 1, 500), ("Quarterly", 3, 1350),
                                ("Half Year", 6, 2500), ("Yearly", 12, 4800)]:
        pid = insert(
            "INSERT INTO Plans (plan_name, duration_months, price, description) VALUES (?,?,?,?)",
            (name, months, price, f"{name} gym access"),
        )
        plans.append((pid, months, price))

    # 4. Members + Subscriptions + Payments
    subs = {}  # member_id -> list of subscriptions (used later for bookings and attendance)

    def add_subscription(member_id, plan, start, status):
        plan_id, months, base_price = plan
        # some members got a discount; the payment always equals agreed_price (trigger rule)
        price = base_price * random.choice([100, 100, 100, 90, 80]) // 100
        end = start + timedelta(days=30 * months)
        sid = insert(
            """INSERT INTO Subscriptions (member_id, plan_id, starting_date, end_date, agreed_price, sub_status)
               VALUES (?,?,?,?,?,?)""",
            (member_id, plan_id, start, end, price, status),
        )
        subs[member_id].append({"start": start, "end": end, "status": status})
        if status == "Active":
            pay_status = random.choices(["Paid", "Pending"], [92, 8])[0]
        elif status == "Expired":
            pay_status = "Paid"
        else:
            pay_status = "Refunded"
        insert(
            """INSERT INTO Payments (subscription_id, amount, payment_date, payment_method,
               payment_status, transaction_reference) VALUES (?,?,?,?,?,?)""",
            (sid, price, datetime.combine(start, time(random.randint(9, 20), random.randint(0, 59))),
             random.choice(["Cash", "Card", "Transfer"]), pay_status, next_txn()),
        )

    members = []
    for b in active_branches:
        for _ in range(random.randint(20, 30)):
            first, last, gender = make_person()
            is_active = 0 if random.random() < 0.08 else 1

            # decide the subscription dates first, so join_date comes before them
            if is_active:
                plan = random.choice(plans)
                start = today - timedelta(days=random.randint(0, min(30 * plan[1] - 1, 150)))
                # ~30% of members also had an older subscription that already expired
                old_start = today - timedelta(days=random.randint(200, 400)) if random.random() < 0.3 else None
                earliest = old_start or start
            else:
                start = today - timedelta(days=random.randint(10, 60))
                old_start = None
                earliest = start

            mid = insert(
                """INSERT INTO Members (branch_id, first_name, last_name, phone, email,
                   date_of_birth, gender, join_date, is_active) VALUES (?,?,?,?,?,?,?,?,?)""",
                (b, first, last, make_phone(), make_email(first, last),
                 today - timedelta(days=random.randint(18 * 365, 55 * 365)), gender,
                 earliest - timedelta(days=random.randint(0, 30)), is_active),
            )
            members.append({"id": mid, "branch": b, "active": bool(is_active)})
            subs[mid] = []

            if is_active:
                if old_start:
                    add_subscription(mid, plans[0], old_start, "Expired")  # triggers don't allow an expired Active
                add_subscription(mid, plan, start, "Active")
            else:
                add_subscription(mid, random.choice(plans), start, "Cancelled")

    def has_valid_sub(member_id, d):
        return any(s["status"] == "Active" and s["start"] <= d <= s["end"] for s in subs[member_id])

    # 5. Classes (each active trainer: 6 upcoming + 3 completed, no time conflicts)
    suffixes = ["Basics", "Flow", "Intensive", "Express", "Power"]
    classes = []

    def create_class(t, used, lo, hi, status):
        while True:  # pick a free slot for this trainer
            d = today + timedelta(days=random.randint(lo, hi))
            h = random.randint(7, 21)
            if (d, h) not in used:
                used.add((d, h))
                break
        capacity = random.randint(8, 20)
        cid = insert(
            """INSERT INTO Classes (branch_id, trainer_id, class_name, class_date,
               start_time, end_time, capacity, status_class) VALUES (?,?,?,?,?,?,?,?)""",
            (t["branch"], t["id"], f"{t['spec']} {random.choice(suffixes)}", d,
             time(h, 0), time(h + 1, 0), capacity, status),
        )
        classes.append({"id": cid, "branch": t["branch"], "date": d, "status": status, "capacity": capacity})

    for t in trainers:
        if not t["active"]:
            continue  # inactive trainers can't get scheduled classes
        used = set()
        for _ in range(6):
            create_class(t, used, 1, 14, random.choices(["Scheduled", "Cancelled"], [9, 1])[0])
        for _ in range(3):
            create_class(t, used, -30, -1, "Completed")

    # 6. Class_Bookings
    for c in classes:
        branch_members = [m for m in members if m["branch"] == c["branch"] and m["active"]]
        if c["status"] == "Scheduled":
            # only active members with a valid subscription on the class date, never over capacity
            eligible = [m for m in branch_members if has_valid_sub(m["id"], c["date"])]
            random.shuffle(eligible)
            n = min(c["capacity"], len(eligible))
            k = random.randint(min(3, n), n)
            for m in eligible[:k]:
                insert("INSERT INTO Class_Bookings (member_id, class_id, booking_status) VALUES (?,?,'Booked')",
                       (m["id"], c["id"]))
            for m in eligible[k:k + random.randint(0, 2)]:  # a few cancelled bookings
                insert("INSERT INTO Class_Bookings (member_id, class_id, booking_status) VALUES (?,?,'Cancelled')",
                       (m["id"], c["id"]))
        elif c["status"] == "Completed":
            n = min(c["capacity"], len(branch_members))
            for m in random.sample(branch_members, random.randint(3, n)):
                insert("INSERT INTO Class_Bookings (member_id, class_id, booking_status) VALUES (?,?,?)",
                       (m["id"], c["id"], random.choices(["Attended", "Cancelled"], [85, 15])[0]))
        # cancelled classes get no bookings

    # 7. Attendance (0-10 visits in the last 30 days, always inside the active subscription)
    for m in members:
        active_subs = [s for s in subs[m["id"]] if s["status"] == "Active"]
        if not m["active"] or not active_subs:
            continue
        first_day = max(active_subs[0]["start"], today - timedelta(days=30))
        span = (today - timedelta(days=1) - first_day).days
        if span < 0:
            continue
        for off in random.sample(range(span + 1), random.randint(0, min(span + 1, 10))):
            check_in = datetime.combine(first_day + timedelta(days=off),
                                        time(random.randint(6, 21), random.randint(0, 59)))
            insert("INSERT INTO Attendance (member_id, branch_id, check_in, check_out) VALUES (?,?,?,?)",
                   (m["id"], m["branch"], check_in, check_in + timedelta(minutes=random.randint(30, 120))))

    # a few members are inside the gym right now (no check_out yet)
    midnight = datetime.combine(today, time(0, 0))
    inside = [m for m in members if m["active"]
              and any(s["status"] == "Active" for s in subs[m["id"]])]
    for m in random.sample(inside, 3):
        check_in = max(datetime.now() - timedelta(minutes=random.randint(10, 90)), midnight)
        insert("INSERT INTO Attendance (member_id, branch_id, check_in) VALUES (?,?,?)",
               (m["id"], m["branch"], check_in))

    # 8. Equipments + Branch_Equipment (active branches only)
    equip_defs = [("Treadmill", "Cardio"), ("Elliptical Trainer", "Cardio"), ("Spin Bike", "Cardio"),
                  ("Rowing Machine", "Cardio"), ("Dumbbell Set", "Weights"),
                  ("Barbell and Plates", "Weights"), ("Kettlebell Set", "Weights"),
                  ("Cable Machine", "Strength"), ("Punching Bag", "Boxing"), ("Yoga Mat", "Accessories")]
    equipment_ids = [
        insert("INSERT INTO Equipments (equipment_name, category, purchase_date, description) VALUES (?,?,?,?)",
               (name, cat, today - timedelta(days=random.randint(100, 1500)), f"{name} ({cat})"))
        for name, cat in equip_defs
    ]
    for b in active_branches:
        for eid in equipment_ids:
            if random.random() < 0.85:  # not every branch has every machine
                insert("INSERT INTO Branch_Equipment (branch_id, equipment_id, quantity, condition_status) VALUES (?,?,?,?)",
                       (b, eid, random.randint(2, 15),
                        random.choices(["Good", "Needs Maintenance", "Damaged"], [75, 18, 7])[0]))

    conn.commit()
    print("Data inserted successfully ✅")

except Exception as e:
    conn.rollback()
    print("An error occurred, nothing was saved:")
    print(e)
finally:
    conn.close()