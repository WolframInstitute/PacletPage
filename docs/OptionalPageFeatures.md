# Optional documentation features

PacletPage's own site enables version history in `release.wls`. Its notebook and site settings live in `DocumentationOptions.wl`. Other callers opt in separately. The default publish still replaces the current site without creating a release history.

## Keep a versioned site

Add `"VersionHistory" -> True` to `PublishPacletPage`. Each publish uses the paclet's numeric version and records the publication date and page count. The current version is the last one published. A repeat publish of the same version uses the same slot. Use a new version number to retain both releases. History starts when you enable the setting. Packages previously uploaded without their documentation sites do not become selectable automatically.

The Install bar stays above the notebook. Copy takes the entire `PacletInstall` command, including the selected version's package URL. The version menu lists retained releases by version and date. Switching keeps the page fragment, such as `#ref/AbstractGroup`. A release without that page opens its home page. Older sites link back to the current release.

For an installation bar alone, supply `"InstallURL" -> "https://example.org/Paclets/Publisher__Name.paclet"` to `PacletPageFiles` or `DeployPacletPage`. A versioned site always uses its own package.

## PureMath setup

In `scripts/docs.wls`, set the following once for the build and deploy functions.

```wl
pureMathFeatures = <|
    "CitationURL" -> "https://www.wolframcloud.com/obj/wolframinstitute/PureMath",
    "FeedbackFormURL" -> "https://www.wolframcloud.com/obj/wolframinstitute/PureMathFeedback/Form"
|>;
```

Add the same option to the dry-run `DeployPacletResource` call in `build[name]` and the `"ResourceOptions"` list in `deploy[name]`. These settings affect archive reuse. Rebuild the archive after changing them.

```wl
"PageFeatures" -> If[name === "PureMath", pureMathFeatures, <||>]
```

- **Cite this as** links symbol pages to the canonical site and page fragment. Supply the site URL without a query or fragment. This footer is independent of the front end's stock citation popup.
- **Give Feedback** opens the existing form with the page ID in the `Page` query field. The site's existing feedback email setting provides an optional fallback. No automatic mail forwarding is involved.

In the existing `PublishPacletPage` call in `deploy[name]`, add the following top-level option alongside `"Build"`.

```wl
"VersionHistory" -> (name === "PureMath")
```

Keep PureMath's existing `"Archive"` and `"SourceArchive"` settings. They publish separate package and source archives. In the existing `"SiteOptions"` list add

```wl
"DetailsPreview" -> (name === "PureMath")
```

On built web symbol pages this turns the cloud's flat Details cells into a clickable miniature between Details and Examples. An unrecognized layout keeps the original content. Installed notebooks use DocumentationBuild's native closed group and thumbnail opener. The front end controls its appearance.

## Owner administration

The publish result gives the administration URL in `result["Site"]["Admin"]`. For a site named `PureMath`, open `PureMathAdmin` under the publishing account's cloud root. Sign in as the publishing account. Feedback readers have no additional admin rights.

The page links to the current site, retained releases and the feedback list when enabled. To purge an older release, type its exact version into the corresponding row and click **Purge**. This permanently deletes the package, notebooks, authoring sources if enabled and site files in that version's directory. The current release is protected. Feedback and any separately published archives remain. Use a browser that sends a same-page referrer and user-activated navigation headers.

## Storage and operations

Reserve `<site>Admin` and `<site>Versions/` for PacletPage. Each version has a complete copy of the package, documentation and enabled sources. Plan storage accordingly. The shared `<site>Versions/index.json` is read by every retained site. Run one publication or purge at a time per site. Cloud writes are separate operations. A failed operation can leave partial files and should be checked before retrying. Turning history off does not delete retained files.

A dry run builds locally without adding a release. The notebooks-only step stops before the archive footers are added. To test the install bar and preview without publishing, run `PacletPageFiles[catalog, "InstallURL" -> "https://example.org/PureMath.paclet", "DetailsPreview" -> True]`.
