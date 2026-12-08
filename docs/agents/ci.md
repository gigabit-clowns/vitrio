# Pull requests, continuous integration and releases

How a pull request is opened, what the workflows check, and how a release is
published.

## Pull requests

Whoever opens a pull request assigns it to themselves and gives it the label,
among the repository's own, that matches what it changes: `bug` for a fix,
`enhancement` for something new, `documentation` when only documentation
changes, and so on.

The description of a pull request, like an issue, is written in paragraphs
that the page wraps: no line is broken at 80 columns. A commit message is.

## Continuous integration

`.github/workflows/ci.yml` runs on every pull request and every push to
`main`, with no path filter: a change runs every job it could break. The jobs
run the preset commands a developer runs. They use public actions only, on
runner images named by version rather than `-latest`, and check the
repository out without keeping its credentials. Every job has a timeout, a
failed row of a matrix cancels the rest of it, as a fix reruns them all anyway,
and a newer push to a pull request cancels the run it supersedes; any other
run is grouped by its commit, so that a run on `main` is never cancelled nor,
while pending, replaced by a later one, as GitHub does within one group.

A workflow names each action by its full version, and
`.github/workflows/actions.lock` locks that version, and what the action
itself uses, to a commit, which is what the runner runs. The lockfile is
written by `gh actions-lock`, an extension of the GitHub CLI
(`gh extension install github/gh-actions-lock`), and never by hand: a change
that adds an action or moves one to another version runs it again and
commits both files.

| Job | What it checks |
|---|---|
| One per platform and toolchain | Ubuntu 22.04 x86_64 with gcc, Ubuntu 26.04 x86_64 with gcc and with clang, macOS 26 arm64 with Apple clang, Windows Server 2025 x86_64 with MSVC. Each builds the `debug` preset with the dependencies built from their submodules, the Python package, the examples and the benchmarks, and runs every suite, the header check and the install test. The Ubuntu 22.04 row has Python 3.10, the oldest the package supports |
| Ubuntu 26.04 x86_64, clang, address and undefined behaviour sanitizers; thread sanitizer | The `sanitize` and `sanitize-thread` presets, with the dependencies built from their submodules |
| Ubuntu 26.04 x86_64, gcc, minimum versions | The oldest versions vitrio supports, together, in the one job without presets: CMake 3.18.0 and Python 3.10, with every dependency found installed from the packages of Ubuntu, as a distribution builds vitrio; the header check, the Python package and the suites, then the install |
| ABI report | Report only: builds the last release beside the tree, against the packages of Ubuntu, and has libabigail say what changed in the ABI between the two, in the job summary. A change does not fail it: before 1.0 a release may break the ABI, and the report tells which kind of release the next one has to be. It fails only when it could not compare, and the gate does not wait for it |
| Source distribution | `python -m build --sdist`, kept for the wheel jobs to build from |
| Linux x86_64 and aarch64, macOS arm64 and x86_64, Windows x86_64, wheels | cibuildwheel builds the wheels from the source distribution, as `pyproject.toml` sets it up: one per CPython before 3.12 and one abi3 wheel for 3.12 and every later CPython. Each is tested by the Python suite on every interpreter it serves. The compiler cache carries the library from one interpreter's build to the next; on Linux, where the wheels are built in a container, the container runs the runner's ccache from `/host` |
| Documentation | The reference of the C++ headers, by Doxygen, and of the Python package, by Sphinx, side by side under `/cpp/` and `/python/` of one site with `docs/site/` at its root, kept as an artifact for the release to publish |
| All checks | Fails unless every other job but the ABI report succeeded |

The installed dependencies have to carry Highway 1.2.0 or newer, which Ubuntu
does from 25.04 on, so the jobs that find them installed run on Ubuntu 26.04.

A job is named by platform, toolchain and purpose, in that order, each left out
when it says nothing. A job that builds and tests on a runner names the
runner's operating system and version: `Ubuntu 22.04 x86_64, gcc`,
`Ubuntu 26.04 x86_64, clang, thread sanitizer`,
`Windows Server 2025 x86_64, MSVC`. A compiler is never named by version, which
is the image's to choose. A job that builds wheels names the platform the
wheels are for, not the runner it builds them on: `Linux aarch64, wheels`. A
job whose result does not depend on a platform is named by its purpose alone:
`Documentation`, `ABI report`. A build-and-test row names no purpose.
Artifacts are named by content and platform, `wheels-linux-x86_64`, so the job
that reads one does not repeat the runner image of the job that wrote it. Every
artifact is kept one day: only jobs of the same run read them, the release
included, which calls this workflow.

A `run` step reads the runner's values from the environment (`$RUNNER_TEMP`);
an action's `with`, which no shell expands, reads them from the context
(`${{ runner.temp }}`). Every `run` step uses bash, the workflow's default
shell, on Windows too.

