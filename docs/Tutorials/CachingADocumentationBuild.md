---
Template: TechNote
Name: CachingADocumentationBuild
Title: Caching a Documentation Build
Context: WolframInstitute`PacletPage`
Paclet: WolframInstitute/PacletPage
URI: WolframInstitute/PacletPage/tutorial/CachingADocumentationBuild
Keywords: [cache, build, documentation, definitions, examples, archive, transform, deploy]
RelatedGuides: [PacletPage]
RelatedTutorials: [PublishingADocumentationSite]
---

## Follow the work from source to site

When a change makes a build or deploy do more work than expected, start with the first phase that reports misses. Example results, authoring notebooks, the archive, web transforms, documentation uploads, and HTML wrappers each have their own inputs. A later phase can reuse its result even when an earlier phase has work to do.

### Example evaluation

<code>[BuildPacletDocumentation]()</code> keeps the converter's example results under the cache directory. An example's key includes its code and the preceding code it runs after, as grouped by `"EvaluateSeparator"`. With definition keys, the build also checks the definitions reached by the example and its setup. Editing a code cell, changing the setup or evaluation boundaries, or changing a definition the example reaches can invalidate an output. An earlier section may run again to supply state for a later cache miss.

A prose edit can require a new notebook while reusing the outputs of its examples. Check the build result's `"Evaluated"` list to see which pages needed fresh evaluation. Keep the example results and their records together by retaining the entire `"CacheDirectory"`, which defaults to `build/cache`.

### Authoring notebooks

A notebook key includes the page's identity and Markdown, its converter and conversion options, related guide information, and the code that the page depends on. A symbol's *cone* is its definition and the definitions it reaches, directly or through other symbols. Pages name symbols in prose, code, frontmatter, and file names. A change to a private helper can therefore invalidate the page of a public function that calls it and any guide that names that function.

The build also keys on shared inputs such as the paclet metadata, converter, code changes that affect the whole paclet at load time, and unassigned runtime files. A runtime file named by a definition or page can affect only the keys that reach it. `"CacheVersion" -> False` excludes the paclet's version from the shared build key. `"CacheKey" -> "Code"` uses the whole code with its dependencies, and the build can fall back to that mode when it cannot scan definitions. `"UseCache" -> False` bypasses notebook and example reuse.

Keep the same cache directory for repeated builds. A complete build can prune entries it no longer uses. Use a separate copy of the cache for experiments with different build inputs.

### Archive reuse

<code>[DeployPacletResource]()</code> can take the archive recorded in `build/archive.wl`. The record checks the archive's SHA-256 and the build inputs, including the package files, authoring notebooks, and archive-affecting options such as `"Exclude"`, `"Symbols"`, and `"BundleDependencies"`. An edit to a packaged file can require a new archive even when all authoring notebooks are cached.

`"Build" -> Automatic` reuses a matching record from the same builder and Wolfram version, including the presentation settings used in the shipped catalog where applicable. `"Build" -> False` requires a recorded archive from the current build inputs. A `"DryRun" -> True` can prepare and record an archive for that explicit reuse. Keep the archive and its record together, along with the authoring notebooks or the cache that restores them.

### Web transforms

The deploy prepares the built documentation notebooks for web embedding and stores the results in `build/transform`. A transform key includes the notebook's content with generated identifiers and timestamps normalized, relevant transform code and options, and how the notebook's links resolve. A page can need a new transform if its own content changes, if a link gains or loses a destination, or if the rules for linking and copying declared paclet symbols change. Changing the declared-symbol catalog can affect transforms for pages that show declared symbols. The version used in copied code can matter when `"VersionPinned" -> True`.

Retain `build/transform` across deployments. This store is under the paclet's build directory, even when `"CacheDirectory"` for authoring notebooks points elsewhere.

### Documentation uploads

The publisher checks each transformed documentation file's content against the private deployment record at the destination. It writes files whose normalized content changed, files with no matching record, and files missing from the cloud. A transform may run again and produce content the destination already has.

Keep the published files and their private deployment record at the same destination. For ordinary reuse, leave the resource option `"Upload"` at `Automatic`. `"Upload" -> "Documentation"` or `All` forces documentation writes.

### HTML wrappers

A documentation page's HTML wrapper depends on its URL, the notebook's content signature, the page template and the resource details it displays, the deployment options, and the sidebar HTML. Adding a guide to a shared sidebar can require new wrappers for unchanged pages, with all their notebook transforms still available in the cache. Preserve the deployed wrappers and their private page-signature record to reuse them. `"Upload" -> "Pages"` or `All` forces wrapper writes.

