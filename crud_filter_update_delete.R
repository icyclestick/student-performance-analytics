# ==============================================================================
# COMP 036 R Programming Final Project
# Student Performance & Academic Analytics System
#
# File:   crud_filter_update_delete.R
# Owner:  Jen Patrick G. Nataba
# Branch: NatabaJenPatrick
# ==============================================================================

# ------------------------------------------------------------------------------
# Internal Helpers
# ------------------------------------------------------------------------------

#' Read a trimmed line of input from the console.
#'
#' @param prompt_text Prompt string displayed to the user.
#' @return Trimmed character scalar.
read_console_input <- function(prompt_text) {
  trimws(readline(prompt_text))
}

#' Validate that `records` is a data.frame and check whether it has rows.
#'
#' @param records Candidate student_records data.frame.
#' @param empty_message Message printed when `records` has 0 rows.
#' @return Logical TRUE if `records` has at least 1 row, FALSE otherwise.
has_student_records <- function(records, empty_message) {
  if (!is.data.frame(records)) {
    stop("`records` must be a valid student_records data.frame.", call. = FALSE)
  }

  if (nrow(records) == 0L) {
    cat(paste0(empty_message, "\n"))
    return(FALSE)
  }

  TRUE
}

#' Parse a StudentId input string into a positive integer.
#'
#' @param raw_input Trimmed user input string.
#' @return Integer StudentId, or NULL if invalid or empty.
parse_student_id_input <- function(raw_input) {
  if (!nzchar(raw_input)) {
    return(NULL)
  }

  if (!grepl("^[+-]?[0-9]+$", raw_input)) {
    return(NULL)
  }

  parsed <- suppressWarnings(as.integer(raw_input))
  if (is.na(parsed) || parsed <= 0L) {
    return(NULL)
  }

  parsed
}

#' Parse a numeric grade input string within [0, 100].
#'
#' @param raw_input Trimmed user input string.
#' @return Numeric scalar in [0, 100], or NULL if invalid.
parse_grade_input <- function(raw_input) {
  parsed <- suppressWarnings(as.numeric(raw_input))
  if (is.na(parsed) || !is.finite(parsed) || parsed < 0 || parsed > 100) {
    return(NULL)
  }

  parsed
}

#' Print student records in a clean, formatted console table.
#'
#' @param records A 10-column student_records data.frame.
#' @return Invisibly returns `records`.
print_records_table <- function(records) {
  display_df <- data.frame(
    StudentId      = records$StudentId,
    FullName       = records$FullName,
    Program        = records$Program,
    YearLevel      = records$YearLevel,
    MidtermGrade   = sprintf("%.2f", records$MidtermGrade),
    FinalExamGrade = sprintf("%.2f", records$FinalExamGrade),
    AttendanceRate = sprintf("%.1f%%", records$AttendanceRate),
    FinalAverage   = sprintf("%.2f", records$FinalAverage),
    Remarks        = records$Remarks,
    DateRecorded   = format(as.Date(records$DateRecorded), "%Y-%m-%d"),
    stringsAsFactors = FALSE
  )

  print(display_df, row.names = FALSE, right = FALSE)
  invisible(records)
}

#' Prompt for a StudentId and locate its row index in `records`.
#'
#' @param records Existing 10-column student_records data.frame.
#' @param action_label Verb describing the operation (e.g., "update", "delete").
#' @return Integer row index (length 1), or NULL if cancelled, invalid, or not found.
find_record_index_by_id <- function(records, action_label) {
  raw_id <- read_console_input(
    sprintf("Enter StudentId to %s (leave blank to cancel): ", action_label)
  )

  if (!nzchar(raw_id)) {
    cat(sprintf("%s cancelled.\n", tools::toTitleCase(action_label)))
    return(NULL)
  }

  target_id <- parse_student_id_input(raw_id)
  if (is.null(target_id)) {
    cat(sprintf("Invalid StudentId '%s'. %s cancelled.\n", raw_id, tools::toTitleCase(action_label)))
    return(NULL)
  }

  idx <- which(records$StudentId == target_id)
  if (length(idx) == 0L) {
    cat(sprintf("StudentId %d not found.\n", target_id))
    return(NULL)
  }

  idx[1L]
}

# ------------------------------------------------------------------------------
# Public Module Functions
# ------------------------------------------------------------------------------

