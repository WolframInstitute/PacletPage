---
Template: Symbol
Name: BuildPacletPageSite
Context: WolframInstitute`PacletPage`
Paclet: WolframInstitute/PacletPage
URI: WolframInstitute/PacletPage/ref/BuildPacletPageSite
Keywords: [paclet, documentation, website, HTML, preview, offline, local]
SeeAlso: [PacletPageFiles, BuildPacletDocumentation, DeployPacletPage]
RelatedGuides: [PacletPage]
RelatedTutorials: [PublishingADocumentationSite]
---

## Usage

<code>[BuildPacletPageSite]()[*dir*]</code> renders the documentation notebooks in *dir* to a local HTML site and returns its entry file and render counts.

## Details & Options

- Build the documentation notebooks first with <code>[BuildPacletDocumentation]()</code>. The local site renders those notebooks into HTML and uses the same shell and navigation as a published site.
- Each render has its own time limit and runs with a front end. Renders are cached under `build/html`. With `"Pages"`, selected pages are rendered and other pages are taken from the cache where available.
- Serve the result directory with a local web server and open `index.html`. The report has `"Site"`, `"Pages"`, `"Rendered"`, `"Cached"` and `"Failed"`.

| | | |
|---|---|---|
| `"Target"` | `Automatic` | the site's directory, by default *dir*`/build/site` |
| `"Pages"` | `All` | the pages to render, the others taken from the cache |
| `"UseCache"` | `True` | whether to take the pages rendered before from the cache |
| `"Parallel"` | `False` | the number of rendering processes, or `True` |
| `"TimeConstraint"` | `300` | the seconds a page may take to render |
| `"Title"` | `Automatic` | the site's title |
| `"Subtitle"` | `Automatic` | the line beside the title |
| `"Accent"` | `"#dd1100"` | the accent color |
| `"Filter"` | `True` | whether the header has the filter box |
| `"SymbolsRail"` | `True` | whether the symbols have a rail of their own |
| `"ResourceLink"` | `True` | whether the header links to the page shown, opened on its own |
| `"VersionLabel"` | `False` | the label under the site's name: a string, or `True` for the paclet's version |
| `"Footer"` | `False` | whether a footer names the PacletPage the site was made with |
| `"LayoutControls"` | `True` | whether the header includes buttons to toggle the left sidebar, right sidebar, and fullscreen view |
| `"DarkMode"` | `Automatic` | the site's theme: `Automatic` follows the reader's system setting, `True` starts dark, `False` keeps it light; with either of the first two the header has a switch |
| `"SymbolIndex"` | `Automatic` | the A-Z index of a symbols rail of more than 24 symbols: off until the reader turns it on (`Automatic`), on from the start (`True`), or none (`False`) |
| `"Monitor"` | `False` | whether to print how many pages render and how many come from the cache |

## Basic Examples

Copy the bundled Greetings example paclet to a temporary directory:

```wl
dir = CopyDirectory[
    PacletObject["WolframInstitute/PacletPage"]["AssetLocation", "Example"],
    FileNameJoin[{$TemporaryDirectory, CreateUUID["Greetings-"]}]
]
```

Build the Greet reference notebook:

```wl
BuildPacletDocumentation[dir, "Files" -> "Greet.md", "Definition" -> None, "Parallel" -> False]
```

Render a local site for the built page:

```wl
site = BuildPacletPageSite[dir]
```

Find the local index file:

```wl
site["Site"]
```

Remove the temporary copy:

```wl
DeleteDirectory[dir, DeleteContents -> True]
```

## Options

### Pages

Reuse an existing local preview after editing one notebook. Here `dir` is the paclet directory used for the previous preview.

Refresh just the Greet reference page:

```wl
#| eval: false
BuildPacletPageSite[dir, "Pages" -> {"ref/Greet"}]
```
