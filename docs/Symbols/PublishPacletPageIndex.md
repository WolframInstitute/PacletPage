---
Template: Symbol
Name: PublishPacletPageIndex
Context: WolframInstitute`PacletPage`
Paclet: WolframInstitute/PacletPage
URI: WolframInstitute/PacletPage/ref/PublishPacletPageIndex
Keywords: [index, account, sites, paclets, landing page, API, cloud]
SeeAlso: [PacletPageIndex, PublishPacletPage, DeployPacletPage, SetPacletPagePermissions]
RelatedGuides: [PacletPage]
RelatedTutorials: [PublishingADocumentationSite]
---

## Usage

<code>[PublishPacletPageIndex]()[]</code> publishes a page listing the documentation sites of the connected cloud account, with their latest versions and icons, and the API it reads them from.

## Details & Options

- `PublishPacletPageIndex` deploys two public objects and gives their addresses, with the number of sites the API found, in an association with keys `"Index"`, `"API"` and `"Sites"`:

| | |
|---|---|
| `"Directory" <> "/Metadata"` | an API that computes `PacletPageIndex[]` in the account and answers with JSON |
| `"Target"` | the page, by default the account's root `index.html`, which the cloud shows at the root's own address |

- The page reads the API each time it opens, so it lists the sites as they are: a site published, its paclet's new version, or a site made private shows without publishing the page again.
- The API runs as the account and keeps its answer, in `MetadataCache` in the same directory, for `"CacheTime"` seconds. `?refresh=true` asks for a new answer, which is computed once a minute at most. The icons it makes from the hero images stay in `Icons` in the same directory, one for each image and version.
- The page shows each paclet with its icon, or a cellular automaton drawn from its name where it has no hero image, its name, the site's title, its full name, its latest version, the version its documentation was built for when that differs, and its description. Each card links to the site and to the paclet resource. A filter narrows the list as one types.
- The page follows the reader's light or dark appearance and keeps still where the reader asks for reduced motion.

| | | |
|---|---|---|
| `"Name"` | `Automatic` | the owner the page names above its title and in its footer; `Automatic` for the account's name in its addresses |
| `"Title"` | `"Paclets & Documentation"` | the page's title |
| `"Description"` | `Automatic` | the line under the title |
| `"Links"` | `{}` | the links the page shows under its title and in its footer, `label -> url`, the first one highlighted |
| `"Directory"` | `"PacletPageRepository"` | the cloud directory of the API, its kept answer and the icons |
| `"Target"` | `"index.html"` | the cloud object the page is published to |
| `"CacheTime"` | `600` | the seconds the API keeps its answer, at least `60` |
| `"Account"` | `Automatic` | the Wolfram ID that must be connected |

## Basic Examples

Publish the index of the connected account, with a link to the owner's website:

```wl
#| eval: false
index = PublishPacletPageIndex[
    "Name" -> "Wolfram Institute",
    "Links" -> {"wolframinstitute.org" -> "https://wolframinstitute.org/"}
]
```

Open the page:

```wl
#| eval: false
SystemOpen[index["Index"]]
```

---

Publish an index that links its owner's GitHub profile, to a page of its own rather than the account's root:

```wl
#| eval: false
PublishPacletPageIndex[
    "Name" -> "A. Developer",
    "Links" -> {"GitHub" -> "https://github.com/example"},
    "Target" -> "Paclets/index.html"
]
```
