# ==============================================================================
# COMP 036 R Programming Final Project
# Student Performance & Academic Analytics System
#
# File:   crud_filter_update_delete.R
# Owner:  Jen Patrick G. Nataba
# Branch: NatabaJenPatrick
# ==============================================================================

#' Search and filter student records by Program or Remarks.
#'
#' @param records Existing 10-column student_records data.frame.
#' @return Invisibly returns a data.frame containing the matched records
#'   (matching the 10-column schema).
search_filter_records <- function(records) {
  message("TODO [NatabaJenPatrick]: Implement search_filter_records(records).")
  invisible(records[0L, , drop = FALSE])
}

#' Update MidtermGrade and/or FinalExamGrade for an existing student record.
#'
#' Pure function: do NOT use `<<-`. Recalculate FinalAverage and Remarks.
#'
#' @param records Existing 10-column student_records data.frame.
#' @return Updated 10-column student_records data.frame (or `records`
#'   unchanged if not found / cancelled / invalid).
update_student_grades <- function(records) {
  message("TODO [NatabaJenPatrick]: Implement update_student_grades(records).")
  records
}

#' Delete a student record by StudentId.
#'
#' Pure function: do NOT use `<<-`.
#'
#' @param records Existing 10-column student_records data.frame.
#' @return Updated 10-column student_records data.frame (or `records`
#'   unchanged if not found / cancelled).
delete_student_record <- function(records) {
  message("TODO [NatabaJenPatrick]: Implement delete_student_record(records).")
  records
}
