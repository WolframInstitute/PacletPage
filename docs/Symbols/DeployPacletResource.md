---
Template: Symbol
Name: DeployPacletResource
Context: WolframInstitute`PacletPage`
Paclet: WolframInstitute/PacletPage
URI: WolframInstitute/PacletPage/ref/DeployPacletResource
Keywords: [paclet resource, deploy, cloud, PacletBuild, DeployedResources]
SeeAlso: [BuildPacletDocumentation, SubmitPacletResource, PublishPacletPage, DeployPacletPage]
RelatedGuides: [PacletPage]
RelatedTutorials: [PublishingADocumentationSite, PublishingVersionedAssets]
---

## Usage

<code>[DeployPacletResource]()[*dir*]</code> builds and checks the paclet in *dir*, then deploys its resource to the connected Wolfram Cloud account.

## Details & Options

- Build the authoring notebooks and the definition notebook with <code>[BuildPacletDocumentation]()</code> first. If the documentation directory already contains finished notebooks, supply the authoring notebooks with `"DocumentationSource"`.
- The archive is checked for its documentation pages and LibraryLink files where applicable. By default a fresh kernel checks that it can load the paclet's primary context. Use `"EvaluationKernel"` for a paclet that loads on a different kernel.
- `"Build" -> True` builds an archive. `False` requires a matching recorded archive. `Automatic` reuses a compatible recorded archive or builds a new one. Use `"DryRun" -> True` to prepare and inspect a release without deploying it.
- Exclude any symbolic link that points outside the paclet. To package dependencies for offline installation, specify them with `"BundleDependencies"`.
- The deployment publishes the resource page, its documentation and an optional public archive. A repeat deploy reuses unchanged documentation files and HTML wrappers when their records and cloud objects are present. See [Caching a Documentation Build](paclet:WolframInstitute/PacletPage/tutorial/CachingADocumentationBuild).
- Copied symbol examples check the latest published version when evaluated. The **Check latest version** icon keeps the check compact in notebook input. The check installs the published release when the local copy is missing or older.
- The report includes `"Resource"`, `"Archive"`, `"Pages"`, `"Load"` and `"Deployed"`. Run <code>[DeployPacletPage]()</code> or <code>[PublishPacletPage]()</code> to publish the documentation site.

| | | |
|---|---|---|
| `"ExtraAssets"` | `None` | supply `"Site"`, `"Directory"` and the local `"Manifest"` name to stage public versioned files without advancing the site index |
| `"Account"` | `Automatic` | the Wolfram ID that must be connected |
| `"DryRun"` | `False` | do everything but the deploy |
| `"DocumentationSource"` | `Automatic` | the authoring notebooks to build from, when `Documentation` holds pages already built |
| `"HeroImage"` | `Automatic` | the resource page's image: by default the definition notebook's; an image, a file, or `None` |
| `"Examples"` | `Automatic` | the resource page's Examples section: by default only when the definition's example notebook holds an example; `True`, always, as the stock page; `False`, never |
| `"DependencySites"` | `<||>` | map declared dependency names to public PacletPage site URLs. Links to symbols, guides and tutorials listed there open the site at the page. Other links keep the resource and Paclet Repository fallbacks |
| `"Archive"` | `None` | a cloud directory to publish the archive in, for `PacletInstall` |
| `"PageFeatures"` | `<||>` | an association with `"CitationURL"` for canonical symbol citations and `"FeedbackFormURL"` for a page-specific feedback link in built notebooks |
| `"Commit"` | `Automatic` | the commit the release records; by default the paclet's git commit, marked `+dirty` and a hash of its sources when it has uncommitted changes |
| `"Republish"` | `False` | whether to replace a version deployed from another commit |
| `"LoadCheck"` | `True` | check the archive in a fresh kernel. For paclets without a Kernel extension, verify identity, documentation and declared assets |
| `"EvaluationKernel"` | `None` | the kernel the archive is checked to load alone on, a command or an association as `BuildPacletDocumentation` takes it, for a paclet that loads only there; `None` checks it in a fresh kernel of this Wolfram |
| `"Exclude"` | `{}` | patterns for the paths within the paclet the archive leaves out |
| `"ArchiveCheck"` | `None` | a function of the built archive that must give `True` |
| `"Symbols"` | `Automatic` | the symbols the archive declares, when the paclet declares none |
| `"Incremental"` | `False` | whether to build only the pages whose notebooks changed |
| `"Parallel"` | `False` | the number of processes that build the changed pages and kernels that make them into web pages, or `True` |
| `"TimeConstraint"` | `900` | the seconds a page may take in those processes |
| `"Monitor"` | `False` | whether to print each step of the deploy |
| `"Upload"` | `Automatic` | what to write and make whatever changed: `All`, `"Documentation"` or `"Pages"`; `Automatic`, only what changed |
| `"Build"` | `True` | whether to build the archive, take the one an earlier run built from the same sources (`False`), or take that one where it was built alike and build otherwise (`Automatic`) |
| `"MaxFailures"` | `0` | how many documentation pages the archive may lack: a number, `Automatic` or `Infinity` |
| `"SourceArchive"` | `None` | a cloud directory to publish the paclet as it is authored in, for editing elsewhere |
| `"VersionPinned"` | `False` | Use the documentation release's exact version in copied symbol code |
| `"BundleDependencies"` | `False` | package selected declared dependencies (`"Required"`, `All`, or a list of names) as `.paclet` archives under `Assets/Dependencies/` registered as an `"Asset"` extension for offline installation |
| `Permissions` | `"Public"` | the resource's permissions |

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

Build the archive and check it in a dry run:

```wl
deployment = DeployPacletResource[dir, "DryRun" -> True]
```

Read how many documentation pages the archive contains:

```wl
deployment["Pages"]
```

Inspect the fresh-kernel load result:

```wl
deployment["Load"]
```

Remove the temporary copy:

```wl
DeleteDirectory[dir, DeleteContents -> True]
```

---

Deploy an already built archive from the publishing account:

```wl
#| eval: false
DeployPacletResource["MyPaclet", "Build" -> False, "Account" -> "publisher@example.org"]
```
