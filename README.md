# Peak_Gym_Database

A gym management dashboard built with **Flask**, **SQL Server** and plain **HTML/CSS**.
The site is display-only: it reads data from the database and offers search, filters and statistics, with no add, edit or delete actions.

**Live demo:** https://mayarfleafl.github.io/Peak-Gym-Database/
The live demo is a static export of the site, so the data is a snapshot and the Flask server is not running behind it.

## Pages

| Page                  | What it shows                                                              |
| --------------------- | -------------------------------------------------------------------------- |
| Dashboard             | Key statistics, recent bookings and upcoming classes, with a branch filter |
| Members               | Searchable members table with status and gender filters                    |
| Trainers              | Trainers with branch, specialization and status filters                    |
| Plans & Subscriptions | Plan cards, each opening the subscriptions of that plan                    |
| Payments              | Payments with method and status filters                                    |
| Classes               | Class types, each opening its schedule                                     |
| Attendance            | Check-in and check-out records with today's statistics                     |
| Equipment             | Branch cards, each opening the equipment of that branch                    |
| Branches              | All branches with member and trainer counts                                |

## Database

The `uni` database is hosted on SQL Server and contains 11 tables:
`Branches`, `Trainers`, `Members`, `Plans`, `Subscriptions`, `Payments`, `Attendance`, `Classes`, `Class_Bookings`, `Equipments`, `Branch_Equipment`.

Business rules are enforced with triggers, including:

- A branch with active members or trainers cannot be closed.
- Members, trainers and equipment cannot be assigned to a closed branch.
- An expired subscription cannot be activated.
- A paid payment must equal the subscription's agreed price.
- A trainer cannot be scheduled for two overlapping classes.
- A class booking requires an active member, a valid subscription and available capacity.
- Attendance requires a valid subscription and an active branch.

The ERD and the relational model are in the `diagrams` folder.

## Repository structure

```
database/    SQL scripts (tables, triggers, views, indexes), sample queries and the data loader
diagrams/    ERD and relational model
website/     Flask application (app.py, db.py, templates/, static/)
docs/        Static version of the site, published with GitHub Pages
```

## Tech stack

Python (Flask, pyodbc), SQL Server, Jinja templates, HTML, CSS.

## Run locally (Windows)

**Requirements:** Python from python.org (with "Add python.exe to PATH" enabled), SQL Server, SQL Server Management Studio (SSMS) and ODBC Driver 17 for SQL Server.

### 1. Create the database

In SSMS, open a new query and run:

```sql
CREATE DATABASE uni;
```

Then open and run the scripts in the `database` folder in this order:

1. `tables.sql`
2. `triggers.sql`
3. `views.sql`
4. `indexes.sql`

If your SQL Server instance is not called `localhost` (for example `DESKTOP-XXXX\SQLEXPRESS`), change `SERVER=localhost` in both `website/db.py` and `database/data_loading.py`.

### 2. Set up Python

Open a terminal inside the `website` folder:

```
py -m venv venv
venv\Scripts\activate
python -m pip install -r requirements.txt
```

The new `venv` folder must contain a `Scripts` folder. If it contains `bin` instead, a non-standard Python was used: delete `venv` and install Python from python.org.

### 3. Load the sample data (once only)

```
python ..\database\data_loading.py
```

Expected output: `Data inserted successfully`. Running it twice fails because phone numbers and emails are unique.

### 4. Start the website

```
python app.py
```

Open http://127.0.0.1:5000. Next time, only `venv\Scripts\activate` and `python app.py` are needed.

### Troubleshooting

| Problem                                                     | Fix                                                                           |
| ----------------------------------------------------------- | ----------------------------------------------------------------------------- |
| `The system cannot find the path specified` when activating | `venv` was created with the wrong Python. Delete it and run `py -m venv venv` |
| `No module named 'pyodbc'`                                  | Activate `venv`, then run `python -m pip install pyodbc`                      |
| Connection failed or `Cannot open database`                 | Check the server name in `db.py` and make sure SQL Server is running          |
| Page loads without styling                                  | The `static` folder must be next to `app.py`                                  |

## Team

Shahd Mohammed

Sara Nasser

Mora Khairy

Mayar Fleafil

