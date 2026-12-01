---
Template: Symbol
Name: PacletPageDependencies
Context: WolframInstitute`PacletPage`
Paclet: WolframInstitute/PacletPage
URI: WolframInstitute/PacletPage/ref/PacletPageDependencies
Keywords: [cache, page, dependencies, cone, key]
SeeAlso: [PacletDefinitionScan, BuildPacletDocumentation]
RelatedGuides: [PacletPage]
RelatedTutorials: [CachingADocumentationBuild]
---

## Usage

<code>[PacletPageDependencies]()[*dir*, *file*]</code> returns the symbols and source files that determine the documentation build key of the Markdown page *file* in *dir*.

## Details & Options

- The result is an association:

| Key | Value |
|---|---|
| `"Named"` | the paclet's and its dependencies' symbols that the page's markdown names |
| `"Reached"` | those symbols and every symbol they use, directly or through others |
| `"Graph"` | the graph of the reached symbols |
| `"Code"` | The page's code digest, computed from the named symbols' cones and shared inputs |
| `"Shared"` | The digest of inputs shared by all pages |

- <code>[BuildPacletDocumentation]()</code> includes the code digest in the page's notebook key. Compare `"Shared"` separately to distinguish a change common to all pages from a change in the definitions this page reaches.
- The scanner matches qualified or unqualified symbol names in the Markdown, including code, prose and frontmatter. It also checks the file name.

| | | |
|---|---|---|
| `"Dependencies"` | `Automatic` | the paclets scanned with the paclet |
| `"CacheDirectory"` | `Automatic` | where the scan is kept, by default `build/cache` |
| `"CacheExcludedFiles"` | `{}` | files left out of the keys |
| `"CacheVersion"` | `True` | whether the version in `PacletInfo.wl` is part of the shared part |
| `"Converter"` | `Automatic` | the converter, which is part of the shared part |
| `"Monitor"` | `False` | whether to print a line at each step of the scan |

- Use the same converter, source dependencies and cache-key options as the build you are diagnosing.

## Basic Examples

Copy the bundled Greetings example paclet:

```wl
dir = CopyDirectory[PacletObject["WolframInstitute/PacletPage"]["AssetLocation", "Example"], FileNameJoin[{$TemporaryDirectory, CreateUUID["Greetings-"]}]];
```

Inspect the inputs to the code key for the Greet reference page:

```wl
dependencies = PacletPageDependencies[dir, FileNameJoin[{dir, "docs", "Symbols", "Greet.md"}]]
```

List the symbols named directly by the page:

```wl
dependencies["Named"]
```

List the definitions reachable from those symbols:

```wl
dependencies["Reached"]
```

Remove the temporary copy:

```wl
DeleteDirectory[dir, DeleteContents -> True]
```
