---
Template: Symbol
Name: PacletPageAsset
Context: WolframInstitute`PacletPage`
Paclet: WolframInstitute/PacletPage
URI: WolframInstitute/PacletPage/ref/PacletPageAsset
Keywords: [asset, manifest, version, SHA256, cache]
SeeAlso: [PacletPageAssetInformation, PublishPacletPage, CheckPacletPage]
RelatedGuides: [PacletPage]
RelatedTutorials: [PublishingADocumentationSite, PublishingVersionedAssets]
---

## Usage

<code>[PacletPageAsset]()[*paclet*, *id*]</code> gives a verified local File for a versioned asset.

## Details & Options

- Supply a PacletObject and a string asset identifier. A missing entry, mismatched paclet version or incorrect digest gives a Failure.
- Use the SHA-256 digest of the original manifest bytes from the release. Automatic trusts the installed manifest.
- Every cache hit is checked against the byte count and SHA-256 digest. A missing file gives a Failure unless you explicitly enable downloads.
- A download goes to a temporary file. After verification the file stays in a directory named by its digest, so lazy readers can reopen it. A damaged cached file gives a Failure and stays untouched.

| | | |
|---|---|---|
| `"Manifest"` | `"BridgeManifest"` | name of the local asset containing the manifest |
| `"ManifestSHA256"` | `Automatic` | expected lowercase SHA-256 digest |
| `"AllowDownload"` | `False` | allow an anonymous HTTPS download on a cache miss |

## Basic Examples

Use an installed release, an identifier from its manifest and the digest recorded at publication.

```wl
#| eval: false
p = PacletObject[{"Demo/Bridge", "1.0.0"}]
id = "demo"
pin = release["Resource"]["ExtraAssets"]["ManifestSHA256"]
file = PacletPageAsset[p, id, "ManifestSHA256" -> pin, "AllowDownload" -> True]
```
