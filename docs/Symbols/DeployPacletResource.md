---
Template: Symbol
Name: DeployPacletResource
Context: WolframInstitute`PacletPage`
Paclet: WolframInstitute/PacletPage
URI: WolframInstitute/PacletPage/ref/DeployPacletResource
Keywords: [paclet resource, deploy, cloud, PacletBuild, DeployedResources]
SeeAlso: [BuildPacletDocumentation, SubmitPacletResource, PublishPacletPage, DeployPacletPage]
RelatedGuides: [PacletPage]
RelatedTutorials: [PublishingADocumentationSite]
---

## Usage

`DeployPacletResource[dir]` builds the paclet in *dir* afresh, checks the archive holds every documentation page, and deploys the paclet resource publicly to the connected cloud account.

## Details & Options

- It is what the definition notebook's Deploy button does, without a front end: the paclet's resource page and documentation pages are published at `DeployedResources/Paclet/<Publisher>/<Name>` in the connected account.
- `dir` needs its documentation notebooks and `ResourceDefinition.nb`, which `BuildPacletDocumentation` writes.
- The archive is built afresh into `build/` every time, in a kernel of its own, since the deploy packs the archive it finds there; `PacletBuild` also turns the documentation notebooks into finished pages. A build that fails on the pages still succeeds, with none, so nothing is deployed unless the archive holds a page for every documentation notebook, or lacks no more than `"MaxFailures"` of them: `Automatic` allows three or a hundredth of the pages, whichever is more, and names them in a `DeployPacletResource::missing` message.
- The archive is then loaded in a fresh kernel, extracted to a temporary directory: its primary context must load without a message, from there, at the archive's version. The kernel that deploys has the paclet's source loaded, so it cannot tell. A message about two of the kernel's own packages defining one symbol, which names none of the paclet's contexts, does not count.
- With `"EvaluationKernel"`, for a paclet that loads only on another kernel, the archive is loaded the same way on a fresh kernel of that spec, over its link, in at most fifteen minutes; given by template, the kernel of the `"Paclet"` template, else the first one given.
- Both fresh kernels load the paclet directories this kernel has loaded with `PacletDirectoryLoad`, such as the paclet's dependencies, but never the paclet's own source or another copy of it.
- A symbolic link in the paclet that leads outside it would put what it leads to in the archive, such as a runtime the paclet links to from a toolchain on this computer. Such a link is refused, unless `"Exclude"` leaves it out. `"Exclude"` takes string patterns for paths within the paclet, such as `"LibraryResources/*/libruntime*"`; the archive is then built from a copy of the paclet without them.
- A paclet whose `PacletInfo.wl` declares LibraryLink libraries must have some in the archive, under the extension's root. A check of the paclet's own, given as `"ArchiveCheck"`, is applied to the built archive's file name last, and must give `True`.
- With `"Incremental" -> True`, the pages built last time are kept, in `build/`, and only pages whose documentation notebook changed are built again; pages whose notebook is gone are removed. A page also depends on the guides that link to it, so a whole build, the default, is the one to publish after the guides change.
- A file the cloud fails to write, the archive or a documentation file, is sent again, three times in all, before the deploy stops on it. An upload that stalls is cut after two minutes and ten seconds a megabyte, and sent again the same way.
- The archive deployed is the one the build made and checked, byte for byte: the definition notebook's scrape is handed it rather than packing the built paclet again, so that a deploy with `"Build" -> False` after a dry run finds the archive `build/archive.wl` records.
- The archive ships the catalog of its documentation, `Documentation/English/PacletPageCatalog.json`, each page's title, keywords and place among the guides, as JSON, which reading never evaluates, so an install opens the catalog without reading the notebooks.
- A built symbol page's summary, which search shows, starts with its usage: the stock build flattens a paclet symbol's link there into its box's text, so the page's summary is made again with the link's label, as `Name[args] gives ...`.
- With `"Parallel" -> n`, the changed pages are built in `n` kernel processes before `PacletBuild` runs, in two shares a process, each share in one stock documentation build, which reads the whole documentation tree once, with `"TimeConstraint"` seconds a page, and then tidied in the same process; `PacletBuild` builds and tidies whatever they did not, makes the search indexes and packs the archive. `"Parallel" -> True` starts as many processes as the processors and the memory allow. A process that outlasts its time, or builds none of its pages for a page's time and ten minutes, is stopped with the kernels and front ends it started, and its pages get one more process. Every process ends what it started before it exits, its front ends and then its kernels, so that none of them outlives it.
- The resource page is complete from its first visit, on any cloud subscription: its Details, the definition's examples, the main guide, the hero image (or the image given as `"HeroImage"`) and the source link. It has an Examples section only when the definition has examples: an example notebook that holds no input cell is left out, and with it the section's heading. Deploying again replaces the page, the main guide, the example notebooks and the documentation in place, so they stay readable throughout; the pages the new documentation no longer has are deleted once the deploy is complete.
- Deploying again writes only the documentation notebooks whose content changed, or that the cloud lacks, and makes again only the pages they are shown in whose notebook, sidebar or resource details changed: a private record beside the resource keeps what each deploy wrote. A notebook's content leaves out what every build makes afresh, its cells' ids and the time it was built, so a paclet built whole again deploys only what changed. `"Upload" -> All` writes and makes everything again; `"Upload" -> "Documentation"` or `"Pages"`, only that.
- A page's link to a symbol, guide or tech note of a paclet its `PacletInfo.wl` names under `"Dependencies"`, which the converter makes for a name the paclet has no page for, leads to that paclet's published page: where the dependency is deployed beside the paclet, on the same account, or else on the Paclet Repository, whichever has the page. A link to a page published in neither place shows its label alone. The deploy reads each such page's status once, anonymously, as `CheckPacletPage` reads pages.
- The deploy makes each documentation notebook into its web page. It keeps each page it makes in `build/transform`, keyed by everything the page is made from: the notebook, its links into the paclet and whether a page is there for each, where its links into the paclet's dependencies lead, the transform's options, the version of the stock transform and the code of PacletPage's own part in it, so a PacletPage release that leaves that code as it was keeps every page; and the form a symbol copies as, which names the paclet's version, for a page that shows one of the symbols its PacletInfo declares, so a new version of the paclet keeps the pages that show none, and every page of a paclet that declares none. A notebook's Module locals, whose numbers change each time its examples are evaluated, count by where they first appear, also where a message's text names one, so a page evaluated again with the same outputs is neither made nor uploaded again. A page made before is taken from there, and a completed deploy deletes the ones it did not use.
- With `"Parallel"`, a paclet with many pages has them made over parallel kernels, launched for the deploy; a page that fails there, or takes over five minutes, is made again in the deploying kernel.
- With `"Build" -> False`, the deploy takes the archive an earlier run built, such as a dry run in another process, rather than building it again; it must have been built from the same sources, every file of the paclet but `build/` and hidden ones, or nothing is deployed.
- With `"Build" -> Automatic`, the deploy takes that archive when the same sources and the same PacletPage and Wolfram version built it, and builds a new one otherwise, so a release after its own dry run builds nothing again.
- The documentation pages' sidebar lists a paclet's guides as a tree when it has more than one, as the site does: under the guide named after the paclet, which the resource page shows, each guide that a guide's section headings link, then the guides the tree does not reach. A branch stays open or closed, and the sidebar keeps its scroll, as a reader moves between the pages.
- The documentation is written in blocks, over the parallel kernels when there are some and every one acts as the connected account, and then gets the resource's permissions, directory by directory.
- The pages to make are deployed in blocks over the parallel kernels too, when every one acts as the connected account and makes a page's deploy exactly as the deploying kernel does; otherwise, and for a page not made there, the deploying kernel makes it.
- A failed cloud write stops the deploy at once, with a `DeployPacletResource::write` message, and the result is a `Failure` whose `"Step"` names where it stopped. Nothing has been deleted then, so the resource keeps serving its pages; deploy again.
- The resource page links the paclet's symbols in its examples, so that copied code runs in a fresh kernel, for the symbols the archive's `PacletInfo.wl` declares in its Kernel extension, whatever other copy of the paclet this computer has. A paclet that declares none gets the public symbols the fresh kernel found, in the archive's `PacletInfo.wl` only; `"Symbols"` gives the list instead, or `None` leaves the archive as built.
- A linked symbol copies as code that names no version. When evaluated, it checks the latest archive that `"Archive"` publishes or retrieves the current resource metadata. It installs the published version if the paclet is missing or older and keeps existing versions. The copied code is stable across releases, so a version bump alone does not force the page to be written again.
- With `"VersionPinned" -> True`, the code names the version it was copied from. Where that version alone is installed, the paclet is found by name; otherwise every installed version is uninstalled and that one installed, from the archive of that version `"Archive"` publishes, or else from the resource. A copy loaded with [PacletDirectoryLoad]() is not installed, and stays.
- The scrape leaves the paclet's code unlinted, since it says nothing about the documentation. When the scrape fails, `DeployPacletResource::blockers` names the errors the definition notebook's own check finds.
- With `"Monitor" -> True`, the deploy prints each step as it starts it, from the archive's build on, and a line at least once a minute while a step runs.
- The deployed resource records, in its `MetaInformation`, the paclet's version and the git commit it was built from. A version already deployed from another commit, or with no commit recorded, is refused before anything is built, since what installs as that version would silently change; `"Republish" -> True` replaces it. Outside a git checkout the commit is unknown, so give it as `"Commit"`.
- With `"Archive" -> dir`, the built archive is also published in the cloud directory `dir`, as `<Publisher>__<Name>.paclet`, the latest, and with its version in the name, so `PacletInstall` can install it from a URL alone. Each copy has its SHA-256 beside it, `<copy>.sha256` as `sha256sum` writes it, with the copy's permissions, which a pinned install checks the archive against. The versioned archive records the commit too, and is refused the same way.
- With `"SourceArchive" -> dir`, the paclet as it is authored is published in `dir` too, its documentation notebooks unbuilt, as `<Publisher>__<Name>-source.paclet`, the latest, and `<Publisher>__<Name>-source-<version>.paclet`: everything in the paclet's directory but `build/`, hidden files and what `"Exclude"` leaves out. It is a working copy to extract, edit and build again elsewhere; it records the commit, and its versioned copy is refused as the built archive's is.
- The deployed resource has the paclet's version as its `"Version"`.
- The result has `"Resource"`, the resource's URL; `"Account"`, the account it is deployed as, `None` offline; `"Deployed"`; `"Archive"`, the built archive; `"Pages"`, the documentation pages in it; `"Documentation"`, how many pages changed, were removed and were built in parallel, which did not build, and, by page, the flags of the pages the documentation build leaves out, which the archive goes without and a message names; `"DeclaredSymbols"`, how many symbols the archive was given, if any; `"HeroImage"`, whether the page has one; `"Install"`, the archive's URLs when `"Archive"` publishes it; `"SourceArchive"`, the source archive's, when `"SourceArchive"` publishes it; `"ArchiveSize"`; `"Version"`; `"Commit"`; `"Load"`, the fresh kernel's report; and `"AppearanceElements"`, whether the account's subscription takes the resource notebooks' appearance settings: `False` where it refuses them and the notebooks deploy with the cloud's standard toolbar, `None` when nothing was deployed; `"Removed"`, how many documentation pages the new documentation no longer has were deleted; `"Written"`, how many documentation files were written and pages made, and how many pages were unchanged; and `"Transformed"`, how many notebooks were made into web pages, taken from `build/transform`, and made again in the deploying kernel.
- A dry run writes nothing to the cloud. With a session, the account check and the version gate report what a real deploy would refuse, and the dry run goes on; as another account than `"Account"`, it has no deployment to gate. Without a cloud session it runs offline: it builds and loads the archive, without the account check, the version gate, the deploy location and the scrape, which all need a session, so a build server needs no credentials for it.
- The following options can be given:

