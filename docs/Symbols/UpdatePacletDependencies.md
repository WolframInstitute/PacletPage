---
Template: Symbol
Name: UpdatePacletDependencies
Context: WolframInstitute`PacletPage`
Paclet: WolframInstitute/PacletPage
URI: WolframInstitute/PacletPage/ref/UpdatePacletDependencies
Keywords: [update, version, upgrade, restart]
SeeAlso: [PacletDependencyInformation, InstallPacletDependencies, UninstallPacletDependencies, PacletDependencyDialog]
RelatedGuides: [PacletDependencyManagement]
RelatedTutorials: [DependencyManagement]
---

## Usage

<code>[UpdatePacletDependencies]()[*owner*]</code> updates the installed dependencies declared by *owner*.

<code>[UpdatePacletDependencies]()[*owner*, *names*]</code> updates the selected installed dependencies.

## Details & Options

- Give a full dependency name, a list, `All`, `"Required"`, or `"Optional"`. Each result is a `PacletObject` or a `Failure` keyed by dependency name.
- Pass `"CheckReadiness" -> False` to skip readiness checks after updating.
- Pass `"TargetDirectory" -> dir` to unpack updated releases into `dir`, which is loaded with `PacletDirectoryLoad`, instead of the user paclet repository. Earlier copies in `dir` are replaced.
- Pass `"Pinned" -> True` to update to what each declaration's `"Pin"` names, as [InstallPacletDependencies]() does.
- For version-based sources, an equal or newer compatible local version is retained. Changing a Git pin can replace a user-installed copy at the same version. A pin requiring a downgrade returns `"DependencyVersionConflict"`.
- When an update replaces a library whose context has loaded, its status is `"Restart required"` for the rest of the kernel session.
- A missing library gives `"DependencyNotInstalled"`. Use [InstallPacletDependencies]() for the first installation.
- An interrupted cloud download leaves the previous version available. The next call can retry the operation.

| | | |
|---|---|---|
| `"CheckReadiness"` | `True` | Run the consumer's readiness checks |
| `"Pinned"` | `False` | Apply each dependency's build-time pin |
| `"TargetDirectory"` | `Automatic` | Directory to receive the installs. `Automatic` uses the user paclet repository |

## Basic Examples

Declare a private optional library that has no local installation:

```wl
consumer = PacletObject[<|
    "Name" -> "Demo/Consumer",
    "Version" -> "1.0",
    "Dependencies" -> {<|"Name" -> "Demo/OptionalTools", "Optional" -> True|>}
|>]
```

Check the update result for a dependency whose initial installation is still required:

```wl
UpdatePacletDependencies[consumer]
```

---

Update a selected library in a consumer's build dependency directory:

```wl
#| eval: false
UpdatePacletDependencies[
    File["MyPaclet"], "Publisher/Library",
    "TargetDirectory" -> "MyPaclet/build/dependencies",
    "Pinned" -> True
]
```
