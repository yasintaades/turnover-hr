"""Data awal (seed) untuk Firestore: 15 profil karyawan bergaya IBM HR Attrition,
akun HR Admin demo, dan tren retensi 6 bulan. Informasi model
ditulis oleh scripts/train_random_forest.py."""

EMPLOYEES = [
    # code, nama, jabatan, departemen, usia, pendidikan, level, gaji, lembur, JS, ES, WLB,
    # masa kerja, jarak, perjalanan, jeda promosi, status, jumlah perusahaan
    ("EMP-101", "Dimas Pratama", "Backend Engineer", "Engineering", 26, "S1", 2, 7_500_000, True, 1, 2, 1, 1, 24, "Jarang", 1, "Lajang", 3),
    ("EMP-102", "Nadia Kusuma", "Account Executive", "Sales", 24, "S1", 1, 6_200_000, True, 1, 1, 1, 1, 18, "Sering", 1, "Lajang", 4),
    ("EMP-103", "Rizky Hidayat", "Mobile Developer", "Engineering", 29, "S1", 2, 9_800_000, False, 2, 3, 2, 3, 12, "Jarang", 2, "Lajang", 2),
    ("EMP-104", "Siti Rahmawati", "Finance Manager", "Finance", 41, "S2", 4, 21_500_000, False, 4, 3, 3, 12, 6, "Jarang", 1, "Menikah", 2),
    ("EMP-105", "Budi Hartono", "Engineering Lead", "Engineering", 38, "S1", 4, 24_000_000, False, 3, 4, 3, 9, 8, "Jarang", 2, "Menikah", 1),
    ("EMP-106", "Putri Lestari", "HR Business Partner", "HR", 33, "S1", 3, 12_500_000, False, 3, 3, 3, 6, 5, "Tidak Pernah", 1, "Menikah", 1),
    ("EMP-107", "Agus Setiawan", "Accounting Staff", "Finance", 35, "D3", 2, 8_200_000, False, 3, 3, 3, 8, 7, "Tidak Pernah", 3, "Menikah", 1),
    ("EMP-108", "Fajar Nugroho", "Sales Manager", "Sales", 36, "S1", 3, 15_000_000, True, 3, 3, 2, 7, 14, "Sering", 2, "Menikah", 2),
    ("EMP-109", "Maya Sari", "Recruitment Specialist", "HR", 30, "S1", 2, 9_000_000, False, 3, 4, 3, 5, 9, "Jarang", 1, "Menikah", 1),
    ("EMP-110", "Dewi Anggraini", "Supply Chain Analyst", "Operations", 27, "S1", 2, 5_800_000, True, 2, 2, 2, 1, 16, "Jarang", 1, "Lajang", 3),
    ("EMP-111", "Hendra Wijaya", "Warehouse Coordinator", "Operations", 31, "D3", 2, 7_000_000, True, 2, 3, 2, 4, 11, "Jarang", 3, "Menikah", 3),
    ("EMP-112", "Indah Permata", "Data Analyst", "Engineering", 28, "S1", 2, 10_500_000, False, 3, 3, 3, 3, 10, "Jarang", 1, "Lajang", 2),
    ("EMP-113", "Arif Kurniawan", "Field Sales Representative", "Sales", 25, "SMA", 1, 6_800_000, True, 2, 2, 1, 2, 22, "Sering", 1, "Lajang", 4),
    ("EMP-114", "Bagus Santoso", "Operations Supervisor", "Operations", 30, "S1", 2, 8_300_000, True, 1, 2, 2, 3, 21, "Sering", 4, "Lajang", 5),
    ("EMP-115", "Lina Marlina", "Tax Specialist", "Finance", 44, "S1", 3, 13_000_000, False, 4, 4, 3, 15, 4, "Tidak Pernah", 2, "Menikah", 1),
]

FIELDS = [
    "employee_code", "full_name", "position", "department", "age", "education", "job_level",
    "monthly_income", "overtime", "job_satisfaction", "environment_satisfaction", "work_life_balance",
    "years_at_company", "distance_from_home", "business_travel", "years_since_last_promotion",
    "marital_status", "num_companies_worked",
]


def employee_dicts() -> list[dict]:
    rows = []
    for row in EMPLOYEES:
        item = dict(zip(FIELDS, row))
        slug = item["full_name"].lower().replace(" ", ".")
        item["email"] = f"{slug}@retainhr.co.id"
        item["is_active"] = True
        rows.append(item)
    return rows


HR_ADMINS = [
    {
        "hr_id": "HR-001",
        "name": "Yasinta Desty Natalia",
        "title": "HR Analytics Manager",
        "email": "harahapyasinta@student.esaunggul.ac.id",
        "password": "admin123",
    },
]

RETENTION_TREND = [
    {"order": 1, "month": "Jun", "retention": 86.0, "turnover": 14.0},
    {"order": 2, "month": "Jul", "retention": 86.5, "turnover": 13.5},
    {"order": 3, "month": "Agu", "retention": 85.2, "turnover": 14.8},
    {"order": 4, "month": "Sep", "retention": 87.1, "turnover": 12.9},
    {"order": 5, "month": "Okt", "retention": 87.6, "turnover": 12.4},
    {"order": 6, "month": "Nov", "retention": 88.3, "turnover": 11.7},
]