<code>[DeployPacletPage]()</code> also publishes the documentation site's outer shell and notebook frame. It generates those two site objects when called. Its optional authoring-notebook uploads have a separate record and their own `"Upload"` setting.

## Verify a same-commit redeploy

Run the same publication command twice for the same checkout and destination. Keep the generated files, build directories, local caches, and cloud deployment records from the successful first run. Keep the paclet version, Wolfram version, converter, dependency copies, page selection, and options the same. With <code>[PublishPacletPage]()</code>, pass `"Build" -> Automatic` inside `"ResourceOptions"` to check archive reuse. The top-level `"Build"` option controls whether the authoring notebook build runs.

Enable `"Monitor" -> True`. On the second run, read the results in phase order.

- `N pages: N cached, 0 to convert` accounts for all selected authoring notebooks. The build result's `"Converted"` and `"Evaluated"` lists are empty.
- `archive: the one build/archive.wl records, built from the same sources` confirms automatic archive reuse.
- `pages: N transformed before, 0 to transform` confirms a hit for each notebook in that transform batch. Check every batch and the resource result's `"Transformed"` summary.
- `documentation: 0 of N files to write` confirms that the existing documentation objects and their recorded content agree.
- `pages: 0 made, N unchanged` confirms reuse of the documentation HTML wrappers. The resource result's `"Written"` association reports `"Files"`, `"Pages"`, and `"UnchangedPages"` separately.

Check that the deploy succeeded and that every expected page was counted. A dry run can check the build and archive, while the cloud phases are measured by a completed deploy. Cache hits still involve checking inputs and destinations. The publishing command can also write the resource landing page, archive objects, and the site shell and frame. If authoring notebooks are published, check their separate `source notebooks` upload summary.

## Find the first unexpected miss

1. **Examples or notebooks.** Compare the restored cache directory, page selection, converter and parser versions, and options affecting the page. Read `"Evaluated"` separately from `"Converted"`. Use <code>[PacletPageDependencies]()</code> for a representative page with the build's dependencies and key options. Its `"Named"` and `"Reached"` lists help explain which definitions matter. Compare `"Code"` and `"Shared"` to see whether to look at a page's definitions or at the inputs common to the build.
2. **Definition scan.** Use <code>[PacletDefinitionScan]()</code> to compare symbol fingerprints and cones for the same source and dependency copies. Use a separate `"CacheDirectory"` when checking a fresh scan. Inspect `"FilesRead"`, `"Unloaded"`, and `"Outranked"`. An unloaded dependency can enter the shared key as whole code. Check the scan log for a fallback to whole-code keys.
3. **Archive.** Check for the recorded archive and record, confirm that the file still matches its recorded digest, and compare the package tree and authoring notebooks. A change to the builder or archive options can explain a miss with `"Build" -> Automatic`.
4. **Transforms.** Check that `build/transform` was restored before the deploy. Compare a missed notebook's content, the linked pages available at the destination, the declared-symbol catalog, and the transform settings and versions. Compare the contents of the same page at two stages before drawing a conclusion from a change in the number of pages.
5. **Cloud files and wrappers.** Confirm the destination account and resource path, the presence of the objects and their deployment records, and the `"Upload"` setting. When file writes are zero but wrapper writes are nonzero, compare the sidebar and the resource details used in the page template.

Change one input at a time once you have identified the relevant phase. Keep the successful baseline's logs and build state so you can compare another run against it.

## Try the notebook cache locally

Copy the small example paclet shipped with PacletPage to a temporary directory.

```wl
dir = CopyDirectory[
    PacletObject["WolframInstitute/PacletPage"]["AssetLocation", "Example"],
    FileNameJoin[{$TemporaryDirectory, CreateUUID["Greetings-"]}]
]
```

Build its authoring documentation pages with `"Definition" -> None` for this exercise.

```wl
first = BuildPacletDocumentation[dir, "Definition" -> None, "Parallel" -> False]
```

Repeat the same build in the same directory.

```wl
second = BuildPacletDocumentation[dir, "Definition" -> None, "Parallel" -> False]
```

Inspect the notebooks the second build reused.

```wl
FileBaseName /@ second["Cached"]
```

Check which pages needed fresh example evaluation.

```wl
second["Evaluated"]
```

Inspect a symbol page's dependencies before changing its code.

```wl
PacletPageDependencies[dir, FileNameJoin[{dir, "docs", "Symbols", "Greet.md"}]]
```

Remove the temporary copy created for this exercise.

```wl
DeleteDirectory[dir, DeleteContents -> True]
```
