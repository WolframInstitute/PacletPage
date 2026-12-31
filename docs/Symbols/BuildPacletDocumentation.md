---
Template: Symbol
Name: BuildPacletDocumentation
Context: WolframInstitute`PacletPage`
Paclet: WolframInstitute/PacletPage
URI: WolframInstitute/PacletPage/ref/BuildPacletDocumentation
Keywords: [markdown, documentation, notebooks, build, MarkdownToNotebook]
SeeAlso: [DeployPacletResource, SubmitPacletResource, PublishPacletPage, PacletDefinitionScan, PacletPageDependencies]
RelatedGuides: [PacletPage]
RelatedTutorials: [PublishingADocumentationSite, CachingADocumentationBuild]
---

## Usage

<code>[BuildPacletDocumentation]()[*dir*]</code> converts the Markdown documentation in *dir* to authoring notebooks and returns a build report.

## Details & Options

- By default the builder reads `.md` files under `docs/`. A page's `Template` selects its notebook type, and its `URI` determines its notebook name. Markdown without a page template is skipped.
- The builder looks for `ResourceDefinition.md` beside `PacletInfo.wl`, then under the source directory, then for a `Template: Paclet` page. Use `"Definition" -> None` to skip it.
- Examples run with the paclet loaded. Tutorials and overviews share one evaluation context per page. Other templates start a new context at sections and example separators by default. Change these boundaries with `"EvaluateSeparator"`.
- Conversions reuse authoring notebooks by page and example results by cell. The notebook key includes the page's Markdown, conversion settings, converter and parser, linked guide titles, and relevant code. Definition keys include the definitions the page reaches and shared inputs. Whole-code keys are available when a definition scan is unavailable or examples run on another kernel.
- The result lists `"Notebooks"`, `"Definition"`, `"Converted"`, `"Cached"`, `"Evaluated"` and `"Failed"`. Inspect `"Flagged"` for pages omitted by a source flag and `"Unevaluated"` for sections that refer to names from an earlier evaluation context.
- With a converter that emits <code>MarkdownToNotebook::dropped</code>, `"Dropped"` lists omitted headings by source file, with the template and its accepted sections. For example, put a guide's function groups under `## Functions` as third-level headings. The build still produces a notebook and converts the affected page again on subsequent builds until you fix the headings.
- Set `"Prune" -> True` to remove obsolete notebooks after a successful complete build. Retain the cache directory between builds to reuse example results and notebooks. See [Caching a Documentation Build](paclet:WolframInstitute/PacletPage/tutorial/CachingADocumentationBuild) for how to diagnose misses.
- Pass `"InstallDependencies"` to install declared build dependencies and their pins before conversion. Installations default to the build's own dependency directory. Use `"EvaluationKernel"` to run the examples on another kernel.

