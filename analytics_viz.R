# ==============================================================================
# COMP 036 R Programming Final Project
# Student Performance & Academic Analytics System
#
# File:   analytics_viz.R
# Owner:  Jyeshua Rey L. Velasco
# Branch: VelascoJyeshua
# ==============================================================================

# ------------------------------------------------------------------------------
# 1. Constants & Helpers
# ------------------------------------------------------------------------------
AV_PASS_THRESHOLD <- 75
AV_BAR_PLOT_FILE <- "passed_failed_by_program.png"
AV_SCATTER_PLOT_FILE <- "attendance_vs_final_average.png"

#' Validate that records can be used for analytics and plotting.
#'
#' @param records Candidate student_records data.frame.
#' @return Invisibly TRUE; stops with an informative error otherwise.
av_validate_records <- function(records) {
  if (!is.data.frame(records)) {
    stop("`records` must be a data.frame.", call. = FALSE)
  }

  required <- c("Program", "FinalAverage", "AttendanceRate")
  missing_cols <- setdiff(required, names(records))
  if (length(missing_cols) > 0L) {
    stop(
      sprintf(
        "`records` is missing required column(s): %s.",
        paste(missing_cols, collapse = ", ")
      ),
      call. = FALSE
    )
  }

  if (!is.numeric(records$FinalAverage)) {
    stop("`records$FinalAverage` must be numeric.", call. = FALSE)
  }

  if (!is.numeric(records$AttendanceRate)) {
    stop("`records$AttendanceRate` must be numeric.", call. = FALSE)
  }

  invisible(TRUE)
}

#' Return a clean program label for each record.
#'
#' @param program_values Program column from student_records.
#' @return Character vector with blank/missing programs labelled "Unknown".
av_normalize_program <- function(program_values) {
  programs <- trimws(as.character(program_values))
  programs[is.na(programs) | !nzchar(programs)] <- "Unknown"
  programs
}

#' Format a numeric statistic for console display.
#'
#' @param value Numeric scalar (may be NA).
#' @param digits Number of decimal places.
#' @return Formatted string, or "N/A" for missing values.
av_format_number <- function(value, digits = 2L) {
  if (length(value) == 0L || is.na(value) || !is.finite(value)) {
    return("N/A")
  }
  sprintf(paste0("%.", digits, "f"), value)
}

#' Format a passing-rate percentage for console display.
#'
#' @param value Numeric percentage scalar (may be NA).
#' @return Formatted string such as "66.67%", or "N/A" for missing values.
av_format_percent <- function(value) {
  if (length(value) == 0L || is.na(value) || !is.finite(value)) {
    return("N/A")
  }
  sprintf("%.2f%%", value)
}

#' Compute summary statistics for one vector of FinalAverage values.
#'
#' Handles empty input and single-record groups (where sd() is undefined).
#'
#' @param final_avg Numeric vector of FinalAverage values.
#' @return Named list of summary statistics.
av_group_stats <- function(final_avg) {
  clean <- final_avg[!is.na(final_avg)]
  n <- length(clean)
  passed <- if (n > 0L) sum(clean >= AV_PASS_THRESHOLD) else 0L
  failed <- if (n > 0L) sum(clean < AV_PASS_THRESHOLD) else 0L

  list(
    Records     = n,
    Mean        = if (n > 0L) mean(clean) else NA_real_,
    Median      = if (n > 0L) stats::median(clean) else NA_real_,
    SD          = if (n > 1L) stats::sd(clean) else NA_real_,
    Highest     = if (n > 0L) max(clean) else NA_real_,
    Lowest      = if (n > 0L) min(clean) else NA_real_,
    PassingRate = if (n > 0L) (passed / n) * 100 else NA_real_,
    Passed      = as.integer(passed),
    Failed      = as.integer(failed)
  )
}

#' Compute overall and per-program descriptive statistics.
#'
#' @param records Existing 10-column student_records data.frame.
#' @return List with `overall` and `by_program` (a data.frame).
av_summarize_records <- function(records) {
  av_validate_records(records)

  overall <- av_group_stats(records$FinalAverage)
  programs <- av_normalize_program(records$Program)

  by_program <- if (nrow(records) == 0L) {
    data.frame(
      Program     = character(0L),
      Records     = integer(0L),
      Mean        = numeric(0L),
      Median      = numeric(0L),
      SD          = numeric(0L),
      Highest     = numeric(0L),
      Lowest      = numeric(0L),
      PassingRate = numeric(0L),
      Passed      = integer(0L),
      Failed      = integer(0L),
      stringsAsFactors = FALSE
    )
  } else {
    program_levels <- sort(unique(programs))
    rows <- lapply(program_levels, function(program_name) {
      stats <- av_group_stats(records$FinalAverage[programs == program_name])
      data.frame(
        Program     = program_name,
        Records     = stats$Records,
        Mean        = stats$Mean,
        Median      = stats$Median,
        SD          = stats$SD,
        Highest     = stats$Highest,
        Lowest      = stats$Lowest,
        PassingRate = stats$PassingRate,
        Passed      = stats$Passed,
        Failed      = stats$Failed,
        stringsAsFactors = FALSE
      )
    })
    out <- do.call(rbind, rows)
    rownames(out) <- NULL
    out
  }

  list(overall = overall, by_program = by_program)
}

