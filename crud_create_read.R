# ==============================================================================
# COMP 036 R Programming Final Project
# Student Performance & Academic Analytics System
#
# File:   crud_create_read.R
# Owner:  Ashley Nicole S. Fullero
# Branch: FulleroAshley
# ==============================================================================

#' Add a new student record to the records data.frame.
#'
#' Pure function: do NOT use `<<-`.
#'
#' @param records Existing 10-column student_records data.frame.
#' @return Updated 10-column student_records data.frame with the new record
#'   appended (or `records` unchanged if cancelled / invalid).
add_student_record <- function(records) {
  message("TODO [FulleroAshley]: Implement add_student_record(records).")
  records
}

#' Display all student records in a readable console format.
#'
#' @param records Existing 10-column student_records data.frame.
#' @return Invisibly returns `records`.
view_all_records <- function(records) {
  message("TODO [FulleroAshley]: Implement view_all_records(records).")
  invisible(records)
}