| Option | Default | Description |
|---|---|---|
| `"Account"` | `Automatic` | the Wolfram ID that must be connected |
| `"DryRun"` | `False` | do everything but the deploy |
| `"DocumentationSource"` | `Automatic` | the authoring notebooks to build from, when `Documentation` holds pages already built |
| `"HeroImage"` | `Automatic` | the resource page's image: by default the definition notebook's; an image, a file, or `None` |
| `"Examples"` | `Automatic` | the resource page's Examples section: by default only when the definition's example notebook holds an example; `True`, always, as the stock page; `False`, never |
| `"Archive"` | `None` | a cloud directory to publish the archive in, for `PacletInstall` |
| `"Commit"` | `Automatic` | the commit the release records; by default the paclet's git commit, marked `+dirty` and a hash of its sources when it has uncommitted changes |
| `"Republish"` | `False` | whether to replace a version deployed from another commit |
| `"LoadCheck"` | `True` | whether to load the built archive in a fresh kernel first |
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
| `"VersionPinned"` | `False` | whether a linked symbol's copied code installs the version it was copied from, rather than the latest |
| `"BundleDependencies"` | `False` | package selected declared dependencies (`"Required"`, `All`, or a list of names) as `.paclet` archives under `Assets/Dependencies/` registered as an `"Asset"` extension for offline installation |
| `Permissions` | `"Public"` | the resource's permissions |

