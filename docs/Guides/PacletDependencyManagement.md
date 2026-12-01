---
Template: Guide
Name: PacletDependencyManagement
Title: Paclet Dependency Management
Context: WolframInstitute`PacletPage`
Paclet: WolframInstitute/PacletPage
URI: WolframInstitute/PacletPage/guide/PacletDependencyManagement
Description: Inspect and manage the required and optional libraries declared by a paclet.
Keywords: [dependencies, optional libraries, installation, readiness, setup]
RelatedGuides: [PacletPage]
RelatedTutorials: [DependencyManagement, UsingTheDependencyDialog]
---

## Abstract

Declare libraries in a paclet's `PacletInfo.wl`. Inspect the versions installed on this computer, check readiness, and manage required and optional libraries from a notebook or a script.

## Functions

### Inspect libraries

- `PacletDependencyInformation` inspect declarations, versions and readiness
- `PacletDependencyReport` inspect or extract records from a dependency snapshot
- `PacletDependencyDialog` manage a paclet's libraries in a desktop notebook

### Install, update and remove

- `InstallPacletDependencies` install selected libraries and run their readiness checks
- `UpdatePacletDependencies` update installed libraries to compatible releases
- `UninstallPacletDependencies` remove user-installed copies of optional libraries
