# ==============================================================================
# COMP 036 R Programming Final Project
# Student Performance & Academic Analytics System
#
# File:   main.R
# Owner:  Aisaiah Francis G. Alidio (Project Lead)
# Branch: AlidioAisaiah
# ==============================================================================

# ------------------------------------------------------------------------------
# 1. Dependency Check & Loading
# ------------------------------------------------------------------------------
REQUIRED_PACKAGES <- c("dplyr", "ggplot2")
missing_packages <- REQUIRED_PACKAGES[
  !vapply(REQUIRED_PACKAGES, requireNamespace, logical(1L), quietly = TRUE)
]

if (length(missing_packages) > 0L) {
  stop(
    sprintf(
      "Missing required package(s): %s.\nInstall them with:\n  install.packages(c(%s))",
      paste(missing_packages, collapse = ", "),
      paste(sprintf('"%s"', missing_packages), collapse = ", ")
    ),
    call. = FALSE
  )
}

suppressPackageStartupMessages({
  library(dplyr)
  library(ggplot2)
})

# ------------------------------------------------------------------------------
# 2. Constants & Shared Schema
# ------------------------------------------------------------------------------
DEFAULT_CSV_PATH <- file.path("data", "student_records.csv")
DEFAULT_OUTPUT_DIR <- "outputs"

REQUIRED_COLUMNS <- c(
  "StudentId",
  "FullName",
  "Program",
  "YearLevel",
  "MidtermGrade",
  "FinalExamGrade",
  "AttendanceRate",
  "FinalAverage",
  "Remarks",
  "DateRecorded"
)

if (!dir.exists("data")) {
  dir.create("data", recursive = TRUE, showWarnings = FALSE)
}
if (!dir.exists(DEFAULT_OUTPUT_DIR)) {
  dir.create(DEFAULT_OUTPUT_DIR, recursive = TRUE, showWarnings = FALSE)
}

# ------------------------------------------------------------------------------
# 3. Data Model Initialization & Validation
# ------------------------------------------------------------------------------

#' Initialize an empty student_records data.frame with the exact 10-col schema.
#'
#' @return A 0-row, 10-column data.frame.
init_student_records <- function() {
  data.frame(
    StudentId      = integer(0L),
    FullName       = character(0L),
    Program        = character(0L),
    YearLevel      = integer(0L),
    MidtermGrade   = numeric(0L),
    FinalExamGrade = numeric(0L),
    AttendanceRate = numeric(0L),
    FinalAverage   = numeric(0L),
    Remarks        = character(0L),
    DateRecorded   = as.Date(character(0L)),
    stringsAsFactors = FALSE
  )
}

#' Source teammate module files from the repository root.
#'
#' @return Invisible TRUE on success.
load_modules <- function() {
  module_files <- c(
    "crud_create_read.R",
    "crud_filter_update_delete.R",
    "analytics_viz.R"
  )

  missing_files <- module_files[!file.exists(module_files)]
  if (length(missing_files) > 0L) {
    stop(
      sprintf(
        "Missing module file(s): %s.\nPlease run main.R from the repository root directory (current working directory: %s).",
        paste(missing_files, collapse = ", "),
        getwd()
      ),
      call. = FALSE
    )
  }

  for (mod in module_files) {
    source(mod, local = FALSE)
  }

  invisible(TRUE)
}

#' Validate a data.frame returned by a CRUD module function.
#'
#' Enforces pure-function returns without using `<<-`. If invalid, prints a
#' warning and returns the provided fallback data.frame unchanged.
#'
#' @param result Candidate object returned by a module function.
#' @param fallback Existing valid student_records data.frame to keep on error.
#' @return Valid 10-column data.frame (either `result` or `fallback`).
validate_returned_records <- function(result, fallback) {
  if (!is.data.frame(result)) {
    warning(
      "Module function did not return a data.frame. Keeping previous records.",
      call. = FALSE
    )
    return(fallback)
  }

  if (!identical(names(result), REQUIRED_COLUMNS)) {
    warning(
      sprintf(
        "Returned data.frame columns do not match the required schema.\nExpected: %s\nReceived: %s\nKeeping previous records.",
        paste(REQUIRED_COLUMNS, collapse = ", "),
        paste(names(result), collapse = ", ")
      ),
      call. = FALSE
    )
    return(fallback)
  }

  result
}

# ------------------------------------------------------------------------------
# 4. CSV Persistence
# ------------------------------------------------------------------------------

#' Save student records to a CSV file.
#'
#' @param records A 10-column student_records data.frame.
#' @param file_path Destination CSV path.
#' @return Invisible file_path.
save_records_csv <- function(records, file_path = DEFAULT_CSV_PATH) {
  if (!is.data.frame(records) || !identical(names(records), REQUIRED_COLUMNS)) {
    stop("Cannot save: records must be a valid 10-column student_records data.frame.", call. = FALSE)
  }

  parent_dir <- dirname(file_path)
  if (!dir.exists(parent_dir)) {
    dir.create(parent_dir, recursive = TRUE, showWarnings = FALSE)
  }

  out <- records
  out$DateRecorded <- if (nrow(out) > 0L) {
    format(as.Date(out$DateRecorded), "%Y-%m-%d")
  } else {
    character(0L)
  }

  write.csv(out, file = file_path, row.names = FALSE)
  cat(sprintf("Saved %d record(s) to '%s'.\n", nrow(records), file_path))
  invisible(file_path)
}

