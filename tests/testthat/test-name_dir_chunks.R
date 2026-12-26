context("test-name_dir_chunks")

tmp <- tempdir()

test_that("renaming works for a dir", {
  temp_dir <- tmp
  fs::dir_copy(system.file("examples", package = "namer"),
               temp_dir)
  fs::file_delete(file.path(temp_dir, "examples", "example4.Rmd"))
  name_dir_chunks(file.path(temp_dir, "examples"))
  lines <- readLines(file.path(temp_dir, "examples", "example1.Rmd"))
  chunk_info <- get_chunk_info(lines)
  expect_true(all(chunk_info$name != ""))


  lines <- readLines(file.path(temp_dir, "examples", "example2.Rmd"))
  chunk_info <- get_chunk_info(lines)
  expect_true(all(chunk_info$name != ""))

  fs::dir_delete(temp_dir)
})

test_that("name_dir_chunks supports Quarto in-cell YAML labels", {
  work_dir <- tempfile("namer-dir-qmd-")
  dir.create(work_dir)
  on.exit(unlink(work_dir, recursive = TRUE), add = TRUE)

  qmd_path <- file.path(work_dir, "post.qmd")
  writeLines(c(
    "```{r}",
    "1 + 1",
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

  name_dir_chunks(work_dir, quarto = TRUE)
  lines <- readLines(qmd_path)
  chunk_info <- get_chunk_info(lines)

  expect_equal(chunk_info$name, c("post-1", "post-2", "post-3"))
  expect_equal(lines[2], "#| label: post-1")
  expect_equal(lines[7], "%%| label: post-2")
  expect_equal(lines[13], "//| label: post-3")
})

unlink(tmp)
