---
Template: Symbol
Name: UninstallPacletDependencies
Context: WolframInstitute`PacletPage`
Paclet: WolframInstitute/PacletPage
URI: WolframInstitute/PacletPage/ref/UninstallPacletDependencies
Keywords: [uninstall, remove, user repository]
SeeAlso: [PacletDependencyInformation, InstallPacletDependencies, UpdatePacletDependencies, PacletDependencyDialog]
RelatedGuides: [PacletDependencyManagement]
RelatedTutorials: [DependencyManagement]
---

## Usage

<code>[UninstallPacletDependencies]()[*owner*, *names*]</code> removes user-installed copies of selected optional dependencies declared by *owner*.

## Details & Options

- Give a full dependency name, a list, or `All`. `All` selects the owner's optional dependencies. Explicitly selecting a required dependency gives a `"RequiredDependency"` failure for that name.
- PacletPage also protects its own installation during dependency management. An explicit request to remove an optional PacletPage dependency returns `"DependencyManagerInUse"`.
- Each successfully removed or already absent optional dependency has the value `Null` in the result association.
- Removal applies to the current user’s paclet repository. A dependency supplied solely by the Wolfram installation or a development directory gives `"ExternalInstallation"`.
- Removing a user installation affects other paclets that use it. A system copy or a registered development copy can become visible after removal.
- Loaded definitions remain in the current kernel. Start a fresh kernel to clear them.

## Basic Examples

Declare a private optional library that has no local installation:

```wl
consumer = PacletObject[<|
    "Name" -> "Demo/Consumer",
    "Version" -> "1.0",
    "Dependencies" -> {<|"Name" -> "Demo/OptionalTools", "Optional" -> True|>}
|>]
```

Request removal of an optional dependency that is already absent:

```wl
UninstallPacletDependencies[consumer, "Demo/OptionalTools"]
```

---

Declare a dependency on the system-supplied PacletTools paclet:

```wl
consumer = PacletObject[<|
    "Name" -> "Demo/Consumer",
    "Version" -> "1.0",
    "Dependencies" -> {"PacletTools"}
|>]
```

Check the result of requesting removal of a required dependency:

```wl
UninstallPacletDependencies[consumer, "PacletTools"]
```