#' Display a formatted summary statistics table.
#'
#' @param summary_list Result from av_summarize_records().
#' @return Invisibly returns summary_list.
print_summary_statistics <- function(summary_list) {
  overall <- summary_list$overall
  by_program <- summary_list$by_program

  cat("\n======================================================\n")
  cat(" Summary Statistics\n")
  cat("======================================================\n")
  cat("--- Overall ---\n")
  cat(sprintf("Records                : %d\n", overall$Records))
  cat(sprintf("Mean FinalAverage      : %s\n", av_format_number(overall$Mean)))
  cat(sprintf("Median FinalAverage    : %s\n", av_format_number(overall$Median)))
  cat(sprintf("Std. Deviation         : %s\n", av_format_number(overall$SD)))
  cat(sprintf("Highest FinalAverage   : %s\n", av_format_number(overall$Highest)))
  cat(sprintf("Lowest FinalAverage    : %s\n", av_format_number(overall$Lowest)))
  cat(sprintf(
    "Passing Rate (%%)       : %s (%d Passed / %d Failed)\n",
    av_format_percent(overall$PassingRate),
    overall$Passed,
    overall$Failed
  ))

  cat("\n--- By Program ---\n")
  if (nrow(by_program) == 0L) {
    cat("No program groups available.\n")
  } else {
    display <- data.frame(
      Program          = by_program$Program,
      Records          = by_program$Records,
      Mean             = vapply(by_program$Mean, av_format_number, character(1L)),
      Median           = vapply(by_program$Median, av_format_number, character(1L)),
      SD               = vapply(by_program$SD, av_format_number, character(1L)),
      Highest          = vapply(by_program$Highest, av_format_number, character(1L)),
      Lowest           = vapply(by_program$Lowest, av_format_number, character(1L)),
      `Passing Rate`   = vapply(by_program$PassingRate, av_format_percent, character(1L)),
      check.names = FALSE,
      stringsAsFactors = FALSE
    )
    print(display, row.names = FALSE)
  }
  cat("======================================================\n")

  invisible(summary_list)
}

# ------------------------------------------------------------------------------
# 2. Summary Statistics Module
# ------------------------------------------------------------------------------

#' Compute and print summary statistics for the student records.
#'
#' Displays overall and per-program Mean, Median, Standard Deviation (sd()),
#' Highest/Lowest FinalAverage, and Passing Rate (%). Handles a 0-record table
#' and single-record groups without error.
#'
#' @param records Existing 10-column student_records data.frame.
#' @return Invisibly returns a list with `overall` and `by_program` statistics.
show_summary_statistics <- function(records) {
  av_validate_records(records)

  if (nrow(records) == 0L) {
    cat("\n--- Summary Statistics ---\n")
    cat("No student records available. Add or load records first.\n")
    return(invisible(NULL))
  }

  summary_list <- av_summarize_records(records)
  print_summary_statistics(summary_list)
  invisible(summary_list)
}

# ------------------------------------------------------------------------------
# 3. ggplot2 Visualizations
# ------------------------------------------------------------------------------

#' Build the grouped bar chart of Passed vs. Failed counts by Program.
#'
#' @param records Existing 10-column student_records data.frame.
#' @return A ggplot object.
build_bar_chart <- function(records) {
  plot_data <- data.frame(
    Program = av_normalize_program(records$Program),
    Remarks = ifelse(records$FinalAverage >= AV_PASS_THRESHOLD, "Passed", "Failed"),
    stringsAsFactors = FALSE
  )
  plot_data <- plot_data[!is.na(records$FinalAverage), , drop = FALSE]

  programs <- sort(unique(plot_data$Program))
  remarks_levels <- c("Passed", "Failed")

  # Ensure every Program x Remarks combination appears, including zero counts
  bar_data <- expand.grid(
    Program = programs,
    Remarks = remarks_levels,
    stringsAsFactors = FALSE
  )
  counts <- dplyr::count(plot_data, Program, Remarks, name = "StudentCount")
  bar_data <- merge(bar_data, counts, by = c("Program", "Remarks"), all.x = TRUE, sort = FALSE)
  bar_data$StudentCount[is.na(bar_data$StudentCount)] <- 0L
  bar_data$Program <- factor(bar_data$Program, levels = programs)
  bar_data$Remarks <- factor(bar_data$Remarks, levels = remarks_levels)

  max_count <- max(bar_data$StudentCount)
  y_breaks <- pretty(c(0, max_count), n = 5)

  ggplot2::ggplot(
    bar_data,
    ggplot2::aes(x = Program, y = StudentCount, fill = Remarks)
  ) +
    ggplot2::geom_col(
      position = ggplot2::position_dodge(width = 0.75),
      width = 0.70
    ) +
    ggplot2::geom_text(
      ggplot2::aes(label = StudentCount),
      position = ggplot2::position_dodge(width = 0.75),
      vjust = -0.4,
      size = 3.6
    ) +
    ggplot2::scale_fill_manual(
      values = c(Passed = "#2E7D32", Failed = "#C62828"),
      drop = FALSE
    ) +
    ggplot2::scale_y_continuous(
      breaks = y_breaks,
      limits = c(0, max_count * 1.15),
      expand = ggplot2::expansion(mult = c(0, 0.01))
    ) +
    ggplot2::labs(
      title = "Passed vs. Failed Students by Program",
      x = "Program",
      y = "Number of Students",
      fill = "Remarks",
      caption = sprintf("Total records: %d", nrow(plot_data))
    ) +
    ggplot2::theme_minimal(base_size = 12) +
    ggplot2::theme(
      plot.title = ggplot2::element_text(face = "bold"),
      panel.grid.minor = ggplot2::element_blank()
    )
}

