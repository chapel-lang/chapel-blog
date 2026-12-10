// Announcing Chapel 2.11!
// authors: ["David Longnecker", "Jade Abraham", "Anna Rift", "Brad Chamberlain"]
// summary: "Highlights of the December 2026 release of Chapel 2.11"
// tags: ["Language Features", "DevOps"]
// series: ["Release Announcements"]
// date: 2026-12-10
/*

  The Chapel developer community is pleased to announce the release of
  Chapel 2.11!  This winter's release focuses on improvements to
  TODO...
  language features as well as moving a lot of Chapel testing into the
  public in support of open-source community developers.  As always,
  you can [download and install](https://chapel-lang.org/download/)
  the new release in a {{<sidenote "right" 
  "variety of formats">}}Please note that some release formats may not
  yet be available at time of publication.{{</sidenote>}}, including
  Spack, Homebrew, various Linux package managers, Docker, and source
  tarballs.

  This article will summarize a pair of Chapel 2.11's highlights:

  * Improvements to Chapel's recent features for dynamically loading
    distributed-memory parallel libraries written in Chapel

  * Further improvements to [Chapel's GitHub Actions-based
    testing](#expanded-github-actions-testing) in support of community
    developers and contributors

  Other notable highlights of Chapel 2.11 not covered in this article
  include:

  * TODO

  For a far more complete list of improvements in Chapel 2.11, see its
  [CHANGES.md](https://github.com/chapel-lang/chapel/blob/release/2.11/CHANGES.md)
  file.  And as always, a big thanks to [everyone who
  contributed](https://github.com/chapel-lang/chapel/blob/release/2.11/CONTRIBUTORS.md)
  to version 2.11!


  ### Dynamic Loading Improvements

  This release introduces several improvements to Chapel's dynamic
  loading capabilities:

  * Chapel programs can now be dynamically loaded with a new,
    simplified API

  * It's now possible for Chapel programs to invoke virtual methods on
    classes across program boundaries when the class definitions are
    known by both the host and loaded program.  The correct method
    will be called at runtime regardless of which Chapel program
    invokes a method on a given instance.

  * Dynamically loaded Chapel programs are now rejected at load time
    if their build configurations do not match that of the host
    program or the Chapel runtime

  The rest of this section illustrates these changes with an example.

  #### Creating a Sample Library Using Classes

  Suppose we have a base class and a derived class that we want to
  utilize in the code of both a dynamic library and a host
  application:

  {{< file_download fname="Common.chpl" lang="chapel" >}}

  Note that both of the classes defined here declare a virtual method,
  `sayHello()`, which indicates which class type it was invoked on.


  Next, let's look at a simple library that makes use of the class
  types:

  {{< file_download fname="Library.chpl" lang="chapel" >}}

  This library exports two procedures:

  * one that creates and returns an object of one of the two class
    types, as determined by an argument

  * a second that invokes the `sayHello()` method on its class object
    argument

  {{< details summary="**(''Wait, why does the library cast the classes to/from `c_ptr(void)` ...?'')**" >}}

  Note that these procedures are returning/accepting their class
  objects as `c_ptr(void)` types, which is a generic C-style `void*`
  pointer in Chapel.  This is due to a limitation in which exported
  Chapel procedures are currently unable to return class types.  As a
  workaround, such class variables can be cast to `c_ptr(void)` and
  then cast back to classes later.  This limitation is a [known
  issue](https://github.com/chapel-lang/chapel/issues/9326) that
  should be addressed in the future.

  {{< /details >}}

  To compile this library for dynamic loading, we use the following
  command-line, which says to create a dynamic library using
  position-independent code (PIC), and to avoid bundling the runtime
  library:

  ```terminal
  $ chpl --library --dynamic --lib-pic=pic --no-builtin-runtime Library.chpl
  ```


  #### Loading Our Library Using the New API

  Now let's write an application to use the library above.  We start
  by using the `Common` module to get the definitions of the classes,
  the `CTypes` module to get the `c_ptr` type, and the
  `DynamicLibrary` module in order to load the library:

*/

use Common, CTypes, DynamicLibrary;

/*

  This line hints at our first improvement in the 2.11 release, which
  is that the previous
  [`DynamicLoading`](https://chapel-lang.org/docs/2.10/modules/packages/DynamicLoading.html)
  module has been replaced by a new module called
  [`DynamicLibrary`](https://chapel-lang.org/docs/2.11/modules/packages/DynamicLibrary.html).
  This new module features API and naming improvements based on early
  reactions to the previous prototype.

  As an example of how the API has improved, in prior releases, users
  had to manually compute a path when loading a library file,
  including the specification of a platform-specific extension like
  `.so` or `.dylib`.  In the new Chapel 2.11 module, the OS-specific
  details are handled by the free-standing `load()` procedure, which
  reduces boilerplate.  It will automatically compute the full path to
  the library, including the OS-specific extension and an optional
  user-specified directory:

*/

