---
Template: Symbol
Name: PacletDefinitionScan
Context: WolframInstitute`PacletPage`
Paclet: WolframInstitute/PacletPage
URI: WolframInstitute/PacletPage/ref/PacletDefinitionScan
Keywords: [cache, definitions, dependencies, graph, fingerprint]
SeeAlso: [PacletPageDependencies, BuildPacletDocumentation]
RelatedGuides: [PacletPage]
RelatedTutorials: [CachingADocumentationBuild]
---

## Usage

<code>[PacletDefinitionScan]()[*dir*]</code> loads the paclet in *dir* in a separate kernel and returns its definition fingerprints and dependency graph.

## Details & Options

- The scan loads the paclet and its declared dependencies and fingerprints the definitions it finds. <code>[BuildPacletDocumentation]()</code> uses these fingerprints when choosing which notebooks to reuse. The cache keeps a scan while its source files and dependency inputs match.
- The result is an association:

| Key | Value |
|---|---|
| `"Symbols"` | each symbol that has a definition, by full name, with the fingerprint of its whole definition |
| `"Cones"` | each symbol with the digest of its cone: itself, the symbols it uses, and the symbols those use |
| `"Graph"` | the graph of the symbols, an edge from each symbol to each one it uses |
| `"Contexts"` | the contexts scanned: those the paclet and its dependencies declare, and the contexts under them |
| `"Dependencies"` | the directories of the paclet's dependencies, all the way down |
| `"FilesRead"` | the paclets' files that the loading read |
| `"FilesNamed"` | the files that the loading did not read and that some symbol's code names |
| `"SystemChanged"` | the ``System` `` and ``Global` `` symbols whose definitions the paclet's own loading changed |
| `"Unloaded"` | the contexts of the dependencies that did not load |
| `"Outranked"` | the dependencies that an installed newer version outranks |

- A graph edge points from a definition to a symbol it uses. The scan also recognizes symbol names stored in strings when it can resolve their context. A cone includes the source symbol and all symbols it reaches along these edges.

| | | |
|---|---|---|
| `"Dependencies"` | `Automatic` | the paclets scanned with the paclet, as directories or names; by default the ones its `PacletInfo.wl` declares, and theirs |
| `"CacheDirectory"` | `Automatic` | where the scan is kept, by default `build/cache` |
| `"CacheExcludedFiles"` | `{}` | files left out of the keys, as paths relative to each paclet's directory with `*` for any characters |
| `"Monitor"` | `False` | whether to print a line at each step of the scan |

## Basic Examples

Copy the bundled Greetings example paclet:

```wl
dir = CopyDirectory[PacletObject["WolframInstitute/PacletPage"]["AssetLocation", "Example"], FileNameJoin[{$TemporaryDirectory, CreateUUID["Greetings-"]}]];
```

Scan its definitions:

```wl
scan = PacletDefinitionScan[dir]
```

Read each defined symbol's fingerprint:

```wl
scan["Symbols"]
```

Display the graph of definition dependencies:

```wl
scan["Graph"]
```

Remove the temporary copy:

```wl
DeleteDirectory[dir, DeleteContents -> True]
```
