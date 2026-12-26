context("test-unname_chunks")

test_that("unname_chunks works in case is.null(chunk_name_prefix) == TRUE", {
  # check arg of tempdir
  skip_if_not_r35()
  skip_if_not(rmarkdown::pandoc_available("1.12.3"))

  temp_file_path <- file.path(tempdir(check = TRUE), "example4.Rmd")

  file.copy(system.file("examples", "example4.Rmd", package = "namer"),
            temp_file_path)
  unname_chunks(temp_file_path)

  lines <- readLines(temp_file_path)
  chunk_info <- get_chunk_info(lines)

  testthat::expect_identical(chunk_info$name[1], "setup")
  testthat::expect_true(all(is.na(chunk_info$name[-1])))

  rendering <- rmarkdown::render(temp_file_path)
  testthat::expect_is(rendering, "character")

  file.remove(temp_file_path)

  basename <- fs::path_ext_remove(temp_file_path)

  file.remove(paste0(basename, ".html"))
})

test_that("unname_chunks works in case is.null(chunk_name_prefix) == FALSE", {
  # check arg of tempdir
  skip_if_not_r35()
  skip_if_not(rmarkdown::pandoc_available("1.12.3"))

  temp_file_path <- file.path(tempdir(check = TRUE), "example4.Rmd")

  file.copy(system.file("examples", "example4.Rmd", package = "namer"),
            temp_file_path)
  unname_chunks(temp_file_path, chunk_name_prefix = "example4")

  lines <- readLines(temp_file_path)
  chunk_info <- get_chunk_info(lines)

  testthat::expect_identical(chunk_info$name[1], "setup")
  testthat::expect_identical(chunk_info$name[6], "sessioninfo")
  testthat::expect_true(all(is.na(chunk_info$name[2:5])))

  rendering <- rmarkdown::render(temp_file_path)
  testthat::expect_is(rendering, "character")

  file.remove(temp_file_path)

  basename <- fs::path_ext_remove(temp_file_path)

  file.remove(paste0(basename, ".html"))
})

test_that("unname_chunks works in case chunk_name_prefix == 'setup' ", {
  # check arg of tempdir
  skip_if_not_r35()
  skip_if_not(rmarkdown::pandoc_available("1.12.3"))

  temp_file_path <- file.path(tempdir(check = TRUE), "example4.Rmd")

  file.copy(system.file("examples", "example4.Rmd", package = "namer"),
            temp_file_path)
  unname_chunks(temp_file_path, chunk_name_prefix = "setup")

  lines <- readLines(temp_file_path)
  chunk_info <- get_chunk_info(lines)

  testthat::expect_identical(chunk_info$name[1], "setup")
  testthat::expect_identical(chunk_info$name[3], "example4-1")
  testthat::expect_identical(chunk_info$name[4], "example4-1-bis")
  testthat::expect_identical(chunk_info$name[6], "sessioninfo")
  testthat::expect_true(all(is.na(chunk_info$name[c(2, 5)])))

  rendering <- rmarkdown::render(temp_file_path)
  testthat::expect_is(rendering, "character")

  file.remove(temp_file_path)

  basename <- fs::path_ext_remove(temp_file_path)

  file.remove(paste0(basename, ".html"))
})

test_that("unname_all_chunks works but gives a warning", {
  # check arg of tempdir
  skip_if_not_r35()

  temp_file_path <- file.path(tempdir(check = TRUE), "example4.Rmd")

  file.copy(system.file("examples", "example4.Rmd", package = "namer"),
            temp_file_path)
  expect_warning(unname_all_chunks(temp_file_path),
                 "please use")

  lines <- readLines(temp_file_path)
  chunk_info <- get_chunk_info(lines)

  testthat::expect_identical(chunk_info$name[1], "setup")
  testthat::expect_true(all(is.na(chunk_info$name[-1])))

}
)

test_that("unname_chunks removes Quarto in-cell YAML labels", {
  work_dir <- tempfile("namer-unname-qmd-")
  dir.create(work_dir)
  on.exit(unlink(work_dir, recursive = TRUE), add = TRUE)

  qmd_path <- file.path(work_dir, "mixed.qmd")
  writeLines(c(
    "```{r}",
    "#| label: setup",
    "x <- 1",
    "```",
    "",
    "```{r}",
    "#| label: mixed-1",
    "#| echo: false",
    "y <- 2",
    "```",
    "",
    "```{mermaid}",
    "%%| label: mixed-2",
    "flowchart LR",
    "  A --> B",
    "```",
    "",
    "```{ojs}",
    "//| label: other-label",
    "z = 3",
    "```"
  ), qmd_path)

  unname_chunks(qmd_path, chunk_name_prefix = "mixed")
  lines <- readLines(qmd_path)
  chunk_info <- get_chunk_info(lines)

  expect_equal(chunk_info$name, c("setup", NA, NA, "other-label"))
  expect_true("#| echo: false" %in% lines)

  unname_chunks(qmd_path)
  lines_all <- readLines(qmd_path)
  chunk_info_all <- get_chunk_info(lines_all)

  expect_equal(chunk_info_all$name, c("setup", NA, NA, NA))
  expect_true("#| label: setup" %in% lines_all)
  expect_false(any(grepl("//\\| label:", lines_all)))
})
