# PacletPage

PacletPage converts Markdown to Wolfram documentation notebooks, builds and checks release archives, and publishes searchable documentation sites to Wolfram Cloud.

- [Documentation site](https://www.wolframcloud.com/obj/wolframinstitute/PacletPage)
- [Paclet resource](https://www.wolframcloud.com/obj/wolframinstitute/DeployedResources/Paclet/WolframInstitute/PacletPage)

## Install

Install from the public paclet resource:

```wl
PacletInstall[ResourceObject[
    "https://www.wolframcloud.com/obj/wolframinstitute/DeployedResources/Paclet/WolframInstitute/PacletPage"
]]
```

Load the package:

```wl
Needs["WolframInstitute`PacletPage`"]
```

## Build and preview

Put the documentation sources in `docs/` and the paclet resource definition in `ResourceDefinition.md`. A page's Markdown frontmatter sets its template and URI. The builder uses [MarkdownToNotebook](https://github.com/WolframInstitute/MarkdownToNotebook) to render the pages and evaluate their examples.

Build the authoring notebooks:

```wl
BuildPacletDocumentation["path/to/MyPaclet"]
```

Render the notebooks to a local HTML site:

```wl
BuildPacletPageSite["path/to/MyPaclet"]
```

Open the file identified by `"Site"` from a local web server. The [publishing tutorial](docs/Tutorials/PublishingADocumentationSite.md) walks through a complete preview with the bundled example paclet.

## Render an essay

`BuildBlogEssay` turns one markdown file with MarkdownToNotebook's template `BlogEssay`, or the notebook made from it, into a self-contained HTML page. A click on a picture copies a cell with the code that makes it.

```wl
BuildBlogEssay["path/to/Essay.md"]
```

## Publish and verify

Use `PublishPacletPage` from a kernel connected to the publishing account. It builds the documentation, deploys the resource and documentation site, and runs public reachability checks.

Prepare the archive for inspection:

```wl
PublishPacletPage["path/to/MyPaclet", "MyPaclet", "DryRun" -> True]
```

Publish the resource and site with the paclet version in the header:

```wl
PublishPacletPage["path/to/MyPaclet", "MyPaclet",
    "Account" -> "publisher@example.org",
    "SiteOptions" -> {"VersionLabel" -> True}
]
```

Use `"BuildOptions"`, `"ResourceOptions"` and `"SiteOptions"` to configure the respective steps. With `"Submit" -> True`, the workflow also submits the resource for Wolfram Paclet Repository review.

| Function | Use |
|---|---|
| `PacletPageCatalog` | Read the documentation index of a local or published paclet |
| `PacletPageFiles` | Generate the HTML shell and notebook frame |
| `DeployPacletPage` | Publish a site for an existing catalog |
| `DeployPacletResource` | Build, check and deploy a paclet resource |
| `SubmitPacletResource` | Submit a checked archive to the Paclet Repository |
| `CheckPacletPage` | Check a site and its pages as a public reader |
| `SetPacletPagePermissions` | Change permissions on a cloud resource tree |

Copied symbol examples check the latest published paclet version when evaluated. Set `"VersionPinned" -> True` in the resource options to copy code for the version displayed by the documentation.

A site can show source notebooks and collect feedback. The publishing account owns the site's feedback Databin. Use `PacletPageFeedback` to read submissions and `SetPacletPageFeedbackStatus` to record decisions.

See [Optional documentation features](docs/OptionalPageFeatures.md) for a copyable install command, release switching, owner administration, citations, feedback and collapsed Details previews.

Keep the build directories between runs to reuse generated notebooks and web transforms. See [Caching a Documentation Build](docs/Tutorials/CachingADocumentationBuild.md) for what each cache retains and how to verify reuse.

## Versioned files outside the archive

Follow [Publishing Versioned Assets](docs/Tutorials/PublishingVersionedAssets.md) to add a downloadable dictionary to the sample paclet and verify it offline.

Declare `{"Asset", "Assets" -> {{"BridgeManifest", "Assets/bridges.json"}}}` in the paclet extensions. Include the small manifest in the paclet. Stage each payload under `extra-assets/<sha256>/<filename>`. Keep that directory out of version control. PacletPage excludes it from the build and verifies the finished ZIP.

For a sample release, write the manifest from the exact bytes you will publish. Replace the account, site and paclet identity with yours.

```wl
p = PacletObject[File[dir]];
stage = FileNameJoin[{dir, "extra-assets"}];
sha = FileHash[source, "SHA256", "HexString"];
leaf = FileNameTake[source];
CreateDirectory[FileNameJoin[{stage, sha}], CreateIntermediateDirectories -> True];
CopyFile[source, FileNameJoin[{stage, sha, leaf}]];
base = "https://www.wolframcloud.com/download/demo/BridgeVersions/" <> p["Version"] <> "/Assets/";
Export[FileNameJoin[{dir, "Assets", "bridges.json"}],
    <|"schemaVersion" -> 1, "paclet" -> p["Name"], "version" -> p["Version"],
      "assets" -> {<|"id" -> "demo", "bytes" -> FileByteCount[source],
        "sha256" -> sha, "url" -> base <> sha <> "/" <> leaf|>}|>, "RawJSON"];
spec = <|"Directory" -> stage, "Manifest" -> "BridgeManifest"|>;
release = PublishPacletPage[dir, "Bridge", "VersionHistory" -> True,
    "ExtraAssets" -> spec, "DryRun" -> True];
pin = release["Resource"]["ExtraAssets"]["ManifestSHA256"];
```

Record the pin with the consumer. Remove the dry-run option for publication. The publisher verifies each public file before writing the exact manifest bytes and promotes the site index last. A changed manifest requires a new version. Versions with pinned assets are protected from owner purge. Direct `DeployPacletResource[dir, "ExtraAssets" -> Append[spec, "Site" -> "Bridge"]]` stages the files without promoting the index. Use `CheckPacletPage[catalog, "Bridge", "ExtraAssets" -> All]` after promotion.

```wl
p = PacletObject[{"Demo/Bridge", "1.0.0"}];
meta = PacletPageAssetInformation[p, "demo", "ManifestSHA256" -> pin];
file = PacletPageAsset[p, "demo", "ManifestSHA256" -> pin, "AllowDownload" -> True];
```

Metadata reads and default file lookups are offline. Handle `Failure` before using a file. Cached files stay available for lazy readers and are verified on each lookup.

## Manage paclet dependencies

Declare required and optional libraries in the consumer's `PacletInfo.wl`. Use `PacletDependencyInformation[owner]` to inspect the installed versions and `PacletDependencyDialog[owner]` to manage them from a notebook. A documentation build can install pinned versions in its own build directory. See [Dependency Management](docs/Tutorials/DependencyManagement.md) for the manifest fields and loader setup.

## Build and test PacletPage

```bash
wl -f build.wls
wl -f run-tests.wls
```

`build.wls` builds the notebooks without publishing or submitting anything. For an archive dry run, use `wl -f release.wls --dry-run`. The release command uses the connected Wolfram Cloud account specified by `PACLETPAGE_ACCOUNT` and defaults to the Wolfram Institute account.

The browser tests use Chromium and `playwright-core`. Run `node --test Tests/*.test.cjs` and set `CHROME_BIN` to select an alternate Chromium executable.
