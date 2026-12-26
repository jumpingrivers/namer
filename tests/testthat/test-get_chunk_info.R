context("test-get_chunk_info")

test_that("get_chunk_info works", {
  file <- system.file("examples", "example1.Rmd", package = "namer")
  lines <- readLines(file)
  output <- get_chunk_info(lines)
  testthat::expect_is(output, "data.frame")

  expected <- structure(list(language = c("r", "r", "python"),
                             name = c("setup", NA, NA),
                             options = c(", include=FALSE", "", ", echo=FALSE"),
                             index = c(8L, 18L, 26L)),
                        row.names = c(NA, -3L),
                        class = c("tbl_df", "tbl", "data.frame"))

  testthat::expect_equal(output, expected)

  testthat::expect_null(get_chunk_info(""))
})

test_that("get_chunk_info reads Quarto in-cell YAML labels", {
  lines <- c(
    "---",
    "title: test",
    "---",
    "",
    "```{r}",
    "#| label: r-chunk",
    "1 + 1",
    "```",
    "",
    "```{r}",
    "#| echo: false",
    "#| label: \"quoted-r\"",
    "2 + 2",
    "```",
    "",
    "```{r}",
    "#| echo: false",
    "x <- \"#| label: not-a-label\"",
    "```",
    "",
    "```{mermaid}",
    "%%| label: mermaid-chunk",
    "flowchart LR",
    "  A --> B",
    "```",
    "",
    "```{ojs}",
    "//| label: ojs-chunk",
    "x = 1",
    "```"
  )

  output <- get_chunk_info(lines)
  testthat::expect_equal(output$language, c("r", "r", "r", "mermaid", "ojs"))
  testthat::expect_equal(output$name, c("r-chunk", "quoted-r", NA, "mermaid-chunk", "ojs-chunk"))
  testthat::expect_equal(output$index, c(5L, 10L, 16L, 21L, 27L))
})
