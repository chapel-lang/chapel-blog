// Announcing Chapel 2.11, our 20th anniversary release!
// authors: ["David Longnecker", "Jade Abraham", "Anna Rift", "Ben Harshbarger", "Brad Chamberlain"]
// summary: "Highlights of the December 2026 release of Chapel 2.11, our 20th anniversary release!"
// tags: ["Libraries", "DevOps"]
// series: ["Release Announcements"]
// date: 2026-12-10
// featured: true
// weight: 3

/*

  Today, the Chapel developer community is proud to announce the
  release of Chapel 2.11.  This version represents a major milestone
  for the community, as it represents twenty years of open-source
  Chapel releases.

  ### 20 Years of Chapel Releases (Briefly)

  Our first open-source release of Chapel was version 0.4, made
  available on December 15, 2006.  Though the core parallel features
  in that release are the same ones that sustain the language today,
  their implementation was [still in its
  infancy](https://github.com/chapel-lang/chapel/tree/75ccaa6d49f3cf2bc710de544a6341421c2cfd2a),
  not yet supporting multiple locales or distributed memory runs,
  which were still over a year away.  The core sequential language
  features were also simplistic and impoverished compared to what
  they've become, where a great deal of credit goes to our users for
  their ongoing, excellent feedback.  Version 0.4 predated so many key
  advances that feel fundamental to Chapel releases today, from
  nightly performance testing, to online documentation; the use of
  LLVM, `git`, and GitHub; modern CI; Docker, Homebrew, Spack, and
  Linux packages; GPU support; [HPSF
  membership](https://hpsf.io/blog/2025/hpsf-welcomes-chapel/);
  [developer tools]({{< relref "tags/tools" >}}); and so many other
  things over the intervening two decades.

  As noted in Brad's recent [_Reflections on 30 Years of HPC
  Programming_]({{<relref 30years>}}) article, the parallel hardware
  landscape has changed significantly over Chapel's lifetime, and we
  strongly believe that the project's {{< sidenote "right"
  "core philosophies" -5 >}}Things like expressing parallelism and
  locality distinctly from each other and the target hardware,
  supporting a post-SPMD global view of parallelism, using lexical
  scoping to implement its global partitioned namespace, and
  supporting arbitrary mixtures of data and task
  parallelism.{{</sidenote>}}, as established by David Callahan and
  other founding members, are a large part of its adaptability.  We're
  very grateful to the [200+
  contributors](https://github.com/chapel-lang/chapel/blob/release/2.11/CONTRIBUTORS.md)
  who have helped Chapel achieve its current status and capabilities
  over this time, and for enabling [users from such diverse
  backgrounds]({{<relref "series/7-questions-for-chapel-users" >}}) to
  express their computations productively.  Your contributions truly
  demonstrate the strength of being an open-source project.


  ### But Enough About the Past...

  Today's Chapel 2.11 release focuses on improvements to Chapel's
  language features, compiler, development process, and release
  formats.  As always, you can [download and
  install](https://chapel-lang.org/download/) the new release in a
  {{<sidenote "right" "variety of formats" -2>}}Please note that some
  release formats may not yet be available at time of
  publication.{{</sidenote>}}, including Spack, Homebrew, various
  Linux package managers, Docker, and source tarballs.

  This article focuses on a pair of highlights in Chapel 2.11:

  * Advances in recent features for [dynamically
    loading](#dynamic-loading-improvements) parallel Chapel libraries

  * Improvements to [our GitHub Actions-based
    testing](#github-actions-testing) in support of open development

  Other notable highlights of Chapel 2.11 not covered in this article
  include:

  * Support for LLVM 23 as Chapel's preferred back-end

  * Improved compile times for user programs

  * Support for GPU computing using ROCm 10 and CUDA 13

  * Improved support for interoperating with external C macros and
    routines

  * Additional configurations in Chapel Linux packages and
    documentation thereof

  * Documentation for new support for Chapel in Pulsar ([released
    separately](https://packages.pulsar-edit.dev/packages/pulsar-ide-chapel))

  For further details on these, and other, changes in Chapel 2.11,
  please see its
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
    program or Chapel runtime

  The rest of this section illustrates these changes with an example.

  #### Creating a Sample Library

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


  #### Loading the Library

  Now let's write an application to use the library above.  We start
  by using the `Common` module to get the definitions of the classes,
  the `CTypes` module to get the `c_ptr` type, and the
  `DynamicLibrary` module to load the library:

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
  had to supply a complete path when loading a library file, including
  the specification of a platform-specific extension like `.so` or
  `.dylib`.  In the new Chapel 2.11 module, the OS-specific details
  are handled by the free-standing `load()` procedure, which reduces
  boilerplate.  It automatically computes the full path to the
  library, including the OS-specific extension and an optional
  user-specified directory:

*/

