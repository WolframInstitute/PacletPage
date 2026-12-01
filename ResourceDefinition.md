---
Template: Paclet
ResourceType: Paclet
Name: WolframInstitute/PacletPage
Context: WolframInstitute`PacletPage`
Paclet: WolframInstitute/PacletPage
Description: Build and publish a paclet's documentation, from markdown to a published paclet with its documentation site
ContributedBy: Nikolay Murzin, Claude (Anthropic)
Keywords: [paclet, documentation, website, Paclet Repository, cloud, feedback, permissions, markdown, release]
MainGuide: Documentation/English/Guides/PacletPage.nb
License: MIT
WolframVersion: 14.3+
Categories: [Cloud & Deployment, Notebook Documents & Presentation]
Disclosures: [LocalFiles, WolframAccount]
SourceControlURL: https://github.com/WolframInstitute/PacletPage
Links: ["[PacletPage's own documentation site, published by PacletPage](https://www.wolframcloud.com/obj/wolframinstitute/PacletPage)", "[MarkdownToNotebook, the converter PacletPage builds with](https://github.com/WolframInstitute/MarkdownToNotebook)", "[Wolfram Paclet Repository](https://resources.wolframcloud.com/PacletRepository/)", "[Paclets (Wolfram Language guide)](https://reference.wolfram.com/language/guide/Paclets.html)", "[PacletBuild (PacletTools)](https://reference.wolfram.com/language/PacletTools/ref/PacletBuild.html)"]
RelatedResources: [ToneAr/LocalDeploy]
---

## Details & Options

- PacletPage converts Markdown in `docs/` to Wolfram documentation notebooks. It can build and verify a release archive and publish a documentation site to Wolfram Cloud.
- The site indexes guides, tutorials and reference pages. Readers can filter the index and follow links between pages within the site.
- The publisher can provide authoring notebooks or Markdown as sources. The site can also collect reader feedback in a Databin owned by the publishing account.
- Documentation notebooks, example results and web renders have separate caches. The build report identifies which pages were converted and which reused a cached notebook.
- Cloud publishing uses the connected account. A dry run prepares and checks the archive without deploying or submitting it.

## Usage

Use [BuildPacletDocumentation]() to convert Markdown and [BuildPacletPageSite]() to preview the notebooks in a local site. Use [PublishPacletPage]() to deploy a paclet resource and its documentation site. Use [SubmitPacletResource]() to submit the paclet to the Wolfram Paclet Repository.

Use [PacletPageCatalog]() to inspect a paclet's documentation and [PacletPage]() to embed a notebook in a documentation shell. Use [PacletDependencyInformation]() and [PacletDependencyDialog]() to inspect and manage a paclet's required and optional libraries.

## Basic Examples

Copy the bundled Greetings paclet to a temporary directory:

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

Inspect the catalog of the built pages:

```wl
catalog = PacletPageCatalog[File[dir]]
```

Find the notebook for the Greet reference page:

```wl
catalog["Pages", "ref/Greet", "File"]
```

Remove the temporary copy:

```wl
DeleteDirectory[dir, DeleteContents -> True]
```

## Scope

### A deployed paclet

From a notebook with a cloud session, read the catalog of a deployed resource:

```wl
#| eval: false
catalog = PacletPageCatalog[
    "https://www.wolframcloud.com/obj/wolframinstitute/DeployedResources/Paclet/WolframInstitute/PacletPage/"
]
```

Group its page identifiers by kind:

```wl
#| eval: false
GroupBy[catalog["Pages"], #Kind &, Keys]
```

## Hero Image

Load the preview of the documentation site, its source view, and its resource page:

```wl
Import[PacletObject["WolframInstitute/PacletPage"]["AssetLocation", "Hero"], "WXF"]
```

## Author Notes

This paclet was written with substantial help from an AI assistant (Claude Opus 5.5, Anthropic): the code, the documentation and the examples were drafted by the model and reviewed by the human contributor.