#' Build the scatter plot of AttendanceRate vs. FinalAverage with trendline.
#'
#' @param records Existing 10-column student_records data.frame.
#' @return A ggplot object.
build_scatter_plot <- function(records) {
  plot_data <- data.frame(
    AttendanceRate = records$AttendanceRate,
    FinalAverage   = records$FinalAverage,
    Remarks        = factor(
      ifelse(records$FinalAverage >= AV_PASS_THRESHOLD, "Passed", "Failed"),
      levels = c("Passed", "Failed")
    ),
    stringsAsFactors = FALSE
  )
  plot_data <- plot_data[
    !is.na(plot_data$AttendanceRate) & !is.na(plot_data$FinalAverage),
    ,
    drop = FALSE
  ]

  can_draw_trendline <- nrow(plot_data) >= 2L &&
    length(unique(plot_data$AttendanceRate)) >= 2L

  plot <- ggplot2::ggplot(
    plot_data,
    ggplot2::aes(x = AttendanceRate, y = FinalAverage, color = Remarks)
  ) +
    ggplot2::geom_point(size = 3, alpha = 0.85) +
    ggplot2::scale_color_manual(
      values = c(Passed = "#2E7D32", Failed = "#C62828"),
      drop = FALSE
    ) +
    ggplot2::labs(
      title = "Attendance Rate vs. Final Average",
      subtitle = if (can_draw_trendline) {
        "Linear regression trendline"
      } else {
        "Trendline requires at least 2 records with distinct AttendanceRate values"
      },
      x = "Attendance Rate (%)",
      y = "Final Average",
      color = "Remarks",
      caption = sprintf("Total records: %d", nrow(plot_data))
    ) +
    ggplot2::theme_minimal(base_size = 12) +
    ggplot2::theme(
      plot.title = ggplot2::element_text(face = "bold"),
      panel.grid.minor = ggplot2::element_blank()
    )

  if (can_draw_trendline) {
    plot <- plot +
      ggplot2::geom_smooth(
        method = "lm",
        formula = y ~ x,
        se = nrow(plot_data) > 2L,
        color = "#37474F",
        fill = "#90A4AE",
        linewidth = 0.9,
        alpha = 0.20
      )
  }

  plot
}

#' Generate ggplot2 visualizations and save them to the output directory.
#'
#' Saves two PNG files:
#'   1. passed_failed_by_program.png  - grouped bar chart of Passed vs. Failed
#'      counts by Program.
#'   2. attendance_vs_final_average.png - scatter plot with regression
#'      trendline comparing AttendanceRate vs. FinalAverage.
#'
#' @param records Existing 10-column student_records data.frame.
#' @param output_dir Directory where plot image files will be saved.
#' @return Invisibly returns a character vector of saved file paths.
generate_and_save_plots <- function(records, output_dir = "outputs") {
  av_validate_records(records)

  if (nrow(records) == 0L) {
    cat("\n--- Visualizations ---\n")
    cat("No student records available. Add or load records first.\n")
    return(invisible(character(0L)))
  }

  if (!dir.exists(output_dir)) {
    dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
  }

  if (!any(!is.na(records$FinalAverage))) {
    cat("\n--- Visualizations ---\n")
    cat("No valid FinalAverage values available to plot.\n")
    return(invisible(character(0L)))
  }

  bar_path <- file.path(output_dir, AV_BAR_PLOT_FILE)
  scatter_path <- file.path(output_dir, AV_SCATTER_PLOT_FILE)

  bar_plot <- build_bar_chart(records)
  scatter_plot <- build_scatter_plot(records)

  ggplot2::ggsave(
    filename = bar_path,
    plot = bar_plot,
    width = 8,
    height = 5,
    dpi = 300,
    bg = "white"
  )

  ggplot2::ggsave(
    filename = scatter_path,
    plot = scatter_plot,
    width = 8,
    height = 5,
    dpi = 300,
    bg = "white"
  )

  cat("\n--- Visualizations ---\n")
  cat(sprintf("Saved bar chart    : %s\n", bar_path))
  cat(sprintf("Saved scatter plot : %s\n", scatter_path))

  invisible(c(bar_path, scatter_path))
}
