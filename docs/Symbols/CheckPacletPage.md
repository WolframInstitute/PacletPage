---
Template: Symbol
Name: CheckPacletPage
Context: WolframInstitute`PacletPage`
Paclet: WolframInstitute/PacletPage
URI: WolframInstitute/PacletPage/ref/CheckPacletPage
Keywords: [check, reachability, maintenance, permissions]
SeeAlso: [DeployPacletPage, SetPacletPagePermissions, PacletPageCatalog]
RelatedGuides: [PacletPage]
RelatedTutorials: [PublishingADocumentationSite, PublishingVersionedAssets]
---

## Usage

<code>[CheckPacletPage]()[*catalog*, *site*]</code> checks the published site and selected documentation pages and returns a report of the checks.

## Details & Options

- Supply a full site URL, or a name in the connected Wolfram Cloud account. Checks request the shell, frame, selected notebook pages and feedback endpoints as a public reader.
- For a Cloud resource, the "Resource links" check follows links in the resource text to the paclet's own symbol, guide and tutorial HTML pages, including links generated on the language reference domain. It reports unreachable URLs under "Detail" and skips the navigation sidebar.
- The report contains `"OK"`, `"Site"`, `"Failed"` and `"Checks"`. The `"Checks"` dataset includes the URL and outcome of each check. A forbidden notebook usually indicates a permission problem. A missing notebook can indicate that the catalog needs updating.
- Run the check with `"Wait"` after publication to retry failures while the new pages become available. An external `curl` executable is required.
- The default feedback check reads the published endpoints. `"Feedback" -> "Send"` additionally submits a test entry, checks its attachment and marks the entry `"not a defect"`. Use it when you intend to write to the site's feedback Databin.

| | | |
|---|---|---|
| `"ExtraAssets"` | `None` | use `All` to verify the version index pin, public manifest and each asset as an anonymous reader |
| `"Pages"` | `10` | how many pages to check, the root guide first, or `All` |
| `"Feedback"` | `True` | whether to check the feedback form and the team's pages; `"Send"` also sends an example entry |
| `"Wait"` | `0` | how long to keep checking what failed, in seconds or as a time quantity |
| `"Monitor"` | `False` | whether to print how many checks have run and passed |

## Basic Examples

From a notebook with a cloud session, read the catalog for the published PacletPage resource:

```wl
#| eval: false
catalog = PacletPageCatalog[
    "https://www.wolframcloud.com/obj/wolframinstitute/DeployedResources/Paclet/WolframInstitute/PacletPage/"
]
```

Check the site and its root guide as a public reader:

```wl
#| eval: false
check = CheckPacletPage[catalog, "https://www.wolframcloud.com/obj/wolframinstitute/PacletPage", "Pages" -> 1]
```

Read whether every requested check passed:

```wl
#| eval: false
check["OK"]
```

Inspect any failed checks:

```wl
#| eval: false
check["Checks"][Select[! #OK &]]
```

---

Read the catalog for the published PacletPage resource:

```wl
#| eval: false
catalog = PacletPageCatalog[
    "https://www.wolframcloud.com/obj/wolframinstitute/DeployedResources/Paclet/WolframInstitute/PacletPage/"
]
```

Check navigation independently of the feedback endpoints:

```wl
#| eval: false
CheckPacletPage[catalog, "https://www.wolframcloud.com/obj/wolframinstitute/PacletPage", "Pages" -> 1, "Feedback" -> False]
```
