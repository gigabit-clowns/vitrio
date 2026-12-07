# C++ conventions

The rules every C++ source of the library follows.

- **C++14.** The library and its public headers use nothing newer, and CMake
  requires that standard rather than preferring it. The header check compiles
  the public headers as C++14, 17, 20 and 23.
- **Licence.** Every source file starts with
  `SPDX-License-Identifier: LGPL-2.1-or-later`.
- **Public and private.** A header under `include/` is public and is installed.
  A header under `src/` is neither. A public symbol is marked `VITRIO_API`,
  from the generated `vitrio/export.hpp`; everything else is hidden. A public
  class whose implementation the library reaches into, such as
  `file_transfer_pool`, declares `class implementation;` and a
  `get_implementation()` that is not marked, and its members that are
  exported are marked one by one. The implementation is a class of its own
  under `src/`.
- **One class per file.** A class is declared in a `.hpp` and defined in a
  `.cpp`, or in an `.inl` included at the end of the header when it has to be
  inline.
- **Bodies.** A header named `_impl.hpp`, with its `_impl.inl`, holds
  templates only, includes nothing but that `.inl`, has no guard and opens no
  namespace. The header that owns it includes it inside `namespace vitrio`,
  after what it needs, and says so in a comment. A translation unit that
  compiles the templates a second time, under compiler attributes of its
  own, includes the owning header and then the body again inside another
  namespace. `src/strided_transfer/region_loop/region_loop_impl.hpp`
  is one.
- **Implementations of an interface.** A class that implements an
  interface is named after it, with what sets it apart in front:
  `file_image_reader_provider` and `caching_image_reader_provider` are
  `image_reader_provider`s, `tiff_image_reader` is an `image_reader` and
  `mock_executor` is the mock of `executor`. Its files are named as it is.
  What goes in front is one short word for what only that class does, such
  as `caching_`.
- **Documentation comments.** A comment states the contract: what the class
  or function does, its parameters, what it guarantees and how it fails. It
  names no caller, no particular implementation and no class that does not
  exist yet. Its brief is one plain sentence that starts with a verb or a
  concrete noun; the body says only what the brief and the parameters do
  not, and keeps the preconditions, what a value means at its edges and the
  thread safety. An axis is named by its position, "the first axis", never
  by how fast it varies, which the strides decide. A class that implements
  an interface documents itself and its constructor, not the methods it
  overrides: the comment of the interface is their contract, and what is
  particular to the implementation goes in the comment of its class.
- **Sequences and ownership.** A constructor or setter that stores a
  sequence takes a `std::vector` by value and moves it in; a `span` is for a
  sequence the function only reads, and a getter of a stored sequence
  returns one. There are no C arrays: a fixed sequence is a `std::array`,
  passed as `make_span(values)` or `values.data()`, a string literal and a
  buffer handed to a C interface of the operating system excepted. An
  owning pointer is made with `std::make_unique` or `std::make_shared`,
  never with `new`, and an object every use shares is a function-local
  static, destroyed at exit, never one leaked with `new`.
- **ASCII.** A C++ source holds ASCII and nothing else, its comments
  included. MSVC reads a source in the code page of the system unless told
  otherwise, so a character beyond ASCII is another one there: in a comment
  it may take the end of the line with it, and in a string it is the wrong
  text. A character a string needs is written as its universal character
  name, as `u"\u00B5m"` is for the micrometre, and a unit is spelled out,
  as an angstrom is.
- **Formatting.** Tabs, 80 columns. The code is formatted by hand and there is
  no `.clang-format`: none reproduces the style, so one would rewrite the code
  it was run on.
- **Vocabulary types.** `vitrio::span` is a view of contiguous elements, of
  dynamic extent only. It is a type of its own under every C++ standard and
  never an alias of `std::span`, so that the ABI does not depend on the
  standard a consumer compiles with. `vitrio::byte` is `unsigned char`, the
  type C++14 lets the memory of any object be accessed through.
  `vitrio::memory_range` is a stretch of the address space, such as one to
  be advised, and not elements to be accessed, even though a span of bytes
  is built the same way.
- **Metadata.** `image_metadata` is a dictionary of what a file states
  beyond its shape and data type: an `image_metadata_value`, which is an
  integer, a real or a text and nothing else, under a label. A label with no
  dot is a standard field, one of the constants of `image_metadata_fields`,
  and any other has a prefix that says whose it is, such as `mrc.`. A field
  is an `image_metadata_field<T>`, a label with the type of its value, and
  is set and got through `set_field`, `find_field` and `get_field`, free
  functions written against the dictionary's public members: the dictionary
  knows labels and values only. A new standard field is a constant in
  `image_metadata_fields.hpp`, with its unit in its comment, and its name in
  the list of `src/standard_image_metadata_field.cpp`, from which the
  dictionary knows the type to hold it as.