The rows of a matrix differ by data, which a step reads (`if: matrix.msvc`),
never by comparing a row's name or preset; a build that runs other steps is a
job of its own, as the minimum versions one is. A job states its
configuration once, in its `env`, through the variables the tools read
themselves: the compiler (`CC`, `CXX`) and ccache as CMake's compiler launcher
(`CMAKE_C_COMPILER_LAUNCHER`, `CMAKE_CXX_COMPILER_LAUNCHER`); the generator,
the parallelism and the ccache settings are the workflow's. The steps are
then plain commands, written out in each job that runs them: no YAML anchors,
which some tools do not read, and no local composite actions, whose remote
actions `gh actions-lock` cannot lock. A step uses what its tool offers, a
flag, a standard CMake module or a setting of `pyproject.toml`, before a
script written for it. A build runs four jobs at once: one with no limit
stalls the macOS runner.

MSVC builds through Ninja, which is what lets ccache cache it, with its debug
information embedded in each object for the same reason;
`ilammy/msvc-dev-cmd` sets up its environment.

A job that builds the Python package takes its Python from
`actions/setup-python` and installs the `dev` group of `pyproject.toml` with
pip, which reads groups from 25.1 on; Documentation installs the `docs` group,
and Source distribution the `sdist` group.

The jobs that build the dependencies from their sources check the submodules
out with the repository (`submodules: true`), each at the depth of one commit:
every build-and-test row, the sanitizer jobs, Documentation, and the source
distribution, which carries them. The jobs against installed dependencies
leave them out.

The branch rules require All checks. It runs whatever happened before it,
because a job that a failure skipped would otherwise count as passed, and it
keeps the names of matrix rows out of the rules.

Each job keeps its compiler cache through `hendrikmuhs/ccache-action`, capped
at 500 MB unless the job sets another size, and cleared of what the job did not
use. The action installs its own ccache binary on every runner, the version its
pinned commit names, and reports the cache's hit rate in the job summary. A
key is built from the job's own values, never written out: the runner image of
`matrix.os`, the compiler of `CXX`, and the preset or the job's name. A job
moved to another image or compiler gets caches of its own without a key being
edited. A job with a single configuration names its runner in a matrix of one
row, as a key can read only the matrix.

Only runs on `main` save caches, as the workflow's `SAVE_CACHES` says; every
other run restores them and saves none. A pull request therefore starts from
`main`'s caches at every push. A compiler cache is saved at the end of its
job, under a new key each time. After each run of CI on `main`,
`.github/workflows/clean-up-caches.yml` deletes every cache that a newer one
of the same job has replaced, through the organization's reusable workflow:
the pattern `ccache-*` with `by_stem`, which tells one job's caches from
another's by their keys. GitHub evicts what goes unused for a week, or the
least recently used beyond 10 GB, and an eviction makes a run slower, never
wrong.

## Wheels

The `wheels` jobs of `ci.yml` build them, one per platform, from the source
distribution the `sdist` job builds, so that every platform also checks that
the source distribution builds. cibuildwheel takes its settings from
`[tool.cibuildwheel]` of `pyproject.toml`; the workflow adds the compiler
cache.

The wheel jobs build with the setting `build-dir=build/{wheel_tag}`, which
is what lets the compiler cache work. scikit-build-core otherwise builds in a
temporary directory of its own, unrelated to the one the archive is unpacked
into, so the sources sit at a different place relative to the build directory
on every run and `CCACHE_BASEDIR` has nothing stable to rewrite against. The
value has to stay relative: scikit-build-core resolves it against the source
directory, and an absolute one would leave the sources where they were.

For the same reason cibuildwheel is given the source distribution unpacked
at the same path of the workspace in every run, not the archive itself, which
it would unpack into a new temporary directory each time. MSVC puts absolute
paths into what the cache hashes, so on Windows nothing an earlier run cached
would match, and the first wheel of every run would compile from scratch.

On Windows delvewheel adds the runtime of the compiler to each wheel, which
Windows does not have until something installs it, and leaves the library of
vitrio where it is in the wheel. musllinux is skipped.

## Releases

A release is a tag `v<version>` on `main`, where `<version>` is what
`VERSION` holds. It is bumped in a pull request, and once that is merged
whoever releases pushes the tag.

The tag starts `.github/workflows/release.yml`. It calls `ci.yml` whole, so a
release is built and tested by the jobs every pull request runs, and then:

- checks the tag against `VERSION`, and every wheel and the source
  distribution against that version, and stops on any difference;
- publishes the wheels and the source distribution to PyPI by trusted
  publishing, from the environment `pypi`, with no token stored, skipping a
  file PyPI already holds, so that a release whose upload failed partway runs
  again;
- once the distributions are on PyPI, deploys the documentation CI built to
  GitHub Pages, from the environment `github-pages`.

The release on GitHub is made by hand.

Run by hand (`workflow_dispatch`), it runs CI and checks the versions, and
publishes nothing: the dry run before a tag. GitHub offers it only for a
workflow on the default branch.
