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

## Manage paclet dependencies

Declare required and optional libraries in the consumer's `PacletInfo.wl`. Use `PacletDependencyInformation[owner]` to inspect the installed versions and `PacletDependencyDialog[owner]` to manage them from a notebook. A documentation build can install pinned versions in its own build directory. See [Dependency Management](docs/Tutorials/DependencyManagement.md) for the manifest fields and loader setup.

## Build and test PacletPage

```bash
wl -f build.wls
wl -f run-tests.wls
```

`build.wls` builds the notebooks without publishing or submitting anything. For an archive dry run, use `wl -f release.wls --dry-run`. The release command uses the connected Wolfram Cloud account specified by `PACLETPAGE_ACCOUNT` and defaults to the Wolfram Institute account.

The browser tests use Chromium and `playwright-core`. Run `node --test Tests/*.test.cjs` and set `CHROME_BIN` to select an alternate Chromium executable.