#' Strictly parse an integer column from character values.
#'
#' @param values Character vector.
#' @param col_name Column name for error messages.
#' @return Integer vector.
parse_strict_integer <- function(values, col_name) {
  if (any(is.na(values)) || any(!nzchar(trimws(values)))) {
    stop(sprintf("Invalid CSV: column '%s' contains missing or empty value(s).", col_name), call. = FALSE)
  }

  trimmed <- trimws(values)
  if (any(!grepl("^[+-]?[0-9]+$", trimmed))) {
    stop(sprintf("Invalid CSV: column '%s' contains non-integer value(s).", col_name), call. = FALSE)
  }

  parsed <- suppressWarnings(as.integer(trimmed))
  if (any(is.na(parsed))) {
    stop(sprintf("Invalid CSV: column '%s' could not be coerced to integer.", col_name), call. = FALSE)
  }

  parsed
}

#' Strictly parse a numeric column from character values.
#'
#' @param values Character vector.
#' @param col_name Column name for error messages.
#' @return Numeric vector.
parse_strict_numeric <- function(values, col_name) {
  if (any(is.na(values)) || any(!nzchar(trimws(values)))) {
    stop(sprintf("Invalid CSV: column '%s' contains missing or empty value(s).", col_name), call. = FALSE)
  }

  parsed <- suppressWarnings(as.numeric(trimws(values)))
  if (any(is.na(parsed)) || any(!is.finite(parsed))) {
    stop(sprintf("Invalid CSV: column '%s' contains non-numeric or non-finite value(s).", col_name), call. = FALSE)
  }

  parsed
}

#' Strictly parse a non-empty character column.
#'
#' @param values Character vector.
#' @param col_name Column name for error messages.
#' @return Character vector.
parse_strict_character <- function(values, col_name) {
  if (any(is.na(values)) || any(!nzchar(trimws(values)))) {
    stop(sprintf("Invalid CSV: column '%s' contains missing or empty value(s).", col_name), call. = FALSE)
  }

  values
}

#' Strictly parse DateRecorded values using YYYY-MM-DD with MM/DD/YYYY fallback.
#'
#' @param values Character vector.
#' @param col_name Column name for error messages.
#' @return Date vector.
parse_strict_date <- function(values, col_name) {
  if (any(is.na(values)) || any(!nzchar(trimws(values)))) {
    stop(sprintf("Invalid CSV: column '%s' contains missing or empty value(s).", col_name), call. = FALSE)
  }

  trimmed <- trimws(values)
  parsed <- as.Date(trimmed, format = "%Y-%m-%d")

  needs_fallback <- is.na(parsed)
  if (any(needs_fallback)) {
    parsed[needs_fallback] <- as.Date(trimmed[needs_fallback], format = "%m/%d/%Y")
  }

  if (any(is.na(parsed))) {
    stop(
      sprintf(
        "Invalid CSV: column '%s' contains invalid date value(s). Expected YYYY-MM-DD or MM/DD/YYYY.",
        col_name
      ),
      call. = FALSE
    )
  }

  parsed
}

#' Load student records from a CSV file with strict schema and type validation.
#'
#' @param file_path Source CSV path.
#' @return A 10-column student_records data.frame, or NULL if the file does not exist.
load_records_csv <- function(file_path = DEFAULT_CSV_PATH) {
  if (!file.exists(file_path)) {
    cat(sprintf("CSV file not found: '%s'.\n", file_path))
    return(NULL)
  }

  raw <- read.csv(
    file = file_path,
    stringsAsFactors = FALSE,
    check.names = FALSE,
    colClasses = "character",
    na.strings = c("", "NA")
  )

  missing_cols <- setdiff(REQUIRED_COLUMNS, names(raw))
  if (length(missing_cols) > 0L) {
    stop(
      sprintf(
        "Invalid CSV: missing required column(s): %s.",
        paste(missing_cols, collapse = ", ")
      ),
      call. = FALSE
    )
  }

  raw <- raw[, REQUIRED_COLUMNS, drop = FALSE]

  if (nrow(raw) == 0L) {
    cat(sprintf("Loaded 0 record(s) from '%s' (header-only CSV).\n", file_path))
    return(init_student_records())
  }

  student_id <- parse_strict_integer(raw$StudentId, "StudentId")
  if (anyDuplicated(student_id) > 0L) {
    dup_ids <- unique(student_id[duplicated(student_id)])
    stop(
      sprintf(
        "Invalid CSV: duplicate StudentId value(s) found: %s.",
        paste(dup_ids, collapse = ", ")
      ),
      call. = FALSE
    )
  }

  records <- data.frame(
    StudentId      = student_id,
    FullName       = parse_strict_character(raw$FullName, "FullName"),
    Program        = parse_strict_character(raw$Program, "Program"),
    YearLevel      = parse_strict_integer(raw$YearLevel, "YearLevel"),
    MidtermGrade   = parse_strict_numeric(raw$MidtermGrade, "MidtermGrade"),
    FinalExamGrade = parse_strict_numeric(raw$FinalExamGrade, "FinalExamGrade"),
    AttendanceRate = parse_strict_numeric(raw$AttendanceRate, "AttendanceRate"),
    FinalAverage   = parse_strict_numeric(raw$FinalAverage, "FinalAverage"),
    Remarks        = parse_strict_character(raw$Remarks, "Remarks"),
    DateRecorded   = parse_strict_date(raw$DateRecorded, "DateRecorded"),
    stringsAsFactors = FALSE
  )

  cat(sprintf("Loaded %d record(s) from '%s'.\n", nrow(records), file_path))
  records
}

