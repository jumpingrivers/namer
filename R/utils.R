# not elegant, given a part of a header,
# transform it into the row of a tibble
transform_params <- function(params) {
  params_string <- try(eval(parse(text = paste("alist(", quote_label(params), ")"))),
               silent = TRUE)

  if (inherits(params_string, "try-error")) {
    params <- sub(" ", ", ", params)
    params_string <- eval(parse(text = paste("alist(", quote_label(params), ")")))
  }

  label <- parse_label(params_string[[1]])

  tibble::tibble(language = label$language,
                 name = label$name,
                 options = sub(params_string[[1]], "", params))
}

parse_label <- function(label) {
  language_name <- sub(" ", "\\/", label)
  language_name <- unlist(strsplit(language_name, "\\/"))

  if (length(language_name) == 1) {
    tibble::tibble(language = trimws(language_name[1]),
                   name = NA)
  } else {
    tibble::tibble(language = trimws(language_name[1]),
                   name = trimws(language_name[2]))
  }
}

# from a chunk header
# to a tibble with language, name, option, option values
parse_chunk_header <- function(chunk_header) {
  # remove boundaries
  chunk_header <- gsub("```\\{", "", chunk_header)
  chunk_header <- gsub("\\}", "", chunk_header)

  # parse each part
  transform_params(chunk_header)

}

yaml_comment_prefix = function(language) {
  switch(
    tolower(language),
    mermaid = "%%|",
    ojs = "//|",
    dot = "//|",
    "#|"
  )
}

parse_yaml_label_value = function(raw_val) {
  val = trimws(raw_val)
  if (!nzchar(val)) {
    return(NA_character_)
  }
  if (grepl('^"[^"]*"(\\s+#.*)?$', val)) {
    val = sub('^"([^"]*)".*$', "\\1", val)
  } else if (grepl("^'[^']*'(\\s+#.*)?$", val)) {
    val = sub("^'([^']*)'.*$", "\\1", val)
  } else {
    val = trimws(sub("\\s+#.*$", "", val))
  }
  if (!nzchar(val)) {
    return(NA_character_)
  }
  val
}

find_yaml_label = function(chunk_header_index, lines) {
  n_lines = length(lines)
  if (chunk_header_index >= n_lines) {
    return(list(name = NA_character_, label_index = NA_integer_))
  }

  for (i in seq.int(chunk_header_index + 1L, n_lines)) {
    line = lines[i]
    if (grepl("^```", line)) {
      break
    }
    if (grepl("^\\s*$", line)) {
      next
    }
    if (grepl("^\\s*(#|%%|//)\\|", line)) {
      m = regexec("^\\s*(?:#|%%|//)\\|\\s*label\\s*:\\s*(.*)$", line, perl = TRUE)
      parts = regmatches(line, m)[[1]]
      if (length(parts) >= 2L) {
        label_val = parse_yaml_label_value(parts[2])
        if (!is.na(label_val)) {
          return(list(name = label_val, label_index = i))
        }
      }
      next
    }
    break
  }

  list(name = NA_character_, label_index = NA_integer_)
}

digest_chunk_header <- function(chunk_header_index,
                                lines) {
  # parse the chunk header
  chunk_info <- parse_chunk_header(
    lines[chunk_header_index])
  yaml_info = find_yaml_label(chunk_header_index, lines)
  header_named = !is.na(chunk_info$name)

  if (!header_named && !is.na(yaml_info$name)) {
    chunk_info$name = yaml_info$name
  }

  # keep index
  chunk_info$index <- chunk_header_index
  chunk_info$label_index = yaml_info$label_index
  chunk_info$header_named = header_named

  chunk_info
}

# helper to go from tibble with chunk info
# to header to write in R Markdown
re_write_headers <- function(info_df) {
  info_df %>%
    dplyr::group_by(.data$index) %>%
    dplyr::summarise(
      label_part = dplyr::if_else(
        !is.na(.data$name[1]) & nzchar(.data$name[1]),
        paste0(" ", .data$name[1]),
        ""
      ),
      line = glue::glue(
        "```{(language[1])(label_part)(options)}",
        .open = "(",
        .close = ")"
      )
    ) %>%
    dplyr::select("index", "line")
}

insert_yaml_labels = function(lines, info_df) {
  ordered = info_df[order(info_df$index, decreasing = TRUE), , drop = FALSE]
  for (row_i in seq_len(nrow(ordered))) {
    idx = ordered$index[row_i]
    label_line = paste0(
      yaml_comment_prefix(ordered$language[row_i]),
      " label: ",
      ordered$name[row_i]
    )
    lines = append(lines, label_line, after = idx)
  }
  lines
}

get_chunk_details = function(lines) {
  # find which lines are chunk starts
  chunk_header_indices = which(grepl("^```\\{[a-zA-Z0-9]", lines))

  # null if no chunks
  if (length(chunk_header_indices) == 0L) {
    return(NULL)
  }
  # parse these chunk headers
  purrr::map_df(chunk_header_indices,
                digest_chunk_header,
                lines)
}

# helper to create a data.frame of chunk info
get_chunk_info = function(lines) {
  info = get_chunk_details(lines)
  if (is.null(info)) {
    return(NULL)
  }
  dplyr::select(info, "language", "name", "options", "index")
}

# from knitr
# https://github.com/yihui/knitr/blob/2b3e617a700f6d236e22873cfff6cbc3568df568/R/parser.R#L148
# quote the chunk label if necessary
quote_label = function(x) {
  x = gsub("^\\s*,?", "", x)
  if (grepl('^\\s*[^\'"](,|\\s*$)', x)) {
    # <<a,b=1>>= ---> <<'a',b=1>>=
    x = gsub('^\\s*([^\'"])(,|\\s*$)', "'\\1'\\2", x)
  } else if (grepl('^\\s*[^\'"](,|[^=]*(,|\\s*$))', x)) {
    # <<abc,b=1>>= ---> <<'abc',b=1>>=
    x = gsub('^\\s*([^\'"][^=]*)(,|\\s*$)', "'\\1'\\2", x)
  }
  x
}

# from knitr:::escape_latex()
clean_latex_special_characters <- function(x, newlines = FALSE, spaces = FALSE) {
  x <- gsub("\\\\", "-", x)
  x <- gsub("([#$%&_{}])", "-", x)
  x <- gsub("\\\\textbackslash", "-", x)
  x <- gsub("~", "-", x)
  x <- gsub("\\^", "-", x)
  x <- gsub("(?<!\n)\n(?!\n)", "-", x, perl = TRUE)
  x <- gsub("  ", "-", x)
  x <- gsub("\\s", "-", x)
  x <- gsub("[-]{2,}", "-", x)
  x
}



globalVariables(".data")