## Basic Examples

A copy of the example paclet that comes with PacletPage, with its documentation built:

```wl
dir = CopyDirectory[PacletObject["WolframInstitute/PacletPage"]["AssetLocation", "Example"], FileNameJoin[{$TemporaryDirectory, CreateUUID["Greetings-"]}]]
```

```wl
BuildPacletDocumentation[dir]
```

A dry run builds the archive, checks its pages and scrapes the resource, but deploys nothing:

```wl
deploy = DeployPacletResource[dir, "DryRun" -> True]
```

Where the resource would be published:

```wl
deploy["Resource"]
```

How many documentation pages the archive holds:

```wl
deploy["Pages"]
```

How the archive loaded, alone, in a fresh kernel:

```wl
deploy["Load"]
```

How big the archive is:

```wl
deploy["ArchiveSize"]
```

The copy is no longer needed:

```wl
DeleteDirectory[dir, DeleteContents -> True]
```

## Possible Issues

A copy of the example paclet, with its documentation built:

```wl
dir = CopyDirectory[PacletObject["WolframInstitute/PacletPage"]["AssetLocation", "Example"], FileNameJoin[{$TemporaryDirectory, CreateUUID["Greetings-"]}]];
BuildPacletDocumentation[dir];
```

A resource is deployed only from the account `"Account"` names; any other connected account is refused before anything is built:

```wl
DeployPacletResource[dir, "Account" -> "someone@example.org"]
```

```wl
DeleteDirectory[dir, DeleteContents -> True]
```
