---
Template: TechNote
Name: DependencyManagement
Title: Dependency Management
Context: WolframInstitute`PacletPage`
Paclet: WolframInstitute/PacletPage
URI: WolframInstitute/PacletPage/tutorial/DependencyManagement
Keywords: [dependencies, optional libraries, paclet metadata, installation, PureMath, setup]
RelatedGuides: [PacletDependencyManagement, PacletPage]
---

## Declare dependencies

A consumer paclet can require libraries for its core functions and declare others for optional features. Put the declarations in `"Dependencies"` in the consumer's `PacletInfo.wl`. Installing the consumer with `PacletInstall` does not install these libraries automatically.

Create a consumer manifest with a required documentation tool and an optional proof engine:

```wl
consumer = PacletObject[<|
    "Name" -> "Demo/Consumer",
    "Version" -> "1.0.0",
    "PrimaryContext" -> "Demo`Consumer`",
    "Extensions" -> {{"Kernel", "Root" -> "Kernel", "Context" -> "Demo`Consumer`"}},
    "Dependencies" -> {
        "WolframInstitute/PacletPage",
        <|"Name" -> "WolframInstitute/TypeTheory",
          "Optional" -> True,
          "Description" -> "Type checking for the Calculus of Inductive Constructions.",
          "Resource" -> "https://www.wolframcloud.com/obj/wolframinstitute/DeployedResources/Paclet/WolframInstitute/TypeTheory",
          "Check" -> "Demo`Consumer`TypeTheoryReadyQ"|>
    }
|>]
```

Inspect the declarations and the local installation:

```wl
report = PacletDependencyInformation[consumer]
```

Inspect the optional library's record:

```wl
report["WolframInstitute/TypeTheory"]
```

List the declared names:

```wl
Keys[report]
```

A bare name uses the configured paclet sites. An association can specify a version and source. Declare each dependency the consumer needs, including any transitive libraries it must have available. Dependency management reads the consumer's own list.

| Declaration | Meaning |
|---|---|
| `"Name"` | Full paclet name, including the publisher if present |
| `"Optional"` | `True` for a library the consumer can run without. A library is required by default |
| `"Version"` | An exact release such as `"1.2.0"`, a minimum such as `"1.2+"`, a family such as `"1.2.*"`, or `"*"` for any version |
| `"Platforms"` | Supported system IDs. The default allows every system |
| `"Resource"` | Public Wolfram Cloud paclet resource URL |
| `"Archive"` | Local `.paclet` path or HTTPS archive URL with an exact `"Version"`. Use an association of system IDs for platform-specific files |
| `"Git"`, `"Commit"`, `"Path"` | HTTPS repository URL, commit ID and optional paclet subdirectory |
| `"Description"`, `"License"`, `"DownloadSize"` | Information displayed in the dependency dialog |
| `"URL"`, `"SetupLinks"` | Setup URL and optional named HTTPS links |
| `"Check"` | Fully qualified name of a zero-argument readiness function |
| `"Pin"` | Exact build-time version, archive or Git revision and optional SHA-256 |

A declaration can combine `"Resource"` with a Git fallback. The installer uses a compatible published release when one is available for the current system, or the declared commit otherwise.

## Test readiness

A readiness function checks whether an installed library can perform the operation the consumer needs. Return `True` on success or a `Failure` with information the user can act on.

Define a check in the consumer's kernel package:

```wl
#| eval: false
Demo`Consumer`TypeTheoryReadyQ[] := Block[{$ContextPath = $ContextPath},
    Needs["WolframInstitute`TypeTheory`"] === Null &&
        With[{term = Symbol["WolframInstitute`TypeTheory`TypeTheoryTerm"],
              type = Symbol["WolframInstitute`TypeTheory`TypeTheoryType"]},
            MatchQ[type[term[2 + 3]], HoldPattern[term[NonNegativeIntegers, _]]]]
]
```

Register the consumer directory with `PacletDirectoryLoad` during development. Then run its check for an installed compatible dependency:

```wl
#| eval: false
PacletDependencyInformation["Demo/Consumer", "WolframInstitute/TypeTheory",
    "CheckReadiness" -> True]
```

An installed library whose check fails has status `"Needs setup"`. Inspect the expanded report or hover over the notice in the dialog for the diagnostic.

## Manage installations

Open the dependency dialog from a desktop notebook:

```wl
#| eval: false
PacletDependencyDialog["Demo/Consumer"]
```

For installation, update and removal workflows with screenshots, see [Using the Dependency Dialog](paclet:WolframInstitute/PacletPage/tutorial/UsingTheDependencyDialog). Scripts can run the same operations by full dependency name. The commands below affect the current user's paclet repository.

Install one optional library and run its readiness check:

```wl
#| eval: false
InstallPacletDependencies["Demo/Consumer", "WolframInstitute/TypeTheory"]
```

Update an installed copy:

```wl
#| eval: false
UpdatePacletDependencies["Demo/Consumer", "WolframInstitute/TypeTheory"]
```

Remove a user-installed copy of the optional library:

```wl
#| eval: false
UninstallPacletDependencies["Demo/Consumer", "WolframInstitute/TypeTheory"]
```

Updates keep an equal or newer compatible version. A changed Git pin can replace a copy with the same version. Restart a kernel that loaded a library before replacing or removing it.

## Pin build dependencies

A declaration can let users install a compatible release while a documentation build uses an exact version. A pin's `"Version"` is exact. A pin can also give an archive URL or a Git commit. Provide `"SHA256"` to verify the archive against a known digest.

Specify a minimum for users and an exact build version:

```wl
#| eval: false
<|
    "Name" -> "Demo/Algebra",
    "Version" -> "1.2+",
    "Resource" -> "https://www.wolframcloud.com/obj/demo/DeployedResources/Paclet/Demo/Algebra",
    "Pin" -> <|
        "Version" -> "1.4.0",
        "Archive" -> "https://www.wolframcloud.com/obj/demo/Paclets/Demo__Algebra-1.4.0.paclet"
    |>
|>
```

Build documentation with the declared libraries installed into `build/dependencies`, where `dir` is the consumer source directory:

```wl
#| eval: false
BuildPacletDocumentation[dir, "InstallDependencies" -> All]
```

Use `"DependencyDirectory"` to choose another directory. To ship dependencies for offline installation, pass `"BundleDependencies" -> "Required"`, `All` or a list of names to <code>[DeployPacletResource]()</code>, <code>[SubmitPacletResource]()</code> or <code>[PublishPacletPage]()</code>. Matching bundled releases take priority when the user runs <code>[InstallPacletDependencies]()</code>.

## Bootstrap a fresh installation

The paclet ships two loader assets. Copy `"DependencyLoader"` into the consumer's `Resources/LoadDependencyManager.wl` to make the manager available from a compatible installed copy or from a sibling `PacletPage.paclet` archive. The loader reports what to install if neither copy is available.

A consumer that needs libraries at load time can also ship `"RequiredDependencyLoader"` as `Resources/LoadRequiredDependencies.wl`. Evaluate it before the consumer's code loads those libraries:

```wl
#| eval: false
Get[FileNameJoin[{
    PacletObject["Demo/Consumer"]["Location"], "Resources", "LoadRequiredDependencies.wl"
}]]
```

The required loader installs missing compatible required libraries for the current system. It can obtain PacletPage from a declared resource if needed and internet access is enabled. Leave optional libraries to the setup dialog or an explicit installation call.
