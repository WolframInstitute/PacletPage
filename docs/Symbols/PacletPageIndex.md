---
Template: Symbol
Name: PacletPageIndex
Context: WolframInstitute`PacletPage`
Paclet: WolframInstitute/PacletPage
URI: WolframInstitute/PacletPage/ref/PacletPageIndex
Keywords: [index, account, sites, paclets, versions, hero image, cloud]
SeeAlso: [PublishPacletPageIndex, PublishPacletPage, DeployPacletPage, PacletPageCatalog]
RelatedGuides: [PacletPage]
RelatedTutorials: [PublishingADocumentationSite]
---

## Usage

<code>[PacletPageIndex]()[]</code> gives the documentation sites published in the connected cloud account that anyone may read, each with its paclet's latest version.

## Details & Options

- A site is an object `X` of the account's root with its frame `XPage` beside it, as `DeployPacletPage` publishes them, whose page links the paclet resource it documents under `DeployedResources/Paclet/`.
- A site that anyone cannot read, such as a private one, is left out. Of two sites of one resource, such as a staging copy and the paclet's own, the one named as the paclet stays.
- The sites come in the order of their names. Each is an association:

| | |
|---|---|
| `"Name"` | the paclet's name without its publisher, or the site's name |
| `"Site"` | the site's name in the account |
| `"Title"` | the title in the site's header |
| `"Subtitle"` | the line under the title |
| `"Paclet"` | the paclet's full name, as its resource records it |
| `"Version"` | the paclet's latest version, as its resource records it, or else the version the site shows |
| `"DocsVersion"` | the version the site's header shows, the one its documentation was built for, or `Null` |
| `"Description"` | the paclet's description |
| `"URL"` | the site's address |
| `"Resource"` | the address of the paclet resource |
| `"HeroImage"` | the hero image the resource's page shows, or `Null` |
| `"Image"` | the image the index shows for the paclet |

- The resource's own record, `ResourceObject.wl`, is read as the connected account; the site and the resource's page are read as anyone reads them.

| | | |
|---|---|---|
| `"Icons"` | `False` | whether to make, for each hero image, a 192-pixel square icon in the cloud, as the index's API does, and give it as `"Image"` |
| `"Directory"` | `"PacletPageRepository"` | the cloud directory whose `Icons` directory holds the icons |

## Basic Examples

The documentation sites of the connected account:

```wl
#| eval: false
sites = PacletPageIndex[]
```

The paclets and their latest versions:

```wl
#| eval: false
Lookup[sites, {"Paclet", "Version"}]
```

---

A site whose documentation was built for an earlier version than its paclet's latest:

```wl
#| eval: false
Select[sites, StringQ[#DocsVersion] && #DocsVersion =!= #Version &]
```
