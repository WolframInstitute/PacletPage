---
Template: Symbol
Name: SubmitPacletResource
Context: WolframInstitute`PacletPage`
Paclet: WolframInstitute/PacletPage
URI: WolframInstitute/PacletPage/ref/SubmitPacletResource
Keywords: [Paclet Repository, submit, ResourceSubmit, definition notebook, headless]
SeeAlso: [BuildPacletDocumentation, DeployPacletResource, PublishPacletPage]
RelatedGuides: [PacletPage]
RelatedTutorials: [PublishingADocumentationSite]
---

## Usage

<code>[SubmitPacletResource]()[*dir*]</code> builds and checks the paclet in *dir* and submits it to the Wolfram Paclet Repository for review.

## Details & Options

- Build the authoring notebooks and the definition notebook with <code>[BuildPacletDocumentation]()</code> first. The definition supplies the submission metadata. The archive is checked for documentation pages and, by default, loaded in a fresh kernel.
- The connected Wolfram Cloud account must own the publisher. Use a newer paclet version than any already submitted or published.
- Use `"DryRun" -> True` to prepare the archive and inspect the submission report without sending it. A dry run can run without a cloud session. It does not confirm that the repository will accept the submission.
- If the paclet directory contains already built notebooks, supply the separate authoring notebooks with `"DocumentationSource"`. Use `"EvaluationKernel"` for the load check when the paclet runs on another kernel.
- The result includes `"Name"`, `"Version"`, `"Account"`, `"Submitted"`, `"Archive"` and `"Pages"`. The repository response appears under `"Result"` after submission.

| | | |
|---|---|---|
| `"Account"` | `Automatic` | the Wolfram ID that must be connected |
| `"DryRun"` | `False` | do everything but the submission |
| `"DocumentationSource"` | `Automatic` | the authoring notebooks to build from, when `Documentation` holds pages already built |
| `"LoadCheck"` | `True` | check the archive in a fresh kernel. For paclets without a Kernel extension, verify identity, documentation and declared assets |
| `"EvaluationKernel"` | `None` | the kernel the archive is checked to load alone on, a command or an association as `BuildPacletDocumentation` takes it, for a paclet that loads only there; `None` checks it in a fresh kernel of this Wolfram |
| `"Exclude"` | `{}` | patterns for the paths within the paclet the archive leaves out |
| `"ArchiveCheck"` | `None` | a function of the built archive that must give `True` |
| `"Symbols"` | `Automatic` | the symbols the archive declares, when the paclet declares none |
| `"Incremental"` | `False` | whether to build only the pages whose notebooks changed |
| `"Parallel"` | `False` | the number of processes that build the changed pages, or `True` |
| `"TimeConstraint"` | `900` | the seconds each page may take in those processes |
| `"BundleDependencies"` | `False` | Package selected dependency archives for offline installation |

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

Check the definition and archive for a repository submission:

```wl
submission = SubmitPacletResource[dir, "DryRun" -> True]
```

Read the version in the submission report:

```wl
submission["Version"]
```

Remove the temporary copy:

```wl
DeleteDirectory[dir, DeleteContents -> True]
```

---

Submit a reviewed definition from the publishing account:

```wl
#| eval: false
SubmitPacletResource["MyPaclet", "Account" -> "publisher@example.org"]
```
