---
Template: Symbol
Name: PacletPageCatalog
Context: WolframInstitute`PacletPage`
Paclet: WolframInstitute/PacletPage
URI: WolframInstitute/PacletPage/ref/PacletPageCatalog
Keywords: [paclet, documentation, catalog, Paclet Repository, guide tree]
SeeAlso: [PacletPageFiles, PacletPage, DeployPacletPage, CheckPacletPage]
RelatedGuides: [PacletPage]
RelatedTutorials: [PublishingADocumentationSite]
---

## Usage

<code>[PacletPageCatalog]()[*resource*]</code> returns a catalog of the published paclet's pages, notebooks and guide tree.

<code>[PacletPageCatalog]()[File[*dir*]]</code> reads the catalog from the documentation notebooks in a local paclet directory.

<code>[PacletPageCatalog]()[*paclet*]</code> reads the local catalog of a [PacletObject]().

## Details & Options

- Use a Paclet Repository name or URL, the URL of a deployed cloud paclet resource, or `File[dir]` for a local paclet. A `PacletObject` uses that paclet's local documentation tree.
- The result includes `"Name"`, `"Title"`, `"Version"`, `"RootGuide"` and `"Pages"`. The `"Pages"` association uses identifiers such as `"guide/Name"`, `"ref/Name"` and `"tutorial/Name"`. Each page record contains its title and kind. A local page gives the notebook path as `"File"`. A published page gives its notebook URL as `"Notebook"`.
- The root guide and the guides linked from its headings determine the site's guide tree. `"Unpublished"` records linked pages without published destinations. `"LeftOut"` records published pages whose notebooks the catalog could not resolve.
- Give authoring notebooks with `"Documentation"` to add their titles and keywords where available. A deployed resource's definition notebook appears as a resource page when the notebook is available.
- Published notebooks are discovered with anonymous requests. A private notebook owned by the connected account can be described in the catalog and still fail a public check.

| | | |
|---|---|---|
| `"Documentation"` | `None` | the built documentation (a paclet directory, its `Documentation/English` directory or a `PacletObject`), for keywords and titles |
| `"RootGuide"` | `Automatic` | the guide at the root of the tree |
| `"Title"` | `Automatic` | the site's title; by default the root guide's |
| `"Monitor"` | `False` | whether to print progress |

- Keywords come from the built documentation alone, so pass `"Documentation"` to let the site's filter match them.

## Basic Examples

Read the catalog of Accessible Colors from the Paclet Repository:

```wl
catalog = PacletPageCatalog["Wolfram/AccessibleColors"]
```

Find the guide that opens by default:

```wl
catalog["RootGuide"]
```

Inspect the reference page entry and its notebook URL:

```wl
catalog["Pages", "ref/WCAGContrastRatio"]
```

---

Copy the bundled Greetings example paclet to a temporary directory:

```wl
dir = CopyDirectory[
    PacletObject["WolframInstitute/PacletPage"]["AssetLocation", "Example"],
    FileNameJoin[{$TemporaryDirectory, CreateUUID["Greetings-"]}]
]
```

Build the example's documentation notebooks:

```wl
BuildPacletDocumentation[dir]
```

Read the catalog from the generated notebooks:

```wl
catalog = PacletPageCatalog[File[dir]]
```

List the pages found in the local documentation tree:

```wl
Keys[catalog["Pages"]]
```

Remove the temporary copy:

```wl
DeleteDirectory[dir, DeleteContents -> True]
```

## Scope

Read the catalog for the published PacletPage resource:

```wl
#| eval: false
catalog = PacletPageCatalog[
    "https://www.wolframcloud.com/obj/wolframinstitute/DeployedResources/Paclet/WolframInstitute/PacletPage/"
]
```

Find the definition notebook among the deployed resource's pages:

```wl
#| eval: false
catalog["Pages", "resource/PacletPage"]
```
