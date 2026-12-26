context("test-name_chunks")

tmp <- tempdir()

test_that("LaTeX special characters are succesfully replaced in filenames", {

  bad_filename <- "11-12-2018_The-%-of-$-on-this-&-that"

  fixed_filename <- clean_latex_special_characters(bad_filename)

  expect_false(grepl("([#$%&_{}])|\\s|~|\\^|[-]{2,}", paste0(fixed_filename, "")))

})

test_that("renaming works", {
  temp_file_path <- file.path(tmp, "test.Rmd")

  file.copy(system.file("examples", "example1.Rmd", package = "namer"),
            temp_file_path)
  name_chunks(temp_file_path)
  lines <- readLines(temp_file_path)
  chunk_info <- get_chunk_info(lines)
  expect_true(all(
    chunk_info$name != ""))
  file.remove(temp_file_path)
})

test_that("renaming with prefix works", {
  temp_file_path <- file.path(tmp, "test.Rmd")

  file.copy(system.file("examples", "example1.Rmd", package = "namer"),
            temp_file_path)
  name_chunks(temp_file_path, prefix = "my-prefix")
  lines <- readLines(temp_file_path)
  chunk_info <- get_chunk_info(lines)
  expect_true(all(grepl("my-prefix", chunk_info$name[-1])))
  file.remove(temp_file_path)
})

test_that("unnaming is advised when needed", {
  temp_file_path <- file.path(tmp, "example4.Rmd")

  file.copy(system.file("examples", "example4.Rmd", package = "namer"),
            temp_file_path)

  expect_error(name_chunks(temp_file_path))
  file.remove(temp_file_path)
})

test_that("name_chunks writes Quarto in-cell YAML labels for R, mermaid, and ojs", {
  work_dir <- tempfile("namer-qmd-")
  dir.create(work_dir)
  on.exit(unlink(work_dir, recursive = TRUE), add = TRUE)

  qmd_path <- file.path(work_dir, "mixed.qmd")
  writeLines(c(
    "---",
    "title: Mixed engines",
    "---",
    "",
    "```{r}",
    "#| label: existing-r",
    "1 + 1",
    "```",
    "",
    "```{r}",
    "#| echo: false",
    "2 + 2",
    "```",
    "",
    "```{mermaid}",
    "flowchart LR",
    "  A --> B",
    "```",
    "",
    "```{ojs}",
    "x = 1",
    "```"
  ), qmd_path)

  name_chunks(qmd_path, quarto = TRUE)
  lines <- readLines(qmd_path)
  chunk_info <- get_chunk_info(lines)

  expect_equal(chunk_info$name, c("existing-r", "mixed-1", "mixed-2", "mixed-3"))
  expect_equal(lines[11], "#| label: mixed-1")
  expect_equal(lines[12], "#| echo: false")
  expect_equal(lines[17], "%%| label: mixed-2")
  expect_equal(lines[23], "//| label: mixed-3")

  # Running again should not modify already named chunks
  name_chunks(qmd_path, quarto = TRUE)
  expect_identical(readLines(qmd_path), lines)
})

test_that("name_chunks with unname = TRUE and quarto = TRUE rewrites labels cleanly", {
  work_dir <- tempfile("namer-qmd-unname-")
  dir.create(work_dir)
  on.exit(unlink(work_dir, recursive = TRUE), add = TRUE)

  qmd_path <- file.path(work_dir, "doc.qmd")
  writeLines(c(
    "```{r}",
    "#| label: setup",
    "x <- 1",
    "```",
    "",
    "```{r old-label}",
    "y <- 2",
    "```"
  ), qmd_path)

  name_chunks(qmd_path, unname = TRUE, quarto = TRUE)
  lines <- readLines(qmd_path)
  chunk_info <- get_chunk_info(lines)

  expect_equal(chunk_info$name, c("setup", "doc-1"))
  expect_equal(lines[2], "#| label: setup")
  expect_equal(lines[6], "```{r}")
  expect_equal(lines[7], "#| label: doc-1")
})

unlink(tmp)