var lib = load('Library', directory='./lib');

/*

  Next, we compute the procedure types that we want to invoke, and use
  them to retrieve the exported procedures from the library by name:

*/

type prepareClassType = proc(makeSubclass: bool): c_ptr(void),
     useClassType = proc(ptr: c_ptr(void)): void;

const prepareClass = lib.retrieve('prepareClass', prepareClassType),
      useClass = lib.retrieve('useClass', useClassType);

/*

  #### Using Classes Across Program Boundaries

  Since both the library and the application have access to the class
  definitions, it's possible to create an instance of the class in one
  Chapel program, and then pass it to a distinct Chapel program and
  invoke methods on it there. As the following example shows, this
  works even when the dynamic type of the class instance differs from
  its static type, requiring virtual method dispatch.

  We start by creating four class instances, two allocated using our
  library's exported procedure, and two directly in the application
  code:

*/

const p1 = prepareClass(false): unmanaged BaseClass?,
      p2 = prepareClass(true): unmanaged BaseClass?,
      p3 = new BaseClass(),
      p4: BaseClass = new DerivedClass();

/*

  Note that all four instances have a static type of `BaseClass`,
  though `p2` and `p4` have a dynamic type of `DerivedClass`.  In
  addition, because the externally created instances were returned as
  pointers, they end up being nilable classes since we don't know
  whether the pointer will be `NULL`.

  Next, we use our library's other exported routine to invoke
  `sayHello()` on each class object by converting it to a pointer:

*/

useClass(c_ptrTo(p1));
useClass(c_ptrTo(p2));
useClass(c_ptrTo(p3));
useClass(c_ptrTo(p4));

/*

  Finally, we have the application call the methods directly:

*/

p1!.sayHello();
p2!.sayHello();
p3.sayHello();
p4.sayHello();

/*

  #### Compiling and Running the Application

  Now that we've got our application written, we can compile it:

  ```terminal
  $ chpl --lib-pic=pic --no-builtin-runtime Application.chpl
  ```

  Like the library itself, we specify that we want to use PIC code and
  to dynamically load a shared runtime rather than building it into
  our executable.  This permits the library to share the same runtime
  as our application.

  A nice feature improvement in Chapel 2.11 occurs at runtime to
  prevent simple mistakes.  A dynamically loaded Chapel library now
  issues an error when its build configuration fails to match that of
  the host Chapel program or the Chapel runtime.  As an example, if we
  built our library using Chapel's bundled `jemalloc` memory option
  but the application with `cstdlib`, we'd get the following error
  message when attempting to load the library:

  ```terminal
  Application.chpl:150: warning: Cannot load Chapel library because of a build constant mismatch: CHPL_TARGET_JEMALLOC='bundled' versus a runtime value of 'none'
  Application.chpl:150: warning: Cannot load Chapel library because of a build constant mismatch: CHPL_TARGET_MEM='jemalloc' versus a runtime value of 'cstdlib'
  uncaught DynLoadError: Failed to load Chapel library because one or more build constants did not match runtime values
  ```

  This is a huge improvement over the Chapel 2.10 behavior where the
  application would just blow up in unpredictable ways.

  When the library, application, and runtime configurations do match,
  our program runs as expected:

  {{< console fname="announcing-chapel-2.11.good" >}}

  Note that regardless of which Chapel program allocates a class
  object and which calls `sayHello()`, the correct output is produced.

  All together, these features increase the flexibility and usefulness
  of Chapel's dynamic loading support, allowing more complex
  interactions between separately compiled Chapel programs and
  libraries through the use of class hierarchies.


  ### GitHub Actions Testing



  ### For More Information

  If you have questions about Chapel 2.11 or any of its new features,
  please reach out on Chapel's [Slack
  workspace](https://join.slack.com/t/chapelnetwork/shared_invite/zt-3p459bjlh-0TQRloaBPqkZUe_dWz~C~Q),
  [Discourse group](https://chapel.discourse.group/), or one of our
  other [community forums](https://chapel-lang.org/forums/).  We're
  always interested in hearing more about how we can make the Chapel
  language, libraries, implementation, and tools more useful to you.

*/
