---
Template: TechNote
Name: PublishingVersionedAssets
Title: Publishing Versioned Assets
Context: WolframInstitute`PacletPage`
Paclet: WolframInstitute/PacletPage
URI: WolframInstitute/PacletPage/tutorial/PublishingVersionedAssets
Keywords: [extra assets, manifest, version history, cache, offline, SHA-256, download]
RelatedGuides: [PacletPage]
RelatedTutorials: [PublishingADocumentationSite]
---

A paclet may need a large data file for just one calculation. Ship a small manifest with the paclet and let readers fetch the data when they need it. Each release records the file's address, byte count and SHA-256 digest.

This example adds a dictionary of greetings to the sample paclet. The dictionary is small enough to inspect. The same steps work for a multi-megabyte proof environment. You can prepare the files and check the manifest without a cloud account.

## Add a manifest to the paclet

Work in a temporary copy of the example so the installed paclet stays unchanged.

```wl
dir = CopyDirectory[
    PacletObject["WolframInstitute/PacletPage"]["AssetLocation", "Example"],
    FileNameJoin[{$TemporaryDirectory, CreateUUID["Greetings-"]}]
];
```

Add an Asset extension to the list of extensions in `PacletInfo.wl`. Its local name, `"DictionaryManifest"`, will identify the manifest in both publishing and reading code.

```wl
extension = {"Asset", "Assets" -> {{"DictionaryManifest", "Assets/dictionary.json"}}}
```

Insert the extension into the sample's existing declaration and create the directory for the manifest.

```wl
info = FileNameJoin[{dir, "PacletInfo.wl"}];
original = ReadString[info];
Export[info, StringReplace[original,
    "\"Extensions\" -> {" -> "\"Extensions\" -> {" <> ToString[extension, InputForm] <> ","
], "Text"];
CreateDirectory[FileNameJoin[{dir, "Assets"}]];
```

## Stage the dictionary

Make a small CSV file beside the temporary project. For an existing dataset, set `source` to its path instead.

```wl
source = Export[FileNameJoin[{CreateDirectory[], "greetings.csv"}],
    {{"en", "Hello"}, {"es", "Hola"}, {"fr", "Bonjour"}}, "CSV"];
Import[source, "CSV"]
```

<!-- => {{"en", "Hello"}, {"es", "Hola"}, {"fr", "Bonjour"}} -->

Compute the digest from the finished file. A change in line endings changes the digest even when the table looks the same.

```wl
sha = FileHash[source, "SHA256", "HexString"]
```

Stage the file under its digest. PacletPage excludes this staging directory from the archive. Every staged file must have a matching manifest entry.

```wl
stage = FileNameJoin[{dir, "extra-assets"}];
leaf = FileNameTake[source];
CreateDirectory[FileNameJoin[{stage, sha}], CreateIntermediateDirectories -> True];
CopyFile[source, FileNameJoin[{stage, sha, leaf}]];
```

## Write and verify the manifest

Use the account's public cloud path and the name of the documentation site. Here `demo` is a placeholder. Replace it with your account's path before preparing a real release.

```wl
site = "Greetings";
version = "1.0.0";
base = "https://www.wolframcloud.com/download/demo/" <>
    site <> "Versions/" <> version <> "/Assets/";
entry = <|"id" -> "greetings", "bytes" -> FileByteCount[source],
    "sha256" -> sha, "url" -> base <> sha <> "/" <> leaf|>;
entry["url"]
```

The manifest identifies the paclet and version from `PacletInfo.wl`. Each file has a unique string identifier. The identifier can stay the same from one release to the next.

```wl
manifest = FileNameJoin[{dir, "Assets", "dictionary.json"}];
Export[manifest, <|"schemaVersion" -> 1, "paclet" -> "Demo/Greetings",
    "version" -> version, "assets" -> {entry}|>, "RawJSON"];
pin = FileHash[manifest, "SHA256", "HexString"];
```

There are two digests. The release pin authenticates the manifest against a value you record independently. The digest inside the manifest verifies the downloaded CSV file. Use [PacletPageAssetInformation]() to check the local record without downloading anything.

```wl
p = PacletObject[File[dir]];
record = PacletPageAssetInformation[p, "greetings",
    "Manifest" -> "DictionaryManifest", "ManifestSHA256" -> pin];
{record["bytes"] == FileByteCount[source], record["sha256"] == sha}
```

<!-- => {True, True} -->

Check that substituting the file digest for the manifest pin produces a [Failure]().

```wl
FailureQ[PacletPageAssetInformation[p, "greetings",
    "Manifest" -> "DictionaryManifest", "ManifestSHA256" -> sha]]
```

<!-- => True -->

## Rehearse the release

The following commands are for manual evaluation. Run the dry run in the same session as the preceding examples. [PublishPacletPage]() checks the documentation, the archived manifest and all staged files. It also checks that the archive contains no copies of the staged data.

```wl
#| eval: false
spec = <|"Manifest" -> "DictionaryManifest", "Directory" -> stage|>;
trial = PublishPacletPage[dir, site, "VersionHistory" -> True,
    "ExtraAssets" -> spec, "DryRun" -> True,
    "BuildOptions" -> {"Parallel" -> False},
    "ResourceOptions" -> {"Parallel" -> False}];
trial["Resource"]["ExtraAssets"]
```

Expect a count of one and a manifest digest equal to `pin`. If verification fails, check the exact files in the staging directory, the version and the account in the URL. Regenerate the manifest after changing the data.

## Publish and check public access

For a paclet you own, use your own publisher, paclet name, version and cloud account throughout. After a successful dry run, connect to that account and explicitly publish the release.

```wl
#| eval: false
release = PublishPacletPage[dir, site, "VersionHistory" -> True,
    "ExtraAssets" -> spec];
release["Check"]["OK"]
```

PacletPage uploads and reads back the files before publishing the exact manifest bytes at `Assets/manifest.json` under the version directory. The site index advances last. A changed manifest requires a new version. The owner administration page protects releases with pinned assets from purge.

To repeat the public check later, read the deployed catalog and ask [CheckPacletPage]() to verify every file against the published manifest. A successful HTTP response alone cannot establish that the server returned the right bytes.

```wl
#| eval: false
catalog = PacletPageCatalog[release["Resource"]["Resource"]];
CheckPacletPage[catalog, site, "ExtraAssets" -> All]["OK"]
```

## Open the file as a reader

Install the matching release and use the manifest pin you recorded at publication. Replace the sample paclet name and version with the installed ones. [PacletPageAsset]() returns a verified local [File]() or a [Failure](). Only the first call here permits a download.

```wl
#| eval: false
installed = PacletObject[{"Demo/Greetings", "1.0.0"}];
file = PacletPageAsset[installed, "greetings",
    "Manifest" -> "DictionaryManifest", "ManifestSHA256" -> pin,
    "AllowDownload" -> True];
If[FailureQ[file], file, Import[file, "CSV"]]
```

Repeat the lookup offline. The resolver checks the byte count and digest again. A missing file, a changed manifest or corrupt cached bytes give a failure. The resolver never substitutes another release.

```wl
#| eval: false
PacletPageAsset[installed, "greetings",
    "Manifest" -> "DictionaryManifest", "ManifestSHA256" -> pin]
```

Keep the cached file available while using a lazy reader. For example, an environment backed by a `.tte` file may reopen it long after the first lookup.
