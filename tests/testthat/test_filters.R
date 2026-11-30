library(rhdf5)

test_that("Tests for filters work", {
  dcpl <- H5Pcreate(type = "H5P_DATASET_CREATE")

  ## default DCPL has no filters set
  expect_false(nzchar(.h5checkFilters(dcpl)))

  ## deflate fitlers should always be available
  H5Pset_deflate(dcpl, level = 6)
  expect_false(nzchar(.h5checkFilters(dcpl)))

  H5Pclose(dcpl)
})

test_that("Filters can be listed from a dataset or its creation property list", {
  path <- withr::local_tempfile(fileext = ".h5")
  h5createFile(path)
  h5createDataset(path, "data", dims = c(4L, 4L), chunk = c(2L, 2L))

  dcpl <- H5Pcreate(type = "H5P_DATASET_CREATE")
  withr::defer(H5Pclose(dcpl))
  expect_identical(h5getFilters(dcpl), list())

  fid <- H5Fopen(path, flags = "H5F_ACC_RDONLY")
  withr::defer(H5Fclose(fid))
  did <- H5Dopen(fid, "data")
  withr::defer(H5Dclose(did))
  pid <- H5Dget_create_plist(did)
  withr::defer(H5Pclose(pid))
  filters <- h5getFilters(did)
  expect_identical(filters, h5getFilters(pid))
  expect_identical(filters, list(H5Pget_filter(pid, 1L), H5Pget_filter(pid, 2L)))
  expect_identical(vapply(filters, `[[`, character(1), 2L), c("shuffle", "deflate"))
  expect_identical(.h5checkFilters(did), "")
})

test_that("Missing filters are identified", {
  dcpl <- H5Pcreate(type = "H5P_DATASET_CREATE")

  ## lots of things to mock here!
  local_mocked_bindings(
    H5Pget_nfilters = function(h5plist) 1,
    H5Pall_filters_avail = function(h5plist) 0,
    H5Pget_filter = function(h5plist, index) list(404, "foo_filter"),
    H5Zfilter_avail = function(filter_id) FALSE
  )

  expect_match(
    .h5checkFilters(dcpl),
    "Missing filters: foo_filter",
    fixed = TRUE
  )

  H5Pclose(dcpl)
})