- **Arrays.** Four classes with one job each: `array` and `const_array` keep
  their memory alive, `array_ref` and `const_array_ref` do not, and the
  `const` ones cannot be written through. A reference is two pointers, as
  cheap to copy as a span, and what it refers to must outlive it. A function
  that uses an array only until it returns takes a reference; one that keeps
  it takes an owning class. None of them does anything with its elements.
  Memory from anywhere becomes an array through a `std::shared_ptr` that
  releases it.
- **Sizes that come from a file.** Extents and strides may be read from a
  file, so arithmetic on them goes through `checked_add` and
  `checked_multiply` and an overflow is reported, not computed.
- **Constants of a class.** A `static constexpr` member of a public class is
  marked `VITRIO_API` and defined in its `.cpp`. C++14 needs that definition
  whenever the constant is bound to a reference, and a consumer gets it from
  the shared library. A constant at the scope of a namespace, as the fields
  of `image_metadata_fields` are, is `constexpr` in its header and marked
  with nothing: every source that includes it has its own.
- **Private headers use their dependencies openly.** A header under `src/`
  includes what it needs and names its types as they are: a mapping of a
  file is a `boost::interprocess::mapped_region`, not a class wrapped around
  it. Hiding a dependency is for public headers only.
- **Element conversions.** `cast`, in `src/array/cast.hpp`, converts one
  element as `static_cast` does. Any type is produced from any other, except
  that a complex number is only produced into another complex type. A
  boolean of a file is a `stored_boolean`, in `src/array/stored_boolean.hpp`,
  a byte that is true unless it is zero, and never a `bool`: a file may hold
  any byte, and C++ leaves a `bool` that is neither zero nor one undefined.
- **Half precision.** `float16_t`, in `src/array/float16_t.hpp`, is a class
  of vitrio's own, which converts and does no arithmetic. Its conversions
  are bit arithmetic without a branch, and no intrinsic, so that a compiler
  vectorizes the loops of the strided transfer that call them for every
  element, and they are the reference every other conversion of half
  precision is held to. A choice among cases is made with a mask, since GCC
  keeps a branch around a floating point operation, and a loop with a branch
  is not vectorized. It is converted to a float exactly, and from a float
  and from a double each rounded once. Every other type goes through a
  float, which holds every half precision number and every integer half
  precision does not round to an infinity.
- **Vector loops.** The runs of half precision values and floats a transfer
  converts in the native byte order go through
  `src/strided_transfer/simd/`, the one place that includes Highway. Its
  loops are compiled once per instruction set of `VITRIO_SIMD_TARGETS`, or
  once with `VITRIO_SIMD_DISPATCH=STATIC`, and the one for the processor is
  chosen once per call of `read_regions` or `write_regions`, above the loop
  over the regions, never per run. They match `float16_t` bit for bit, but
  for the payload of a NaN, which only some instruction sets keep. `hwy/`
  headers appear in the `.cpp` of that directory and nowhere else; what the
  rest of the library sees is two functions over a layout.
- **Assertions.** `VITRIO_ASSERT`, from `src/assert.hpp`, checks what the code
  relies on. What a caller of the public API may get wrong is reported with an
  exception instead.
- **Errors and paths.** An error names its file where the code that raises
  it holds the path. No handler catches an error to add one.
- **Logging.** What can be reported in no other way is logged with the
  `VITRIO_LOG_*` macros of `src/logger.hpp`, which wrap spdlog and take its
  format strings. They write to a logger of the library's own, on the
  standard error stream, and never to the default logger of spdlog. spdlog
  stays out of the public headers.
- **Tuning.** A number that tunes the library has its default in a macro of
  `src/config.hpp`, `VITRIO_DEFAULT_<NAME>`, which the build may override,
  and is read through `src/tuning.hpp`, where the variable `VITRIO_<NAME>`
  of the environment overrides it once the library runs. `VITRIO_DISABLE_ASYNCHRONOUS_IO`, set
  to anything but 0, has the process read its files as one without
  asynchronous ports does. None of them is an argument of the API.
- **Versions.** `VERSION` holds the version of the project. Before 1.0 a minor
  release may break the ABI, so the name of the shared library carries the
  minor version (`libvitrio.so.0.1`). `CITATION.cff` states a version and a
  date of release of its own: both are bumped with `VERSION`.
