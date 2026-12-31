---
Template: Symbol
Name: PacletPageAssetInformation
Context: WolframInstitute`PacletPage`
Paclet: WolframInstitute/PacletPage
URI: WolframInstitute/PacletPage/ref/PacletPageAssetInformation
Keywords: [asset, manifest, version, SHA256, cache]
SeeAlso: [PacletPageAsset, PublishPacletPage, CheckPacletPage]
RelatedGuides: [PacletPage]
RelatedTutorials: [PublishingADocumentationSite, PublishingVersionedAssets]
---

## Usage

<code>[PacletPageAssetInformation]()[*paclet*, *id*]</code> gives the metadata association for a versioned file in an installed paclet.

## Details & Options

- Supply a PacletObject and a string asset identifier. A missing entry, mismatched paclet version or incorrect digest gives a Failure.
- Use the SHA-256 digest of the original manifest bytes from the release. Automatic trusts the installed manifest.
- This operation reads the installed JSON file offline. The result retains project-specific fields such as provenance and prerequisites.

| | | |
|---|---|---|
| `"Manifest"` | `"BridgeManifest"` | name of the local asset containing the manifest |
| `"ManifestSHA256"` | `Automatic` | expected lowercase SHA-256 digest |

## Basic Examples

Use an installed release, an identifier from its manifest and the digest recorded at publication.

```wl
#| eval: false
p = PacletObject[{"Demo/Bridge", "1.0.0"}]
id = "demo"
pin = release["Resource"]["ExtraAssets"]["ManifestSHA256"]
PacletPageAssetInformation[p, id, "ManifestSHA256" -> pin]
```
