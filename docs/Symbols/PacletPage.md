---
Template: Symbol
Name: PacletPage
Context: WolframInstitute`PacletPage`
Paclet: WolframInstitute/PacletPage
URI: WolframInstitute/PacletPage/ref/PacletPage
Keywords: [page, documentation, guide tree, XMLElement, offline, notebook, layout]
SeeAlso: [PacletPageCatalog, PacletPageFiles, BuildPacletPageSite, BuildPacletDocumentation, SubmitPacletPageFeedback]
RelatedGuides: [PacletPage]
---

## Usage

<code>[PacletPage]()[*spec*]</code> returns the documentation landing page of the local or installed paclet *spec* as an [XMLElement](). A documentation URI selects its addressed page.

<code>[PacletPage]()[*spec*, *page*]</code> returns the named documentation page, with a [Notebook]() in the shell's content area.

## Details & Options

- Supply an installed paclet name, a paclet directory, a `File`, a `PacletObject` or a local catalog. The requested page can be an identifier such as `"ref/Name"`, one of that paclet's `paclet:` URIs, or `Automatic` for the home page.
- The result is a shell `XMLElement` with the page's notebook in the content area. Navigation elements carry their page identifiers and `paclet:` targets for the host to handle.
- Load <code>[PacletPageWebAssets]()</code> in the host to style the shell and mount its controls. An installed archive may supply default shell options. Explicit options take precedence.
- The function reads local documentation notebooks and can run in a kernel without a front end. A missing paclet, documentation tree or page returns a `Failure`.

| | | |
|---|---|---|
| `"Filter"` | `""` | initial filter text matching titles, names, or keywords; `False` or `None` omits the filter box |
| `"StripTitleNumbers"` | `True` | whether to omit leading ordering numbers from tutorial and guide titles in navigation and in built notebook headings |
| `"SymbolsRail"` | `True` | whether symbols appear in the right rail; with `False`, symbols are listed in the left rail |
| `"SymbolIndex"` | `Automatic` | show an A–Z switch for rails with more than 24 symbols. `True` starts with the index open and `False` omits it |
| `"DarkMode"` | `Automatic` | allow the shared theme switch. `False` omits the switch. The host supplies the document theme |
| `"Home"` | `Automatic` | the first notebook to open. `Automatic` prefers an available definition, and `"RootGuide"` opens the guide |
| `"DefinitionPage"` | `True` | include the resource definition in the rail when the paclet contains its notebook |
| `"Header"` | `True` | whether to include the top header bar |
| `"Footer"` | `False` | whether to include the bottom footer bar |
| `"Title"` | `Automatic` | the title shown in the header; by default the catalog's title |
| `"Subtitle"` | `Automatic` | the subtitle shown beside the title; by default the publisher name |
| `"Accent"` | `Automatic` | custom accent color (a hex string or color), setting `--pp-accent`, `--pp-active-bg`, and `--pp-active-fg` on the shell |
| `"VersionLabel"` | `False` | the version tag under the title: `Automatic` or `True` for the paclet's version, a string for a custom label, or `False` to omit it |
| `"RootGuide"` | `Automatic` | the guide id or name used as the home page and root of the guide tree, or `False` to omit the root guide link above its children |
| `"ResourceLink"` | `Automatic` | header link to the published resource page: `Automatic` uses the catalog's resource or paclet URL when present, a URL string sets it directly, `False` omits it |
| `"LayoutControls"` | `True` | whether to include toggle buttons for showing/hiding the left sidebar, showing/hiding the right sidebar, and toggling a fullscreen view of the center notebook frame; accepts `False`, `True`, `All`, or a list of `"LeftSidebar"`, `"RightSidebar"`, and `"Fullscreen"` |
| `"ViewSource"` | `True` | whether the page tools bar includes the View source / View built page toggle |
| `"View"` | `"Built"` | `"Built"` for the built documentation notebook, or `"Source"` for the page's authoring source (authoring notebook, `docs/` markdown, or raw notebook source) |
| `"Source"` | `Automatic` | optional directory of authoring `.nb` or `.md` files for `"View" -> "Source"` |
| `"SourceURL"` | `""` | optional published URL for the page's source |
| `"Feedback"` | `Automatic` | whether the page tools bar includes the Feedback button; `Automatic` includes it when a feedback URL or email is available |
| `"FeedbackURL"` | `Automatic` | URL of the deployed feedback form; `Automatic` deduces `https://www.wolframcloud.com/obj/<publisher>/<ShortName>Feedback/Form` from the paclet's `PublisherID` and name (or `"FeedbackURL"` / `"SiteURL"` metadata), and `""` or `None` disables the form URL |
| `"FeedbackEmail"` | `None` | an email address, template with `To:` and `Subject:` lines, or `File` of one for the Feedback button's prefilled `mailto:` link |
| `"FeedbackThanks"` | `Automatic` | confirmation text shown after feedback is submitted |
| `"AllFeedbackLink"` | `True` | whether the feedback panel links to the team's list of collected feedback |

## Basic Examples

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

Obtain the shell and notebook for the Greet reference page:

```wl
page = PacletPage[dir, "ref/Greet"]
```

Check whether the shell carries a notebook for the host to render:

```wl
!FreeQ[page, _Notebook]
```

Remove the temporary copy:

```wl
DeleteDirectory[dir, DeleteContents -> True]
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

Read the opening element of the default page with layout controls disabled:

```wl
First[PacletPage[dir, "LayoutControls" -> False]]
```

Remove the temporary copy:

```wl
DeleteDirectory[dir, DeleteContents -> True]
```