| | | |
|---|---|---|
| `"Source"` | `Automatic` | the markdown directory, by default `docs/` |
| `"Target"` | `Automatic` | the notebook directory, by default `Documentation/English` |
| `"Files"` | `All` | Files to build, given as a list of existing paths or a pattern for their base names |
| `"EvaluateSeparator"` | `Automatic` | the converter's evaluation separator, one value for every page or an association by template: by default a tutorial or an Overview page runs in one context, since its later sections use what earlier ones define, and every other page runs each section, and each example between `---`, in a clean context |
| `"ConverterOptions"` | `{}` | options for every conversion, such as `"MathFont"`, or an association of a page's file name, or a string pattern for it, to that page's options |
| `"UseCache"` | `Automatic` | whether to reuse cached pages and example results |
| `"Definition"` | `Automatic` | the definition's markdown, or `None` |
| `"Converter"` | `Automatic` | the converter: a function, a file, a saved converter as `File[...]` of its `.wxf`, or the URL of a published function |
| `"Prune"` | `False` | whether to delete the notebooks of pages whose markdown is gone |
| `"Parallel"` | `Automatic` | `True`, a number of kernels, or `False` |
| `"TimeConstraint"` | `1800` | the seconds each page may take |
| `"CacheDirectory"` | `Automatic` | where the cache is, by default `build/cache` |
| `"Dependencies"` | `Automatic` | the paclets whose code the examples run besides the paclet's own, as directories, which are loaded, or names; by default the ones its `PacletInfo.wl` declares |
| `"CacheExcludedFiles"` | `{}` | files of the paclet and its dependencies, as paths relative to each paclet's directory with `*` for any characters, whose changes leave the cached results of the examples as they are, such as `"Kernel/Usage.wl"` of usage messages |
| `"CacheVersion"` | `True` | whether the version in a `PacletInfo.wl` is part of the key of the cached results; with `False` a new version alone keeps them, for pages whose examples do not show it |
| `"CacheKey"` | `Automatic` | what a page's key has of the paclet's code: `"Definitions"`, the definitions the page reaches, `"Code"`, all of it; `Automatic` is `"Definitions"` for a paclet with a primary context whose examples run here |
| `"EvaluationKernel"` | `None` | the kernel the examples are evaluated on: a command, an association, or an association of templates to them; `None` evaluates them here |
| `"InstallDependencies"` | `False` | install declared dependencies (`"Required"`, `All`, or a list of names) with `"CheckReadiness" -> False` before loading the paclet and building pages; optional dependencies unsupported on `$SystemID` are skipped |
| `"DependencyDirectory"` | `Automatic` | where `"InstallDependencies"` installs: by default `build/dependencies`, loaded for the build and its kernels, so a build writes nothing under the user paclet base; a directory, or `None` for the user paclet repository |
| `"ParserFallback"` | `False` | whether a build goes on when the converter's Wolfram/Parser is not installed and cannot be installed, its pages' math then read by the converter's fallback and their mermaid diagrams left out |
| `"Monitor"` | `False` | whether to print how many pages there are, cached and to convert, then each page as it is converted |

With `"UseCache" -> False`, the builder converts every selected page and evaluates its examples again. A new converter or parser can invalidate the notebook without invalidating the example results.

## Basic Examples

Copy the bundled Greetings example paclet:

```wl
dir = CopyDirectory[
    PacletObject["WolframInstitute/PacletPage"]["AssetLocation", "Example"],
    FileNameJoin[{$TemporaryDirectory, CreateUUID["Greetings-"]}]
]
```

Build its documentation and definition notebooks:

```wl
build = BuildPacletDocumentation[dir, "Parallel" -> False]
```

List the generated notebook names:

```wl
FileBaseName /@ build["Notebooks"]
```

Build again with the same inputs:

```wl
repeat = BuildPacletDocumentation[dir, "Parallel" -> False]
```

List the pages whose notebooks the repeat build reused:

```wl
FileBaseName /@ repeat["Cached"]
```

Remove the temporary copy:

```wl
DeleteDirectory[dir, DeleteContents -> True]
```

## Options

### Files

Copy the bundled Greetings example paclet:

```wl
dir = CopyDirectory[
    PacletObject["WolframInstitute/PacletPage"]["AssetLocation", "Example"],
    FileNameJoin[{$TemporaryDirectory, CreateUUID["Greetings-"]}]
]
```

Convert the reference page and skip the definition notebook:

```wl
BuildPacletDocumentation[dir, "Files" -> "Greet.md", "Definition" -> None, "Parallel" -> False]
```

Remove the temporary copy:

```wl
DeleteDirectory[dir, DeleteContents -> True]
```

### ConverterOptions

Copy the bundled Greetings example paclet:

```wl
dir = CopyDirectory[
    PacletObject["WolframInstitute/PacletPage"]["AssetLocation", "Example"],
    FileNameJoin[{$TemporaryDirectory, CreateUUID["Greetings-"]}]
]
```

Create the reference notebook with its example cells left as input:

```wl
BuildPacletDocumentation[dir, "Files" -> "Greet.md", "Definition" -> None,
    "Parallel" -> False, "ConverterOptions" -> {"Evaluate" -> False}]
```

Remove the temporary copy:

```wl
DeleteDirectory[dir, DeleteContents -> True]
```