var lib = load('Library', directory='./lib');

/*

  Next, we compute the procedure types that we want to invoke, and use
  them to retrieve the library's exported procedures by name:

*/

type prepareClassType = proc(makeSubclass: bool): c_ptr(void),
     useClassType = proc(ptr: c_ptr(void)): void;

const prepareClass = lib.retrieve('prepareClass', prepareClassType),
      useClass = lib.retrieve('useClass', useClassType);

/*

  #### Using Classes Across Programs

  Since both the library and the application have access to the class
  definitions, it's possible to create a class instance in one Chapel
  program, pass it to a distinct Chapel program, and invoke methods on
  it there. As the following example shows, this works even when the
  dynamic type of the class instance differs from its static type,
  requiring dynamic casts and/or virtual method dispatch.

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
  pointers, they end up being nilable classes since the pointers'
  values could be `NULL`.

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

  #### Compiling and Running the App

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
  throws an error when its build configuration fails to match that of
  the host Chapel program or the Chapel runtime.  As an example, if we
  were to build our library using Chapel's bundled `jemalloc` memory
  option but the application with `cstdlib`, we'd get the following
  error message when attempting to load the library:

  ```terminal
  Application.chpl:150: warning: Cannot load Chapel library because of a build constant mismatch: CHPL_TARGET_JEMALLOC='bundled' versus a runtime value of 'none'
  Application.chpl:150: warning: Cannot load Chapel library because of a build constant mismatch: CHPL_TARGET_MEM='jemalloc' versus a runtime value of 'cstdlib'
  uncaught DynLoadError: Failed to load Chapel library because one or more build constants did not match runtime values
  ```

  This is a huge improvement over the Chapel 2.10 behavior where the
  application would blow up in unpredictable ways.

  When the library, application, and runtime configurations do match,
  our program runs as expected:

  {{< console fname="announcing-chapel-2.11.good" >}}

  Note that regardless of which Chapel program allocates the class
  objects and which calls `sayHello()`, the correct output is
  produced.

  All together, these features increase the flexibility and utility of
  Chapel's dynamic loading support, allowing more complex interactions
  between separately compiled Chapel programs and libraries through
  the use of class hierarchies.


  ### GitHub Actions Testing

  In the 2.11 release cycle, we've made significant improvements to
  the [GitHub Actions-based CI we established in
  2.10](https://chapel-lang.org/blog/posts/announcing-chapel-2.10/#expanded-github-actions-testing).
  These efforts mostly fall into three areas: improved performance,
  expanded coverage, and improved usefulness of test results.  All
  have been undertaken to improve the quality and coverage of our
  testing in support of community developers and users.

  #### Improvements to Performance

  We've started using [`ccache`](https://ccache.dev/) where applicable
  in our GitHub Actions (GA) jobs. `ccache` is a tool that caches
  compilation results, allowing them to be reused when a given
  compilation is repeated. Since we have many jobs that compile
  `chpl`, and in the great majority of cases—whether on a pull request
  (PR) or a nightly run—only a small portion of compiler code is
  changed, we can potentially save a lot of time by avoiding
  unnecessary recompilations. [Experimentally, we found this saves us
  8–10 minutes](https://github.com/chapel-lang/chapel/pull/29502) on
  most jobs that compile `chpl`---that is, most jobs. This is most
  noticeable in reducing the time PRs spend in pre-merge testing in
  the merge queue, as well as in shortening the feedback loop on
  per-commit runs from ~20 to ~10 minutes.

  {{< details summary="(**However, our first attempt didn't quite succeed... click for details)**" >}}

  After merging the use of `ccache`, we soon noticed that the
  performance gains observed on that PR were mostly absent from future
  runs. The problem was in how we managed caching (in GA) of the
  compilation results saved by `ccache` in `~/.ccache`; despite high
  hit rates in restoring that directory, `ccache` itself was getting
  almost no hits in a typical run.  We resolved this by making two
  changes:

  1. Adjusting our GA cache keys to keep a separate entry for the
     `~/.ccache` of each job. Without this, each job relied on the
     cached results saved from the most recently run job, which was
     almost never the same job and rarely even one where cache results
     could apply (i.e., same OS, compiler, and configuration).

  2. Changing to only write updated caches in nightly runs (which run
     against `main`), while still reading the cache on every
     run. Since [GA caches are scoped by
     branch](https://docs.github.com/en/actions/reference/workflows-and-actions/dependency-caching#restrictions-for-accessing-a-cache),
     only caches from runs on the `main` branch can be re-used in
     other runs anyway; savings results from PR runs caused those to
     be evicted by caches that could not be used in other runs
     anyway.

  These changes extended the performance improvements expected from
  using `ccache` to all our runs. Additionally, change 2 improved
  the hit rate for other uses of caching in our GA jobs. We rely on
  caching of dependencies that need to be downloaded and installed
  over the network, which are a source of unreliability and a big time
  sink. Fixing our cache strategy finally made that caching effective,
  making runs that install external dependencies faster and more
  reliable.

  {{</details>}}

  We were also able to significantly improve the time taken by our
  paratest jobs.  These are responsible for the majority of our test
  coverage and are the "long pole in the tent" of pre-merge
  testing. They work by splitting up a target test directory (often
  the entire test suite under `test/`) into subdirectories that can be
  run independently, then kicking off parallel child jobs for each
  directory.

  {{< details summary="**(Click here for details on what was done)**" >}}

  During this release cycle, we made the following improvements to
  parallel testing:

  - Batching multiple test directories into a single child job,
    reducing overhead for shorter-running tests. This includes a
    mechanism for saving the time taken by each directory, so work can
    be spread out heuristically to prevent long tails.

  - Applying our existing mechanism of splitting large test
    directories into subdirectories (which can then be divided across
    child jobs) to additional directories.

  - Starting child jobs that contain more tests earlier. This means
    when we don't have enough runners for every child job to run in
    parallel, we avoid starting a big job late in the run and creating
    a long tail.

  - Enabling directories with custom `sub_test` files to run in
    parallel.  Previously we conservatively ran all ~30 of these
    serially at the start of the run, in case they could have child
    directories that depend on the parent making some changes to the
    environment or file system first. We were able to loosen this
    restriction by manually verifying that this was not relied upon
    except in the case of child directories with their own custom
    `sub_test`s, making those illegal via fatal error in `start_test`,
    and refactoring all existing ones away.

  {{< /details >}}

  #### Expanded Test Coverage

  We greatly expanded the test coverage of our GitHub Actions
  workflows. Most of the additions were new paratest jobs; we now have
  31 such configurations, up from 4 in 2.10. These new cases cover a
  wide range of Chapel features and support, including different
  communication layers, compiler configurations, and runtime
  options. We also expanded the number of tests run within many
  existing configurations to ensure broader coverage.

  Notably, we've also added minimal testing of our Slurm launchers
  and full simulated GPU testing, configurations we previously assumed
  would not be possible to replicate in GA. The new GPU CI
  configurations test Chapel's CUDA and ROCm code generation and
  runtime support, without requiring real GPU resources. Additionally,
  we've added basic testing of supported FreeBSD versions and 32-bit
  Linux in VMs. As of the 2.11 release, our GA suite's coverage is
  essentially equivalent to that of the long-running internal-to-HPE
  correctness testing framework that the project has historically
  relied on.

  We also added testing that Chapel's supporting Python scripting
  (such as `printchplenv`) works on all Python versions back to the
  minimum we claim to support (currently 3.5). This was previously a
  gap in our testing, and revealed several backwards compatibility
  issues that we've now resolved.

  #### More Useful Testing and Results

  We spent a great deal of effort improving our testing infastructure
  to make it more usable and reliable. One of the ways we did this was
  by improving the reporting of failures, making it easier for
  developers to understand what went wrong.

  We had a large number of tests that took too long to run on each PR,
  so those are run each night instead. On failures, a nightly report
  shows up [on
  Discourse](https://chapel.discourse.group/c/notifications/nightly-testing/).
  Previously, this report just looked like a list of failures, with
  links to the corresponding jobs:

  {{< figure class="fullwide" src="OldEmail.png" >}}

  Diagnosing the problem's source could be quite painful and required
  navigating through many pages of logs to understand the root cause.
  Moreover, the mails themselves did not encode much information about
  the failures, so information was lost once the GitHub logs were
  recycled.

  One of the ways we improved the report was by showing the actual
  failures directly in the email. In combination, we also added a list
  of the PRs merged since the last CI run, enabling developers to
  quickly identify the breaking change and take appropriate action:

  {{< figure class="fullwide" src="FailuresAndPRs.png" >}}

  If more detail on the exact nature of the failure is needed,
  developers can still open up the GitHub logs and investigate
  further. We added direct parsing of the logs to precisely highlight
  the failing tests.  For example this failure was caused by a codegen
  issue that only surfaces when GCC is the backend compiler:

  {{< figure class="fullwide" src="FullFailure.png" >}}

  Not all failures are developer-created. Some failures can come from
  factors outside our control, like network connectivity issues,
  resource limitations, or infrastructure failures. These are
  typically harder to diagnose, but we expanded the test report to
  help developers quickly identify and disregard such failures.

  {{< figure class="fullwide" src="OOM.png" >}}

  {{< figure class="fullwide" src="TimeLimit.png" >}}

  Another way to improve nightly tests is to make sure that, to the
  extent possible, failures never even make it onto `main`. Ideally,
  the entire CI would run before any change is checked in. However,
  that's not practical given the large number of tests and
  configurations we have (18,000+ tests x a few hundred
  configurations), so we run a focused subset of tests on each PR to
  catch obvious issues early. We greatly expanded these tests to cover
  many of the common failure scenarios. Pre-merge testing now covers a
  significant portion of the test suite and many portability
  configurations, which prevents most errors from making it onto
  `main`.

  {{< figure class="fullwide" src="MergeQueue.png" >}}

  Pre-merge testing now checks all three supported communication
  layers, both compiler back-ends, basic GPU testing, full OS
  portability, all supported GCC/LLVM compiler versions, and more.

  Since we now gate merging changes based on the success of tests, it
  is essential that testing is robust. Sporadic failures create noise
  and can block development. Even when primarily only running nightly
  tests, sporadic errors are annoying and can cause developers to
  mistakenly disregard legitimate issues. Chapel has had many such
  sporadic failures in the past, but the resource-constrained GitHub
  Actions environment made many such failures more prevalent and
  enabling pre-merge testing turned them into real blocking issues.

  To that end, we invested significant effort toward identifying and
  mitigating sources of sporadic failures. This included many
  infastructure-related tricks, like caching remote dependencies to
  avoid network issues.  However, we also found and fixed many real
  bugs that were underlying causes of sporadic failures, like race
  conditions in the test suite as well as Chapel's core libraries and
  runtime.

  All of these changes result in Chapel 2.11 being even more robust
  and reliable for developers and users alike!


  ### For More Information

  If you have questions about Chapel 2.11 or any of its new features,
  please reach out on Chapel's [Slack
  workspace](https://join.slack.com/t/chapelnetwork/shared_invite/zt-3p459bjlh-0TQRloaBPqkZUe_dWz~C~Q),
  [Discourse group](https://chapel.discourse.group/), or one of our
  other [community forums](https://chapel-lang.org/forums/).  We're
  always interested in hearing more about how we can make the Chapel
  language, libraries, implementation, and tools more useful to you.

  And if you live in the vicinity of a Chapel developer, be sure to
  meet up with them and celebrate this 20th anniversary release!

*/
