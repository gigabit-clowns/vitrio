# Dependencies

Where the sources of the dependencies are, how they are built, found and
pinned, and what each one is needed by.

## The sources in third_party

The sources of every dependency that a build of vitrio compiles are in the
repository, in `third_party/`. Each is a git submodule, at the commit of a
release tag, which `.gitmodules` names as the submodule's `branch`. Nothing
in `third_party/` is edited by hand.

Boost is one submodule per library it needs, at the same release, in
`third_party/boost/libs/`: the libraries asked for and the ones they need in
turn, `headers` included, with Boost's CMake as the submodule `tools/cmake`:
36 submodules in all. `third_party/boost/CMakeLists.txt` is the root file of
Boost's superproject, which reads the version from Boost.Config. A Boost
release that makes a library need another stops the configure, naming the
missing `Boost::` target, until its submodule is added.

A clone needs the submodules: `git submodule update --init --depth 1`.
With the depth, only the pinned commit of each is fetched, some 80 MB in
all. `.gitmodules` marks them `shallow = true`, but without `--depth 1` git
still fetches the history behind a commit that is not the tip of its
repository's default branch, some 500 MB, and `git clone
--recurse-submodules --shallow-submodules` does so for some of them.
`actions/checkout` passes the depth. Nothing is downloaded when the project
is configured or built.

The source distribution carries them, without their tests, documentation
and examples, so it builds with nothing downloaded either. scikit-build-core
leaves out what an ignore file names, and the ignore files of vitrio and of
the dependencies name files that the dependencies track, such as zlib's
`zconf.h` and zstd's `build/cmake`. So `pyproject.toml` includes
`third_party/` whole and negates in that include what it excludes. A
directory that a dependency builds from whatever its options say, as
Highway does with `hwy/tests`, is included again there by name.

## Built or found

Every dependency is built with vitrio by default, static, from its sources
in `third_party/`, and ends up inside its library. Turning
`VITRIO_USE_SYSTEM_DEPENDENCIES` on finds them all installed instead, with
`find_package`, as a distribution or conda builds vitrio. Turning on
`VITRIO_USE_SYSTEM_<DEP>` does that for one of them. `cmake_dependent_option`
declares those toggles, so that the global one forces the others on. The
names follow CMake's own `CMAKE_USE_SYSTEM_LIBRARY_<NAME>`, and leave
`VITRIO_BUILD_*` to the parts of vitrio itself.

A dependency is a branch where it is used, in `CMakeLists.txt` for the
library, in `tests/CMakeLists.txt` for the tests and in
`benchmarks/CMakeLists.txt` for the benchmarks. Built, it is a call to
`vitrio_add_<dep>()` with the directory of its sources. Found, it is the
`find_package` call, with the oldest version that works. Each
`vitrio_add_<dep>()` has a module of its own in `cmake/modules/`, reads
nothing but its arguments, sets the options of the dependency in its own
scope, and adds it through `vitrio_add_dependency()`. That declares it to
FetchContent with its `SOURCE_DIR`, and stops the configure, naming the
command to run, when the submodule is not checked out. Through FetchContent,
a project that embeds vitrio keeps control: the first declaration of a name
wins, and `FETCHCONTENT_SOURCE_DIR_<NAME>` points one at other sources. A
new dependency gets a toggle, a branch, a module and a submodule.

No `CMakeLists.txt`, and no module one includes, calls a package manager,
includes a dependency provider or downloads anything. Whoever builds may
add such a step from outside: a toolchain file, or
`CMAKE_PROJECT_TOP_LEVEL_INCLUDES`, on the command line or in a preset of
their own.

An established library provides a platform service, as Boost does the file
system and the mapping of a file. Code written here does not replace one to
shorten the list of dependencies.

## Updates

Renovate moves each submodule to the newest release tag of its repository,
through `renovate.json`. A tag carries no release date, so an update does
not wait the 14 days the rest of the configuration asks for. Only tags that
are versions count, so release candidates, development snapshots and the
oldest tags of zstd are passed over. liburing and Boost name their tags
after themselves, and have a rule each; every Boost library moves in one
pull request.

## What each one is needed by

| Dependency | Needed by |
|---|---|
| Threads | The library, privately |
| Boost 1.70 or newer: Filesystem, Interprocess, ContainerHash, Optional | The library, privately. Interprocess maps the files |
| spdlog 1.4 or newer | The library, privately and header only, for its log |
| libtiff 4.5 or newer | The library, privately, for the TIFF and EER formats. Not needed with `-DVITRIO_ENABLE_TIFF=OFF` |
| liburing 2.0 or newer | The library, privately and on Linux only, for the queue of file reads through io_uring. Not needed with `-DVITRIO_ENABLE_IO_URING=OFF`. It installs no CMake package, so it is found with pkg-config. It has no CMake build either: built, its own configure script is run into the build tree, which needs a POSIX shell and make |
| Google Highway 1.2.0 or newer | The library, privately, for the half precision loops of the strided transfer, compiled once per instruction set. 1.2.0 is the first release that names every target the build may be asked for. Not needed with `-DVITRIO_ENABLE_SIMD=OFF` |
| zlib | libtiff, for Deflate compression, the ZARR format, for its zlib and gzip codecs, and the MRC files compressed with gzip. Built before libtiff and c-blosc, it is the one a built libtiff and c-blosc find, which needs CMake 3.24. Not needed with `-DVITRIO_ENABLE_TIFF=OFF`, `-DVITRIO_ENABLE_ZARR=OFF` and `-DVITRIO_ENABLE_GZIP=OFF` together |
| nlohmann/json 3.6 or newer | The library, privately and header only, for the metadata of ZARR. Not needed with `-DVITRIO_ENABLE_ZARR=OFF` |
| zstd 1.4 or newer | The library, privately, for the zstd codec of ZARR, and c-blosc. Found through pkg-config. Not needed with `-DVITRIO_ENABLE_ZARR=OFF` |
| c-blosc 1.14 or newer | The library, privately, for the blosc codec of ZARR. Built, it goes over the zstd and zlib of the project rather than its own copies of them, and keeps its own lz4. Found through pkg-config. Not needed with `-DVITRIO_ENABLE_ZARR=OFF` |
| Catch2 3 | The test suites |
| trompeloeil | The unit tests, for their mocks |
| Google Benchmark 1.8 or newer | The C++ benchmarks. Not needed without `-DVITRIO_BUILD_BENCHMARKS=ON` |
| Python 3.10 or newer, nanobind 3 | The Python package. Not needed without `-DVITRIO_BUILD_PYTHON=ON`, and not in `third_party/`: pip provides nanobind |
| numpy | `vitrio.data`, and the tests of the Python package. Not a dependency of the package: `vitrio.data` reports it missing when imported |
| PyTorch, JAX | Neither is needed. `vitrio.data` imports each when a batch is handed to it, and its tests and the cases that exchange arrays with them are skipped without them. PyTorch is also a baseline of the benchmarks, which skip it without it |
| pytest | The tests of the Python package |
| zarr-python, numcodecs | The tests of the Python package that read what zarr-python writes, and the script that writes the stores of `tests/assets/zarr`. They are skipped without it, which needs Python 3.12 |
| psutil | The harness of the benchmarks, for the CPU time, memory and bytes read of a run |
| mrcfile, lmdb | The baselines of the benchmarks that read as other software does |
| zarr-python, tensorstore | The baselines of the benchmarks that write and read ZARR. Each is skipped without it; zarr-python needs Python 3.12 and tensorstore 3.11 |
| ReFrame | Running campaigns of the benchmarks. Not installed on Windows, where it does not run |
| Sphinx, Furo | The reference of the Python package, which imports it with `vitrio.data` and so needs numpy too. Not needed without `-DVITRIO_BUILD_DOCS=ON` and `-DVITRIO_BUILD_PYTHON=ON` |
| scikit-build-core | A build of the Python package by pip |
