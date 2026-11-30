#' List the filters used by an HDF5 dataset
#'
#' @param h5id An open dataset or dataset creation property list, as an
#'   [H5IdComponent-class] object.
#' @returns A list in filter pipeline order, with one entry per filter as
#'   returned by [H5Pget_filter()]. A dataset without filters gives an empty
#'   list.
#' @seealso [H5Dget_create_plist()], [H5Pget_nfilters()]
#' @export
h5getFilters <- function(h5id) {
  if (H5Iget_type(h5id) == "H5I_DATASET") {
    pid <- H5Dget_create_plist(h5id)
    on.exit(H5Pclose(pid))
  } else {
    pid <- h5checktypeAndPLC(h5id, "H5P_DATASET_CREATE")
  }

  lapply(seq_len(H5Pget_nfilters(pid)), function(i) H5Pget_filter(pid, i))
}

.h5checkFilters <- function(h5id) {
  filters <- h5getFilters(h5id)
  available <- vapply(filters, function(filter) {
    H5Zfilter_avail(filter_id = filter[[1L]])
  }, logical(1))
  if (all(available)) {
    return("")
  }

  missing <- vapply(filters[!available], `[[`, character(1), 2L)
  paste0(
    "Unable to read dataset.\nNot all required filters available.\n",
    "Missing filters: ", paste(missing, collapse = " ")
  )
}
