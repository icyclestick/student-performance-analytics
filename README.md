# Student Performance & Academic Analytics System

A console-based R Programming final project for **COMP 036** that manages student academic records, supports full CRUD operations, provides CSV persistence, and generates summary statistics and `ggplot2` visualizations.

## Team, Branches, and File Ownership

| Member | Branch | File(s) | Responsibilities |
| --- | --- | --- | --- |
| Aisaiah Francis G. Alidio | `AlidioAisaiah` | `main.R` | Entry point, package checks, menu loop, pure-function validation, CSV save/load |
| Ashley Nicole S. Fullero | `FulleroAshley` | `crud_create_read.R` | Add student record (`C`) and view all records (`R`) |
| Jen Patrick G. Nataba | `NatabaJenPatrick` | `crud_filter_update_delete.R` | Search/filter records, update grades (`U`), and delete record (`D`) |
| Jyeshua Rey L. Velasco | `VelascoJyeshua` | `analytics_viz.R` | Summary statistics and `ggplot2` plot generation |

## Shared Data Model (`student_records`)

The application initializes an empty 0-row, 10-column `data.frame`:

| # | Column | Class | Rules / Description |
| ---: | --- | --- | --- |
| 1 | `StudentId` | `integer` | Unique, auto-increment starting at `2026001` |
| 2 | `FullName` | `character` | Non-empty string |
| 3 | `Program` | `character` | Degree program (e.g., `BSIT`, `BSCS`, `BSIS`) |
| 4 | `YearLevel` | `integer` | `1` to `4` |
| 5 | `MidtermGrade` | `numeric` | `0.00` to `100.00` |
| 6 | `FinalExamGrade` | `numeric` | `0.00` to `100.00` |
| 7 | `AttendanceRate` | `numeric` | `0.0` to `100.0` |
| 8 | `FinalAverage` | `numeric` | `(MidtermGrade * 0.40) + (FinalExamGrade * 0.60)` |
| 9 | `Remarks` | `character` | `"Passed"` if `FinalAverage >= 75.00`, else `"Failed"` |
| 10 | `DateRecorded` | `Date` | `Sys.Date()` |

> **Note:** Normalized column names (`StudentId` and `AttendanceRate`) are used consistently across all modules and CSV files.

## Getting Started

### 1. Clone the Repository

```bash
git clone https://github.com/icyclestick/student-performance-analytics.git
cd student-performance-analytics
```

### 2. Install Required Packages

In R or RStudio:

```r
install.packages(c("dplyr", "ggplot2"))
```

### 3. Run the Application

Make sure your working directory is the repository root, then run:

```r
source("main.R")
```

To load the functions without immediately launching the interactive menu loop:

```bash
SKIP_APP_START=1 Rscript -e 'source("main.R")'
```

## Git Workflow & Coding Rules

- Work only on your own `LastNameFirst` branch (e.g., `AlidioAisaiah`, `FulleroAshley`, `NatabaJenPatrick`, `VelascoJyeshua`).
- Do **not** commit directly to `main`; open a Pull Request into `main` when ready.
- Edit only your assigned module file unless coordinating a shared change.
- Keep module functions **pure** with respect to `student_records`: accept `records` as an argument and return the updated `data.frame`. Do **not** use the super-assignment operator (`<<-`).
