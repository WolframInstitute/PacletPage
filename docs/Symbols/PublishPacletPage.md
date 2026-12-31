---
Template: Symbol
Name: PublishPacletPage
Context: WolframInstitute`PacletPage`
Paclet: WolframInstitute/PacletPage
URI: WolframInstitute/PacletPage/ref/PublishPacletPage
Keywords: [publish, release, paclet, documentation, site, pipeline]
SeeAlso: [BuildPacletDocumentation, DeployPacletResource, SubmitPacletResource, DeployPacletPage, CheckPacletPage]
RelatedGuides: [PacletPage]
RelatedTutorials: [PublishingADocumentationSite, PublishingVersionedAssets]
---

## Usage

<code>[PublishPacletPage]()[*dir*, *name*]</code> builds the documentation and paclet in *dir*, deploys the resource and publishes the documentation site *name*.

## Details & Options

- Publication uses the connected Wolfram Cloud account. Use `"Account"` to require a specific Wolfram ID.
- The workflow builds the authoring notebooks, deploys the paclet resource, catalogs its published pages, publishes the site and checks it. Repository submission is enabled by `"Submit" -> True`.
- The result includes `"Build"`, `"Resource"`, `"Site"`, `"Check"` and `"Submission"`. A skipped step has result `None`.
- Use `"DryRun" -> True` to build the documentation, prepare and verify the archive, and inspect the resource metadata. Publication and repository submission are skipped. Code in documentation examples still runs when the documentation is built.
- `"BuildOptions"` controls conversion to authoring notebooks. `"ResourceOptions"` controls archive preparation and deployment. An `"EvaluationKernel"` in the build options is used for the archive load check unless the resource options specify another.
- To link to a dependency's documentation site, include `"ResourceOptions" -> {"DependencySites" -> <|"WolframInstitute/PureMath" -> "https://www.wolframcloud.com/obj/wolframinstitute/PureMath"|>}`. The site uses the URL fragment for the page, so links open the page at the top. Redeploy the resource to update links in embedded notebooks.
- Top-level `"Build" -> False` skips authoring notebook conversion. To reuse a previously built archive, also pass `"Build" -> False` in `"ResourceOptions"`. Deploy-time site options apply to the deployed site. The reused archive retains its recorded settings.

| | | |
|---|---|---|
| `"ExtraAssets"` | `None` | with `"VersionHistory" -> True`, supply `"Directory"` and the local `"Manifest"` name to publish verified files outside the archive and protect their version from purge |
| `"Account"` | `Automatic` | the Wolfram ID that must be connected |
| `"Build"` | `True` | whether to build the documentation first |
| `"Check"` | `True` | whether to check the site; what fails is checked again for up to two minutes, while the cloud renders the new pages |
| `"Submit"` | `False` | whether to submit the paclet to the Paclet Repository |
| `"DryRun"` | `False` | build and scrape, deploy nothing |
| `"InstallDependencies"` | `False` | install declared dependencies (`"Required"`, `All`, or a list of names) before building documentation |
| `"DependencyDirectory"` | `Automatic` | where `"InstallDependencies"` installs: by default the paclet's `build/dependencies`, loaded for the build, the deploy's load check and the bundling; a directory, or `None` for the user paclet repository |
| `"BundleDependencies"` | `False` | package selected declared dependencies (`"Required"`, `All`, or a list of names) as an `"Asset"` extension inside the published `.paclet` archive |
| `"BuildOptions"` | `{}` | options for `BuildPacletDocumentation` |
| `"ResourceOptions"` | `{}` | options for `DeployPacletResource`, such as `"Archive"` or `"Exclude"`; the submission builds its archive with them too |
| `"VersionHistory"` | `False` | retain each release with its package and notebooks, show a version selector and install command, and publish an owner-only administration page |
| `"SiteOptions"` | `{}` | options for `DeployPacletPage`; a `"Source"` among them wins over the paclet's own, and `"ViewSource" -> False` publishes no sources and shows none |
| `"CheckOptions"` | `{}` | options for `CheckPacletPage`, such as `"Pages" -> 50` for a sample of a large site |
| `"Monitor"` | `False` | whether every step prints a line as it goes |

- PacletPage releases itself with `PublishPacletPage`, in its `release.wls`.

- The archive catalog records the public shell options, including `"Footer"`, `"VersionLabel"` and `"SymbolsRail"`. An installed paclet uses them when opened with `PacletPage`. Explicit options override the recorded values.

- A deploy with `"Build" -> False` in `"ResourceOptions"` uses the archive recorded by the earlier build. `"SiteOptions"` shape the site at deploy time. The archive keeps the presentation settings from its build.

## Basic Examples

Copy the bundled Greetings example paclet to a temporary directory:

```wl
dir = CopyDirectory[
    PacletObject["WolframInstitute/PacletPage"]["AssetLocation", "Example"],
    FileNameJoin[{$TemporaryDirectory, CreateUUID["Greetings-"]}]
]
```

Run a dry release of the bundled example and inspect its report:

```wl
release = PublishPacletPage[dir, "Greetings", "DryRun" -> True]
```

Find the built archive in the release report:

```wl
release["Resource", "Archive"]
```

Remove the temporary copy:

```wl
DeleteDirectory[dir, DeleteContents -> True]
```

---

Publish a documentation site and show its paclet version in the header:

```wl
#| eval: false
PublishPacletPage["MyPaclet", "MyDocs",
    "Account" -> "publisher@example.org",
    "SiteOptions" -> {"VersionLabel" -> True}
]
```
