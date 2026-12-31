---
Template: TechNote
Name: PublishingADocumentationSite
Title: Publishing a Documentation Site
Context: WolframInstitute`PacletPage`
Paclet: WolframInstitute/PacletPage
URI: WolframInstitute/PacletPage/tutorial/PublishingADocumentationSite
Keywords: [paclet, documentation, website, publish, preview, feedback, maintenance, release]
RelatedGuides: [PacletPage]
RelatedTutorials: [PublishingVersionedAssets, CachingADocumentationBuild]
---

## Preview a local paclet

A documentation site provides search, navigation, and feedback for the pages of a paclet. Start with a local preview, then publish to Wolfram Cloud when the pages are ready.

PacletPage includes a small paclet with Markdown sources for a guide and two symbol pages. Use a temporary copy so the preview can be removed after the exercise.

Copy the example paclet:

```wl
dir = CopyDirectory[
    PacletObject["WolframInstitute/PacletPage"]["AssetLocation", "Example"],
    FileNameJoin[{$TemporaryDirectory, CreateUUID["Greetings-"]}]
]
```

Build its documentation:

```wl
build = BuildPacletDocumentation[dir, "Parallel" -> False]
```

Inspect the catalog of local pages:

```wl
catalog = PacletPageCatalog[File[dir]]
```

List the page identifiers:

```wl
Keys[catalog["Pages"]]
```

From a kernel with a front end available, render the notebook pages as a local HTML site:

```wl
#| eval: false
preview = BuildPacletPageSite[dir]
```

Find the entry point to open in a browser:

```wl
#| eval: false
preview["Site"]
```

Remove the temporary copy when finished:

```wl
DeleteDirectory[dir, DeleteContents -> True]
```

## Publish to Wolfram Cloud

A published site uses a catalog with public notebook URLs. Supply a Paclet Repository name or the URL of a deployed paclet resource to <code>[PacletPageCatalog]()</code>. Use the deployed resource URL to keep the catalog tied to your own release.

Read the catalog of the published PacletPage resource:

```wl
#| eval: false
published = PacletPageCatalog[
    "https://www.wolframcloud.com/obj/wolframinstitute/DeployedResources/Paclet/WolframInstitute/PacletPage"
]
```

Use <code>[DeployPacletPage]()</code> to publish the catalog in your connected Wolfram Cloud account. Choose a site name for that account. The deployment returns the site URL under `"Site"`. A repeat deployment with the same name replaces the shell and frame at their existing URLs.

Publish a site with a version label:

```wl
#| eval: false
site = DeployPacletPage[published, "MyDocumentation", "VersionLabel" -> True]
```

## Verify the published site

<code>[CheckPacletPage]()</code> checks the shell, frame, selected notebook pages and feedback endpoints as a public reader. Review `"Checks"` for the URL and outcome of each check when `"OK"` is `False`.

Check every catalog page after publication:

```wl
#| eval: false
check = CheckPacletPage[published, site["Site"], "Pages" -> All]
```

Follow a guide link in the browser to check navigation. A missing page or a permission error can indicate that the catalog and its resource need to be updated together. Use <code>[SetPacletPagePermissions]()</code> on the specific resource tree if you own the objects and intend to change their permissions.

## Manage feedback and source links

A site can show an authoring notebook or Markdown source alongside the built page. Set `"Source"` to the paclet directory when you publish from a local checkout. Use `"ViewSource" -> False` when the site should show only built pages.

Readers use the **Feedback** button to report an issue with a page. The publishing account owns the feedback Databin. Use <code>[PacletPageFeedback]()</code> to read entries and <code>[SetPacletPageFeedbackStatus]()</code> to record their disposition. Set `"Feedback" -> False` to publish a site without the feedback form.

## Build and publish in one command

<code>[PublishPacletPage]()</code> builds documentation, deploys the paclet resource, publishes its site, and runs the public checks. Use `"DryRun" -> True` to prepare and inspect the archive locally before a release. Include `"Submit" -> True` only when you also intend to submit the paclet to the Wolfram Paclet Repository.

For files that readers can download separately, see [Publishing Versioned Assets](paclet:WolframInstitute/PacletPage/tutorial/PublishingVersionedAssets).

For repeated builds and releases, see [Caching a Documentation Build](paclet:WolframInstitute/PacletPage/tutorial/CachingADocumentationBuild).
