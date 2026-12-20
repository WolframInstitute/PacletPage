---
Template: Symbol
Name: PacletPageFiles
Context: WolframInstitute`PacletPage`
Paclet: WolframInstitute/PacletPage
URI: WolframInstitute/PacletPage/ref/PacletPageFiles
Keywords: [paclet, documentation, website, HTML, preview]
SeeAlso: [PacletPageCatalog, DeployPacletPage]
RelatedGuides: [PacletPage]
RelatedTutorials: [PublishingADocumentationSite]
---

## Usage

<code>[PacletPageFiles]()[*catalog*]</code> returns an association of the generated HTML files for the documentation site described by *catalog*.

## Details & Options

- The result contains `"index.html"`, the site shell with navigation and filtering, and `"page.html"`, the notebook frame with page actions such as **Feedback** and **View source**.
- Serve both files from the same directory to preview the site. The frame uses the notebook URLs from the catalog. Use <code>[BuildPacletPageSite]()</code> to render local notebooks or <code>[DeployPacletPage]()</code> to publish a site with its absolute URLs.

| | | |
|---|---|---|
| `"SiteURL"` | `""` | the site's own URL, which the feedback links back to |
| `"PageURL"` | `"page.html"` | the URL of `"page.html"`, from the site |
| `"FeedbackURL"` | `""` | the feedback form; the Feedback button opens it |
| `"SourceURL"` | `""` | the directory of authoring notebooks; a toggle shows them |
| `"Title"` | `Automatic` | the site's title |
| `"Subtitle"` | `Automatic` | the line beside the title; by default the publisher's name |
| `"Accent"` | `"#dd1100"` | the accent color, a hex string or a color |
| `"Home"` | `Automatic` | `"Definition"`, `"RootGuide"` or `"Resource"`, the page the site opens on |
| `"FeedbackEmail"` | `None` | an address, an email template with `To:` and `Subject:` lines, or a `File` of one |
| `"FeedbackThanks"` | `Automatic` | what the Feedback panel shows once feedback is sent |
| `"DefinitionPage"` | `True` | whether the definition notebook is a page of the site |
| `"ViewSource"` | `True` | whether pages have the toggle to their source, the definition notebook's included |
| `"Filter"` | `True` | whether the header has the filter box |
| `"SymbolsRail"` | `True` | whether the symbols have a rail of their own |
| `"ResourceLink"` | `True` | whether the header links to the published page of the page shown |
| `"InstallURL"` | `None` | direct package URL for the copyable install command above the notebook |
| `"DetailsPreview"` | `False` | show a collapsed preview of Details on built web symbol pages when the renderer exposes the cells |
| `"AllFeedbackLink"` | `True` | whether the Feedback panel links to the team's list of all the feedback |
| `"VersionLabel"` | `False` | the label under the site's name: a string, or `True` for the paclet's published version |
| `"Footer"` | `False` | whether a footer names the PacletPage the site was made with, linked to its documentation |
| `"RootGuide"` | `True` | whether the left rail lists the root guide above its tree; guides the tree does not reach are listed under "Other guides" |
| `"StripTitleNumbers"` | `True` | whether navigation shows tutorial and guide titles without their ordering prefixes, such as `"1. "`, `"2.3 "` or `"4) "`. In `PublishPacletPage` site options this also applies to the published notebook headings |
| `"LayoutControls"` | `True` | whether the header includes buttons to show/hide the left sidebar, show/hide the right sidebar, and toggle fullscreen view of the center frame; accepts `False`, `True`, `All`, or a list of `"LeftSidebar"`, `"RightSidebar"`, and `"Fullscreen"`; a phone's header leaves them out |
| `"DarkMode"` | `Automatic` | the site's initial theme. `Automatic` follows the browser's system preference, `True` starts dark, and `False` keeps the site light. With the theme switch enabled, Light and Dark are saved across sites on the same origin. Auto clears the saved override and follows the system. |
| `"SymbolIndex"` | `Automatic` | the A-Z index of a symbols rail of more than 24 symbols: `Automatic` offers it, off until the reader turns it on with the A-Z button in the rail's heading, `True` starts it on, and `False` leaves it out; the reader's choice is kept per site |

