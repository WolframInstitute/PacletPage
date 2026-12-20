---
Template: Symbol
Name: DeployPacletPage
Context: WolframInstitute`PacletPage`
Paclet: WolframInstitute/PacletPage
URI: WolframInstitute/PacletPage/ref/DeployPacletPage
Keywords: [paclet, documentation, website, deploy, publish, cloud]
SeeAlso: [PacletPageCatalog, PacletPageFiles, DeployPacletPageFeedback, CheckPacletPage, SetPacletPagePermissions, PublishPacletPage]
RelatedGuides: [PacletPage]
RelatedTutorials: [PublishingADocumentationSite]
---

## Usage

<code>[DeployPacletPage]()[*catalog*, *name*]</code> publishes the documentation site *name* in the connected Wolfram Cloud account and returns its URLs.

## Details & Options

- `name` is a cloud object name such as `"PAdic"` or `"Sites/PAdic"`.
- The site lives in the account as sibling objects: `name`, the site; `name <> "Page"`, the page its frame shows; `name <> "Feedback"`, the feedback form and the team's pages; and, with `"Source"`, `name <> "Source"`, the authoring notebooks.
- Both pages are published as UTF-8 HTML, the frame's page first, so the site never frames a page that is not there yet.
- With `"Source" -> dir`, the authoring notebooks under `dir`, and its `ResourceDefinition.nb`, are published beside the site, and each page gets a toggle between the built page and its source. Only notebooks that changed since the last publish are uploaded, fifty at a time, with the record of what was uploaded written after each fifty, so a publish that stops uploads again only what it had not; notebooks that were removed are deleted. Cleanup only deletes objects strictly beneath the source directory.

| | | |
|---|---|---|
| `"Feedback"` | `True` | whether to publish the feedback form and the team's pages |
| `"FeedbackOptions"` | `{}` | options for `DeployPacletPageFeedback` |
| `"VersionArchive"` | `None` | path to the matching package for a versioned cloud catalog. `PublishPacletPage` supplies this when version history is enabled |
| `"Source"` | `None` | a paclet directory, whose authoring notebooks become the pages' sources |
| `"Upload"` | `Automatic` | `All` uploads every source notebook again, whatever changed |
| `"Monitor"` | `False` | whether to print the source notebooks' uploads as they go |
| `"Account"` | `Automatic` | the Wolfram ID that must be connected |
| `Permissions` | `"Public"` | the permissions of the two pages and the source notebooks |

- `DeployPacletPage` also takes the options of `PacletPageFiles` that shape the site: `"Title"`, `"Subtitle"`, `"Accent"`, `"Home"`, `"FeedbackEmail"`, `"FeedbackThanks"`, `"DefinitionPage"`, `"ViewSource"`, `"Filter"`, `"SymbolsRail"`, `"ResourceLink"`, `"AllFeedbackLink"`, `"VersionLabel"`, `"Footer"`, `"RootGuide"`, `"StripTitleNumbers"`, `"LayoutControls"`, `"DarkMode"`, `"SymbolIndex"`, `"InstallURL"` and `"DetailsPreview"`. With `"ViewSource" -> False` no page has a toggle to its source, the definition notebook's included, and no authoring notebooks are published, whatever `"Source"` says.
- One email setting serves the site and the feedback pages: the address of `"FeedbackEmail"` is the feedback pages' `"Email"` too, and an `"Email"` among `"FeedbackOptions"` gives the site its email fallback, unless each is given.
- The site works on the same origin as the pages it shows, `https://www.wolframcloud.com`, where both the Paclet Repository's notebooks and deployed resources are served.

## Basic Examples

Read the catalog of Accessible Colors from the Paclet Repository:

```wl
catalog = PacletPageCatalog["Wolfram/AccessibleColors"]
```

Preview the names of the files that the deployed site will serve:

```wl
Keys[PacletPageFiles[catalog]]
```

Publish those files as a site in the connected publishing account:

```wl
#| eval: false
DeployPacletPage[catalog, "AccessibleColorsDocs",
    "Feedback" -> False,
    "VersionLabel" -> True
]
```

---

Read the catalog of Accessible Colors from the Paclet Repository:

```wl
catalog = PacletPageCatalog["Wolfram/AccessibleColors"]
```

Publish a team feedback form alongside the site:

```wl
#| eval: false
DeployPacletPage[catalog, "AccessibleColorsDocs",
    "FeedbackOptions" -> {"Readers" -> {"docs@example.org"}}
]
```
