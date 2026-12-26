context("test-unname_dir_chunks")

tmp = tempdir()

test_that("renaming works for a dir", {
  temp_dir = tmp
  fs::dir_copy(system.file("examples", package = "namer"), temp_dir)
  fs::file_delete(file.path(temp_dir, "examples", "example4.Rmd"))
  unname_dir_chunks(file.path(temp_dir, "examples"))
  lines = readLines(file.path(temp_dir, "examples", "example1.Rmd"))
  chunk_info = get_chunk_info(lines)
  expect_true(all(is.na(chunk_info$name[2:nrow(chunk_info)])))


  lines = readLines(file.path(temp_dir, "examples", "example2.Rmd"))
  chunk_info = get_chunk_info(lines)
  expect_true(all(is.na(chunk_info$name[2:nrow(chunk_info)])))

  fs::dir_delete(temp_dir)
})

test_that("unname_dir_chunks removes Quarto in-cell YAML labels in .qmd files", {
  work_dir <- tempfile("namer-unname-dir-qmd-")
  dir.create(work_dir)
  on.exit(unlink(work_dir, recursive = TRUE), add = TRUE)

  qmd_path <- file.path(work_dir, "post.qmd")
  writeLines(c(
    "```{r}",
    "#| label: setup",
    "1 + 1",
    "```",
    "",
    "```{r}",
    "#| label: post-1",
    "2 + 2",
    "```",
    "",
    "```{mermaid}",
    "%%| label: post-2",
    "flowchart LR",
    "  A --> B",
    "```",
    "",
    "```{ojs}",
    "//| label: post-3",
    "x = 1",
    "```"
  ), qmd_path)

  unname_dir_chunks(work_dir)
  chunk_info <- get_chunk_info(readLines(qmd_path))
  expect_equal(chunk_info$name, c("setup", NA, NA, NA))
})

unlink(tmp)