# ------------------------------------------------------------------------------
# 5. Console Menu & Application Loop
# ------------------------------------------------------------------------------

#' Display the main interactive console menu.
#'
#' @param record_count Current number of in-memory student records.
print_menu <- function(record_count) {
  cat("\n")
  cat("======================================================\n")
  cat("  Student Performance & Academic Analytics System\n")
  cat("======================================================\n")
  cat(sprintf("Records currently in memory: %d\n", record_count))
  cat("------------------------------------------------------\n")
  cat("[1] Add Student Record\n")
  cat("[2] View All Records\n")
  cat("[3] Search / Filter Records (Program or Remarks)\n")
  cat("[4] Update Student Grades\n")
  cat("[5] Delete Student Record\n")
  cat("[6] Save Records to CSV\n")
  cat("[7] Load Records from CSV\n")
  cat("[8] View Summary Statistics\n")
  cat("[9] Generate & Save ggplot2 Visualizations\n")
  cat("[0] Exit\n")
  cat("------------------------------------------------------\n")
}

#' Launch the interactive console application.
run_app <- function() {
  load_modules()
  student_records <- init_student_records()

  repeat {
    print_menu(nrow(student_records))
    choice <- trimws(readline("Select an option [0-9]: "))

    if (identical(choice, "0")) {
      cat("Exiting Student Performance & Academic Analytics System. Goodbye!\n")
      break
    }

    student_records <- tryCatch(
      switch(
        choice,
        "1" = {
          updated <- add_student_record(student_records)
          validate_returned_records(updated, student_records)
        },
        "2" = {
          view_all_records(student_records)
          student_records
        },
        "3" = {
          search_filter_records(student_records)
          student_records
        },
        "4" = {
          updated <- update_student_grades(student_records)
          validate_returned_records(updated, student_records)
        },
        "5" = {
          updated <- delete_student_record(student_records)
          validate_returned_records(updated, student_records)
        },
        "6" = {
          path_input <- trimws(readline(sprintf("CSV file path [%s]: ", DEFAULT_CSV_PATH)))
          target_path <- if (nzchar(path_input)) path_input else DEFAULT_CSV_PATH
          save_records_csv(student_records, target_path)
          student_records
        },
        "7" = {
          path_input <- trimws(readline(sprintf("CSV file path [%s]: ", DEFAULT_CSV_PATH)))
          source_path <- if (nzchar(path_input)) path_input else DEFAULT_CSV_PATH
          if (nrow(student_records) > 0L) {
            confirm <- tolower(trimws(readline(
              sprintf(
                "Overwrite %d in-memory record(s) with data from '%s'? (y/n): ",
                nrow(student_records),
                source_path
              )
            )))
            if (!identical(confirm, "y") && !identical(confirm, "yes")) {
              cat("Load cancelled. Existing in-memory records preserved.\n")
              student_records
            } else {
              loaded <- load_records_csv(source_path)
              if (is.null(loaded)) student_records else validate_returned_records(loaded, student_records)
            }
          } else {
            loaded <- load_records_csv(source_path)
            if (is.null(loaded)) student_records else validate_returned_records(loaded, student_records)
          }
        },
        "8" = {
          show_summary_statistics(student_records)
          student_records
        },
        "9" = {
          generate_and_save_plots(student_records, output_dir = DEFAULT_OUTPUT_DIR)
          student_records
        },
        {
          cat(sprintf("Invalid option '%s'. Please enter a number from 0 to 9.\n", choice))
          student_records
        }
      ),
      error = function(e) {
        cat(sprintf("Error: %s\n", conditionMessage(e)))
        cat("Operation aborted. Previous in-memory records are unchanged.\n")
        student_records
      }
    )
  }

  invisible(student_records)
}

# ------------------------------------------------------------------------------
# 6. Entry Point Guard
# ------------------------------------------------------------------------------
if (!identical(Sys.getenv("SKIP_APP_START"), "1")) {
  run_app()
}