#' Search and filter student records by Program or Remarks.
#'
#' @param records Existing 10-column student_records data.frame.
#' @return Invisibly returns a data.frame containing the matched records
#'   (matching the 10-column schema).
search_filter_records <- function(records) {
  empty_result <- if (is.data.frame(records)) records[0L, , drop = FALSE] else NULL
  if (!has_student_records(records, "No student records available to search.")) {
    return(invisible(empty_result))
  }

  cat("\n--- Search / Filter Student Records ---\n")
  cat("[1] Filter by Program (e.g., BSIT, BSCS, BSIS)\n")
  cat("[2] Filter by Remarks (Passed / Failed)\n")
  cat("[3] Search by StudentId or FullName\n")
  cat("[0] Cancel\n")

  filter_choice <- read_console_input("Select filter option [0-3]: ")

  if (identical(filter_choice, "0") || !nzchar(filter_choice)) {
    cat("Search cancelled.\n")
    return(invisible(records[0L, , drop = FALSE]))
  }

  matched <- switch(
    filter_choice,
    "1" = {
      available_programs <- sort(unique(records$Program))
      cat(sprintf("Available programs: %s\n", paste(available_programs, collapse = ", ")))
      query <- read_console_input("Enter Program to filter: ")
      if (!nzchar(query)) {
        cat("Empty program filter. Search cancelled.\n")
        return(invisible(records[0L, , drop = FALSE]))
      }
      records[tolower(trimws(records$Program)) == tolower(query), , drop = FALSE]
    },
    "2" = {
      query <- read_console_input("Enter Remarks (Passed / Failed): ")
      normalized <- tolower(query)
      if (!normalized %in% c("passed", "failed")) {
        cat("Invalid Remarks value. Please enter 'Passed' or 'Failed'.\n")
        return(invisible(records[0L, , drop = FALSE]))
      }
      records[tolower(trimws(records$Remarks)) == normalized, , drop = FALSE]
    },
    "3" = {
      query <- read_console_input("Enter StudentId or Name keyword: ")
      if (!nzchar(query)) {
        cat("Empty search query. Search cancelled.\n")
        return(invisible(records[0L, , drop = FALSE]))
      }
      id_val <- parse_student_id_input(query)
      is_match <- grepl(tolower(query), tolower(records$FullName), fixed = TRUE)
      if (!is.null(id_val)) {
        is_match <- is_match | (records$StudentId == id_val)
      }
      records[is_match, , drop = FALSE]
    },
    {
      cat(sprintf("Invalid filter option '%s'.\n", filter_choice))
      return(invisible(records[0L, , drop = FALSE]))
    }
  )

  rownames(matched) <- NULL

  if (nrow(matched) == 0L) {
    cat("No matching student records found.\n")
  } else {
    cat(sprintf("\nFound %d matching record(s):\n", nrow(matched)))
    print_records_table(matched)
  }

  invisible(matched)
}

#' Update MidtermGrade and/or FinalExamGrade for an existing student record.
#'
#' Pure function: do NOT use `<<-`. Recalculate FinalAverage and Remarks.
#'
#' @param records Existing 10-column student_records data.frame.
#' @return Updated 10-column student_records data.frame (or `records`
#'   unchanged if not found / cancelled / invalid).
update_student_grades <- function(records) {
  if (!has_student_records(records, "No student records available to update.")) {
    return(records)
  }

  idx <- find_record_index_by_id(records, "update")
  if (is.null(idx)) {
    return(records)
  }

  current <- records[idx, , drop = FALSE]
  cat(sprintf(
    "\nUpdating grades for [%d] %s (%s, Year %d)\n",
    current$StudentId,
    current$FullName,
    current$Program,
    current$YearLevel
  ))
  cat(sprintf(
    "Current Grades -> Midterm: %.2f | Final Exam: %.2f | Final Average: %.2f (%s)\n",
    current$MidtermGrade,
    current$FinalExamGrade,
    current$FinalAverage,
    current$Remarks
  ))

  midterm_input <- read_console_input(
    sprintf("New MidtermGrade [0.00-100.00] (press Enter to keep %.2f): ", current$MidtermGrade)
  )
  final_input <- read_console_input(
    sprintf("New FinalExamGrade [0.00-100.00] (press Enter to keep %.2f): ", current$FinalExamGrade)
  )

  if (!nzchar(midterm_input) && !nzchar(final_input)) {
    cat("No grade changes entered. Record unchanged.\n")
    return(records)
  }

  new_midterm <- if (nzchar(midterm_input)) {
    parsed <- parse_grade_input(midterm_input)
    if (is.null(parsed)) {
      cat("Invalid MidtermGrade. Must be a number between 0.00 and 100.00. Update cancelled.\n")
      return(records)
    }
    parsed
  } else {
    current$MidtermGrade
  }

  new_final <- if (nzchar(final_input)) {
    parsed <- parse_grade_input(final_input)
    if (is.null(parsed)) {
      cat("Invalid FinalExamGrade. Must be a number between 0.00 and 100.00. Update cancelled.\n")
      return(records)
    }
    parsed
  } else {
    current$FinalExamGrade
  }

  new_average <- round((new_midterm * 0.40) + (new_final * 0.60), 2)
  new_remarks <- if (new_average >= 75.00) "Passed" else "Failed"

  updated <- records
  updated$MidtermGrade[idx]   <- new_midterm
  updated$FinalExamGrade[idx] <- new_final
  updated$FinalAverage[idx]   <- new_average
  updated$Remarks[idx]        <- new_remarks

  cat(sprintf(
    "Updated [%d] %s -> Midterm: %.2f | Final Exam: %.2f | Final Average: %.2f (%s)\n",
    updated$StudentId[idx],
    updated$FullName[idx],
    new_midterm,
    new_final,
    new_average,
    new_remarks
  ))

  updated
}

#' Delete a student record by StudentId.
#'
#' Pure function: do NOT use `<<-`.
#'
#' @param records Existing 10-column student_records data.frame.
#' @return Updated 10-column student_records data.frame (or `records`
#'   unchanged if not found / cancelled).
delete_student_record <- function(records) {
  if (!has_student_records(records, "No student records available to delete.")) {
    return(records)
  }

  idx <- find_record_index_by_id(records, "delete")
  if (is.null(idx)) {
    return(records)
  }

  target <- records[idx, , drop = FALSE]
  cat("\nRecord selected for deletion:\n")
  print_records_table(target)

  confirm <- tolower(read_console_input(
    sprintf("Are you sure you want to delete StudentId %d (%s)? (y/n): ", target$StudentId, target$FullName)
  ))

  if (!identical(confirm, "y") && !identical(confirm, "yes")) {
    cat("Deletion cancelled. Record preserved.\n")
    return(records)
  }

  updated <- records[-idx, , drop = FALSE]
  rownames(updated) <- NULL

  cat(sprintf("Deleted student record for StudentId %d (%s).\n", target$StudentId, target$FullName))
  updated
}
