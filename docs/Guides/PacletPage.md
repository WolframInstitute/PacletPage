---
Template: Guide
Name: PacletPage
Title: Paclet Documentation Sites
Context: WolframInstitute`PacletPage`
Paclet: WolframInstitute/PacletPage
URI: WolframInstitute/PacletPage/guide/PacletPage
Description: Build, publish and maintain a paclet's documentation, from markdown to a site around its published pages.
Keywords: [paclet, documentation, website, Paclet Repository, cloud, feedback, permissions, markdown, submission]
RelatedGuides: [PacletDependencyManagement]
RelatedTutorials: [PublishingADocumentationSite, PublishingVersionedAssets, CachingADocumentationBuild, DependencyManagement, UsingTheDependencyDialog]
---

## Abstract

Build documentation notebooks from Markdown, preview them locally, and publish a navigable documentation site for a paclet. Use the same catalog to embed documentation in another Wolfram Language application.

## Functions

### Build and preview

- `BuildPacletDocumentation` convert Markdown sources to authoring notebooks
- `BuildPacletPageSite` render a local HTML site from documentation notebooks
- `PacletPageCatalog` index the pages of a local or published paclet
- `PacletPageFiles` generate HTML for a documentation shell and its page frame
- `PacletPage` embed the documentation shell and a live notebook
- `PacletPageWebAssets` obtain the shell stylesheet and script

### Publish and maintain

- `PublishPacletPage` build and publish a paclet resource and its documentation site
- `DeployPacletResource` prepare, verify and deploy a paclet archive
- `SubmitPacletResource` submit a paclet resource to the Paclet Repository
- `DeployPacletPage` publish a documentation site from a catalog
- `CheckPacletPage` check a deployed site as a public reader
- `SetPacletPagePermissions` change the permissions of a cloud resource tree
- `UnpublishPacletPage` inventory or remove a documentation site and its deployments
- `PublishPacletPageIndex` publish a page listing an account's documentation sites
- `PacletPageIndex` list an account's documentation sites with their paclets' latest versions

### Versioned assets

- `PacletPageAssetInformation` read a file's metadata from the installed manifest
- `PacletPageAsset` resolve a verified local file and optionally download it

### Write an essay

- `BuildBlogEssay` render an essay as one HTML page whose pictures copy their code

### Collect feedback

- `DeployPacletPageFeedback` publish the form and team views
- `SubmitPacletPageFeedback` send feedback about a documentation page
- `PacletPageFeedback` read the site's feedback entries
- `SetPacletPageFeedbackStatus` record an entry's status

### Diagnose cache reuse

- `PacletDefinitionScan` inspect symbol fingerprints and definition dependencies
- `PacletPageDependencies` inspect the inputs to a page's definition-based cache key

### [Paclet Dependency Management](paclet:WolframInstitute/PacletPage/guide/PacletDependencyManagement)

- `PacletDependencyInformation` inspect a paclet's declared libraries
- `PacletDependencyDialog` manage them from a notebook
