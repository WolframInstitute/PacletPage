---
Template: Symbol
Name: SetPacletPagePermissions
Context: WolframInstitute`PacletPage`
Paclet: WolframInstitute/PacletPage
URI: WolframInstitute/PacletPage/ref/SetPacletPagePermissions
Keywords: [permissions, cloud, directory, public]
SeeAlso: [CheckPacletPage, DeployPacletPage]
RelatedGuides: [PacletPage]
RelatedTutorials: [PublishingADocumentationSite]
---

## Usage

<code>[SetPacletPagePermissions]()[*dir*, *permissions*]</code> sets permissions on the cloud directory *dir* and its subdirectories.

## Details & Options

- `dir` is a cloud object name, a URL or a `CloudObject`.
- The directories are found by listing each directory's subdirectories, one request per directory, never by probing each object, so a tree of thousands of pages is enumerated in seconds.
- The permissions are set on every directory found, in parallel when the caller has launched parallel kernels; none is skipped.
- The result says how many directories and objects were set and which failed.

| | | |
|---|---|---|
| `"Objects"` | `"Directories"` | `All` to set the permissions on every object in the tree too |

## Basic Examples

Give the public read access to directories of your published documentation:

```wl
#| eval: false
SetPacletPagePermissions[
    "DeployedResources/Paclet/Publisher/MyPaclet/Documentation", "Public"
]
```

---

Apply the same permissions to the pages and notebooks inside those directories:

```wl
#| eval: false
SetPacletPagePermissions[
    "DeployedResources/Paclet/Publisher/MyPaclet/Documentation", "Public", "Objects" -> All
]
```