- With `"Home" -> Automatic`, the site opens on the resource, with its Feedback button and its source, when the catalog has its definition notebook, else on the root guide. `"DefinitionPage" -> False` leaves the definition notebook out of the site; the resource page itself stays its home on request, with `"Home" -> "Resource"`, which hides an empty Examples section and the author's Paclet Source link.
- Without the symbols rail, the symbols stay pages of the site, reached from the guides and by the filter's Enter.
- In the dark theme the page's notebook is shown inverted, with its hues kept, and its pictures and plots in their own colors, slightly dimmed. The cloud renders a notebook with fixed colors, so this keeps every page readable whatever styles it uses.
- Up to 24 symbols appear in one list. A longer list offers an A–Z index. Turned on, it opens on **All**, every symbol in batches; choose a letter to narrow it, `$` for names beginning with a dollar sign, or **All** to show every symbol again. On a phone, open **Symbols** and use **First letter**.
- A letter with more than 45 symbols offers a **Symbol group** menu when its names form multiple groups. Each family shows its first full symbol name and its size. For example, **AdjointOperator… (2)** opens `AdjointOperator` and `AdjointRepresentation`. The ellipsis appears when more names follow. In crowded menus, **Other A names** collects the remaining individual names under A. Scroll or use **Show more** for additional links. The header filter searches every letter, and opening a symbol by its URL reveals its entry in the index.
- With `"VersionLabel" -> True`, the label is the catalog's `"Version"`, and there is none when the catalog has no version. A label that starts with a digit shows with a v before it, as v1.1.0.
- The tutorials are listed in the order of their titles, each run of digits read as its number so that 10 comes after 9, an Overview page first, labelled Overview unless its title says so already, and the ones with the keyword "application" apart as Applications. A page is an Overview when its notebook's metadata types it as one, or, with no notebook at hand, when its name is Overview. A tutorial whose authoring notebook has nothing between its title and the template's closing sections is a placeholder: it is shown greyed, and the filter's Enter opens a written page before it.
- A title's numbering is a number, or numbers joined by dots, before the title proper and parted from it by a dot, a parenthesis, a colon or a dash: `"1. Basics"`, `"2.3 Data"`, `"4) Plots"`, `"06 - Notes"`. A number that is part of the title, as in `"3D Graphics"`, is not one. A guide the tree does not reach is ordered the same way; the tree keeps the order its guides link each other in.
- While the filter shows a match, the labels of the groups it shows stay, so a match keeps its heading.
- An email template's body may use `{title}`, `{page}`, `{link}`, `{view}`, `{notebook}` and `{date}`, filled in for the page the reader is on; an address alone gets a template that asks what is wrong, where, what was expected, and anything else.

## Basic Examples

Read the catalog of Accessible Colors from the Paclet Repository:

```wl
catalog = PacletPageCatalog["Wolfram/AccessibleColors"]
```

Generate the shell and page HTML and measure each file's character count:

```wl
files = PacletPageFiles[catalog] // Map[StringLength]
```

---

Read the catalog of Accessible Colors from the Paclet Repository:

```wl
catalog = PacletPageCatalog["Wolfram/AccessibleColors"]
```

Generate a site with a blue accent and inspect the emitted accent declaration:

```wl
PacletPageFiles[catalog, "Accent" -> RGBColor[0.1, 0.4, 0.8]]["index.html"] //
    StringCases["--pp-accent: " ~~ Shortest[__] ~~ ";"]
```

## Options

### VersionLabel

Read the catalog of Accessible Colors from the Paclet Repository:

```wl
catalog = PacletPageCatalog["Wolfram/AccessibleColors"]
```

Include the version next to the site title:

```wl
PacletPageFiles[catalog, "VersionLabel" -> True]["index.html"] //
    StringCases["<span class=\"pp-ver\">" ~~ Shortest[__] ~~ "</span>"]
```
