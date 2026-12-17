-- ============================================================================
-- RetainHR — PostgreSQL Schema & Seed Script
-- Database: turnover_employee
-- ============================================================================
-- LANGKAH 1: Buat database terlebih dahulu (jalankan sekali di pgAdmin / psql):
--   CREATE DATABASE turnover_employee;
--
-- LANGKAH 2: Hubungkan / pilih database "turnover_employee", lalu copy-paste
--            dan jalankan seluruh query di bawah ini.
-- ============================================================================

-- 1. Tabel Pengguna HR Admin (Login)
CREATE TABLE IF NOT EXISTS users (
    id              SERIAL PRIMARY KEY,
    name            VARCHAR(120) NOT NULL,
    email           VARCHAR(150) NOT NULL UNIQUE,
    password_hash   VARCHAR(128) NOT NULL,
    role            VARCHAR(100) NOT NULL DEFAULT 'HR Analytics Manager',
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 2. Tabel Pengaturan Ambang Batas Risiko Random Forest
CREATE TABLE IF NOT EXISTS app_settings (
    id                      INT PRIMARY KEY CHECK (id = 1),
    high_risk_threshold     DOUBLE PRECISION NOT NULL DEFAULT 0.65,
    medium_risk_threshold   DOUBLE PRECISION NOT NULL DEFAULT 0.35,
    updated_at              TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 3. Tabel Karyawan (Atribut Standar Dataset IBM HR Attrition)
CREATE TABLE IF NOT EXISTS employees (
    id                          VARCHAR(32) PRIMARY KEY,
    name                        VARCHAR(120) NOT NULL,
    role                        VARCHAR(120) NOT NULL,
    department                  VARCHAR(80) NOT NULL,
    age                         INT NOT NULL,
    monthly_income              INT NOT NULL,
    over_time                   BOOLEAN NOT NULL DEFAULT FALSE,
    job_satisfaction            INT NOT NULL CHECK (job_satisfaction BETWEEN 1 AND 4),
    environment_satisfaction    INT NOT NULL CHECK (environment_satisfaction BETWEEN 1 AND 4),
    work_life_balance           INT NOT NULL CHECK (work_life_balance BETWEEN 1 AND 4),
    years_at_company            INT NOT NULL DEFAULT 0,
    years_since_last_promotion  INT NOT NULL DEFAULT 0,
    distance_from_home          INT NOT NULL DEFAULT 1,
    num_companies_worked        INT NOT NULL DEFAULT 0,
    job_level                   INT NOT NULL CHECK (job_level BETWEEN 1 AND 5),
    education_level             VARCHAR(30) NOT NULL DEFAULT 'S1',
    marital_status              VARCHAR(30) NOT NULL DEFAULT 'Menikah',
    business_travel             VARCHAR(30) NOT NULL DEFAULT 'travelRarely',
    performance_rating          INT NOT NULL DEFAULT 3 CHECK (performance_rating BETWEEN 1 AND 4),
    created_at                  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at                  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 4. Tabel Riwayat Prediksi Turnover Random Forest
CREATE TABLE IF NOT EXISTS prediction_history (
    id                      VARCHAR(64) PRIMARY KEY,
    employee_id             VARCHAR(32) NULL REFERENCES employees(id) ON DELETE SET NULL,
    employee_name           VARCHAR(120) NOT NULL,
    department              VARCHAR(80) NOT NULL,
    probability             DOUBLE PRECISION NOT NULL,
    trees_voting_turnover   INT NOT NULL,
    risk_level              VARCHAR(16) NOT NULL CHECK (risk_level IN ('low', 'medium', 'high')),
    top_factors_json        JSONB NOT NULL DEFAULT '[]'::jsonb,
    recommendations_json    JSONB NOT NULL DEFAULT '[]'::jsonb,
    input_snapshot_json     JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at              TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 5. Tabel Tren Bulanan Retensi vs Turnover (Grafik Dashboard)
CREATE TABLE IF NOT EXISTS monthly_turnover_trends (
    id              SERIAL PRIMARY KEY,
    month_order     INT NOT NULL UNIQUE,
    month_label     VARCHAR(16) NOT NULL,
    turnover_rate   DOUBLE PRECISION NOT NULL,
    retention_rate  DOUBLE PRECISION NOT NULL
);

-- 6. Tabel Metadata & Evaluasi Model Random Forest
CREATE TABLE IF NOT EXISTS model_metadata (
    id              INT PRIMARY KEY CHECK (id = 1),
    model_name      VARCHAR(100) NOT NULL,
    version         VARCHAR(32) NOT NULL,
    n_estimators    INT NOT NULL,
    max_depth       INT NOT NULL,
    criterion       VARCHAR(50) NOT NULL,
    dataset_name    VARCHAR(120) NOT NULL,
    total_samples   INT NOT NULL,
    accuracy        DOUBLE PRECISION NOT NULL,
    precision_score DOUBLE PRECISION NOT NULL,
    recall_score    DOUBLE PRECISION NOT NULL,
    f1_score        DOUBLE PRECISION NOT NULL,
    roc_auc         DOUBLE PRECISION NOT NULL,
    confusion_tn    INT NOT NULL,
    confusion_fp    INT NOT NULL,
    confusion_fn    INT NOT NULL,
    confusion_tp    INT NOT NULL
);

-- 7. Tabel Feature Importance Global (Top 8 Fitur IBM HR)
CREATE TABLE IF NOT EXISTS model_feature_importances (
    id                  SERIAL PRIMARY KEY,
    rank_order          INT NOT NULL UNIQUE,
    feature_name        VARCHAR(120) NOT NULL,
    importance_percent  DOUBLE PRECISION NOT NULL,
    description         TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_employees_department ON employees(department);
CREATE INDEX IF NOT EXISTS idx_prediction_history_created_at ON prediction_history(created_at DESC);

-- ============================================================================
-- SEED DATA AWAL (Idempotent — aman dijalankan ulang)
-- ============================================================================

-- Akun HR Admin Demo:
-- Email    : harahapyasinta@student.esaunggul.ac.id
-- Password : admin123 (SHA-256 hex)
INSERT INTO users (name, email, password_hash, role)
VALUES (
    'Yasinta Desty Natalia',
    'harahapyasinta@student.esaunggul.ac.id',
    '240be518fabd2724ddb6f04eeb1da5967448d7e831c08c8fa822809f74c720a9',
    'HR Analytics Manager'
)
ON CONFLICT (email) DO NOTHING;

-- Pengaturan Ambang Batas Default
INSERT INTO app_settings (id, high_risk_threshold, medium_risk_threshold)
VALUES (1, 0.65, 0.35)
ON CONFLICT (id) DO NOTHING;

-- 15 Data Karyawan Sampel (IBM HR Attrition)
INSERT INTO employees (
    id, name, role, department, age, monthly_income, over_time,
    job_satisfaction, environment_satisfaction, work_life_balance,
    years_at_company, years_since_last_promotion, distance_from_home,
    num_companies_worked, job_level, education_level, marital_status,
    business_travel, performance_rating
) VALUES
    ('EMP-101', 'Dimas Pratama', 'Backend Engineer', 'Engineering', 26, 7500000, TRUE, 1, 2, 1, 1, 1, 24, 3, 2, 'S1', 'Lajang', 'travelRarely', 3),
    ('EMP-102', 'Nadia Kusuma', 'Account Executive', 'Sales', 25, 6200000, TRUE, 2, 1, 2, 1, 1, 19, 4, 1, 'S1', 'Lajang', 'travelFrequently', 3),
    ('EMP-103', 'Bagus Santoso', 'Operations Supervisor', 'Operations', 31, 8200000, TRUE, 2, 2, 1, 2, 2, 22, 3, 2, 'D3', 'Menikah', 'travelFrequently', 3),
    ('EMP-104', 'Siti Rahmawati', 'Senior Financial Analyst', 'Finance', 36, 16500000, FALSE, 4, 4, 3, 7, 2, 8, 1, 3, 'S2', 'Menikah', 'nonTravel', 4),
    ('EMP-105', 'Rizky Hidayat', 'Mobile Developer', 'Engineering', 29, 12000000, TRUE, 3, 3, 2, 3, 3, 15, 2, 2, 'S1', 'Menikah', 'travelRarely', 4),
    ('EMP-106', 'Ayu Lestari', 'People Operations Specialist', 'HR', 33, 11500000, FALSE, 4, 3, 4, 5, 1, 5, 2, 2, 'S1', 'Menikah', 'nonTravel', 3),
    ('EMP-107', 'Fajar Nugroho', 'Regional Sales Lead', 'Sales', 34, 13800000, TRUE, 2, 3, 2, 4, 4, 14, 3, 3, 'S1', 'Menikah', 'travelFrequently', 3),
    ('EMP-108', 'Putri Maharani', 'QA Engineer', 'Engineering', 27, 9500000, FALSE, 3, 4, 3, 3, 1, 11, 1, 2, 'S1', 'Lajang', 'nonTravel', 3),
    ('EMP-109', 'Hendra Wijaya', 'Engineering Manager', 'Engineering', 41, 26000000, FALSE, 4, 4, 3, 9, 2, 9, 2, 4, 'S2', 'Menikah', 'travelRarely', 4),
    ('EMP-110', 'Dewi Anggraini', 'Supply Chain Analyst', 'Operations', 24, 5800000, TRUE, 2, 2, 2, 1, 1, 25, 2, 1, 'S1', 'Lajang', 'travelRarely', 3),
    ('EMP-111', 'Kevin Tanoto', 'Tax & Compliance Officer', 'Finance', 30, 11200000, FALSE, 3, 3, 3, 4, 2, 12, 2, 2, 'S1', 'Menikah', 'nonTravel', 3),
    ('EMP-112', 'Tari Wulandari', 'Talent Acquisition Lead', 'HR', 35, 14500000, FALSE, 4, 3, 4, 6, 2, 7, 2, 3, 'S2', 'Menikah', 'travelRarely', 4),
    ('EMP-113', 'Arif Kurniawan', 'Field Sales Representative', 'Sales', 28, 6800000, TRUE, 1, 2, 2, 2, 2, 21, 4, 1, 'D3', 'Lajang', 'travelFrequently', 3),
    ('EMP-114', 'Maya Puspita', 'DevOps Engineer', 'Engineering', 32, 17200000, TRUE, 3, 3, 2, 4, 2, 10, 2, 3, 'S1', 'Menikah', 'nonTravel', 4),
    ('EMP-115', 'Budi Hartono', 'Warehouse Coordinator', 'Operations', 39, 9800000, FALSE, 3, 3, 4, 8, 3, 6, 1, 2, 'SMA/SMK', 'Menikah', 'nonTravel', 3)
ON CONFLICT (id) DO NOTHING;

-- Tren Retensi vs Turnover 6 Bulan Terakhir
INSERT INTO monthly_turnover_trends (month_order, month_label, turnover_rate, retention_rate)
VALUES
    (1, 'Jun', 15.8, 84.2),
    (2, 'Jul', 14.9, 85.1),
    (3, 'Agu', 16.4, 83.6),
    (4, 'Sep', 14.2, 85.8),
    (5, 'Okt', 13.5, 86.5),
    (6, 'Nov', 12.8, 87.2)
ON CONFLICT (month_order) DO NOTHING;

-- Metadata Evaluasi Model Random Forest v2.1
INSERT INTO model_metadata (
    id, model_name, version, n_estimators, max_depth, criterion,
    dataset_name, total_samples, accuracy, precision_score,
    recall_score, f1_score, roc_auc, confusion_tn, confusion_fp,
    confusion_fn, confusion_tp
) VALUES (
    1, 'Random Forest Classifier', 'v2.1', 100, 12, 'Gini Impurity',
    'IBM HR Attrition (Split 80/20)', 1470, 89.5, 84.2,
    81.6, 82.9, 0.91, 238, 14, 17, 25
)
ON CONFLICT (id) DO NOTHING;

-- Top 8 Feature Importance
INSERT INTO model_feature_importances (rank_order, feature_name, importance_percent, description)
VALUES
    (1, 'OverTime (Lembur)', 21.4, 'Intensitas kerja lembur merupakan pemicu utama kelelahan.'),
    (2, 'MonthlyIncome (Gaji)', 18.7, 'Kesesuaian kompensasi terhadap level jabatan & pasar.'),
    (3, 'YearsAtCompany (Masa Kerja)', 13.5, 'Karyawan < 2 tahun cenderung memiliki mobilitas lebih tinggi.'),
    (4, 'Age (Usia)', 11.8, 'Kelompok usia muda lebih aktif mencari eksplorasi karier.'),
    (5, 'JobSatisfaction', 10.6, 'Skor kepuasan terhadap peran & tanggung jawab harian.'),
    (6, 'WorkLifeBalance', 9.2, 'Keseimbangan antara beban kerja dan kehidupan pribadi.'),
    (7, 'DistanceFromHome', 7.9, 'Jarak tempuh komuter harian memengaruhi retensi jangka panjang.'),
    (8, 'YearsSinceLastPromotion', 6.9, 'Stagnasi jenjang karier mendorong pencarian peluang baru.')
ON CONFLICT (rank_order) DO NOTHING;

-- 3 Riwayat Prediksi Awal
INSERT INTO prediction_history (
    id, employee_id, employee_name, department, probability,
    trees_voting_turnover, risk_level, top_factors_json, recommendations_json,
    input_snapshot_json
) VALUES
(
    'PRED-SEED-101', 'EMP-101', 'Dimas Pratama', 'Engineering', 0.76, 76, 'high',
    '[{"featureName":"Status Lembur (OverTime)","displayValue":"Ya (Aktif)","impactScore":0.52,"isRiskIncreasing":true},{"featureName":"Kepuasan Kerja","displayValue":"1 / 4","impactScore":0.38,"isRiskIncreasing":true}]'::jsonb,
    '["Redistribusi beban kerja dan batasi jam lembur berlebih untuk menekan kelelahan (burnout).","Jadwalkan sesi 1-on-1 stay interview dengan manajer & HRBP untuk menggali hambatan kepuasan kerja."]'::jsonb,
    '{"id":"EMP-101","name":"Dimas Pratama","role":"Backend Engineer","department":"Engineering","age":26,"monthlyIncome":7500000,"overTime":true,"jobSatisfaction":1,"environmentSatisfaction":2,"workLifeBalance":1,"yearsAtCompany":1,"yearsSinceLastPromotion":1,"distanceFromHome":24,"numCompaniesWorked":3,"jobLevel":2,"educationLevel":"S1","maritalStatus":"Lajang","businessTravel":"travelRarely","performanceRating":3}'::jsonb
),
(
    'PRED-SEED-102', 'EMP-102', 'Nadia Kusuma', 'Sales', 0.78, 78, 'high',
    '[{"featureName":"Status Lembur (OverTime)","displayValue":"Ya (Aktif)","impactScore":0.52,"isRiskIncreasing":true},{"featureName":"Kepuasan Lingkungan","displayValue":"1 / 4","impactScore":0.27,"isRiskIncreasing":true}]'::jsonb,
    '["Redistribusi beban kerja dan batasi jam lembur berlebih untuk menekan kelelahan (burnout).","Pertimbangkan kebijakan kerja hybrid/fleksibel (WFH 2 hari/minggu) untuk meringankan beban komuter."]'::jsonb,
    '{"id":"EMP-102","name":"Nadia Kusuma","role":"Account Executive","department":"Sales","age":25,"monthlyIncome":6200000,"overTime":true,"jobSatisfaction":2,"environmentSatisfaction":1,"workLifeBalance":2,"yearsAtCompany":1,"yearsSinceLastPromotion":1,"distanceFromHome":19,"numCompaniesWorked":4,"jobLevel":1,"educationLevel":"S1","maritalStatus":"Lajang","businessTravel":"travelFrequently","performanceRating":3}'::jsonb
),
(
    'PRED-SEED-105', 'EMP-105', 'Rizky Hidayat', 'Engineering', 0.44, 44, 'medium',
    '[{"featureName":"Status Lembur (OverTime)","displayValue":"Ya (Aktif)","impactScore":0.52,"isRiskIncreasing":true},{"featureName":"Work-Life Balance","displayValue":"2 / 4","impactScore":0.11,"isRiskIncreasing":true}]'::jsonb,
    '["Redistribusi beban kerja dan batasi jam lembur berlebih untuk menekan kelelahan (burnout).","Susun rencana pengembangan karier (Individual Development Plan) dan evaluasi kesiapan promosi."]'::jsonb,
    '{"id":"EMP-105","name":"Rizky Hidayat","role":"Mobile Developer","department":"Engineering","age":29,"monthlyIncome":12000000,"overTime":true,"jobSatisfaction":3,"environmentSatisfaction":3,"workLifeBalance":2,"yearsAtCompany":3,"yearsSinceLastPromotion":3,"distanceFromHome":15,"numCompaniesWorked":2,"jobLevel":2,"educationLevel":"S1","maritalStatus":"Menikah","businessTravel":"travelRarely","performanceRating":4}'::jsonb
)
ON CONFLICT (id) DO NOTHING;

-- ============================================================================
-- MODUL ADMIN: TABEL MASTER DEPARTEMEN (Tambahan untuk Kelola Data Master)
-- ============================================================================
CREATE TABLE IF NOT EXISTS departments (
    id          SERIAL PRIMARY KEY,
    name        VARCHAR(80) NOT NULL UNIQUE,
    description VARCHAR(200) NOT NULL DEFAULT '',
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

INSERT INTO departments (name, description) VALUES
    ('Engineering', 'Pengembangan perangkat lunak, DevOps, dan QA'),
    ('Sales', 'Penjualan produk, akuisisi klien, dan manajemen akun'),
    ('Operations', 'Operasional harian, logistik, dan rantai pasok'),
    ('Finance', 'Keuangan, akuntansi, pajak, dan kepatuhan'),
    ('HR', 'Manajemen SDM, rekrutmen, dan retensi karyawan')
ON CONFLICT (name) DO NOTHING;
