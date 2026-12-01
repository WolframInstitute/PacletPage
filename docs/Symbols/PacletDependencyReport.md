---
Template: Symbol
Name: PacletDependencyReport
Context: WolframInstitute`PacletPage`
Paclet: WolframInstitute/PacletPage
URI: WolframInstitute/PacletPage/ref/PacletDependencyReport
Keywords: [dependencies, report, status, notebook]
SeeAlso: [PacletDependencyInformation, PacletDependencyDialog]
RelatedGuides: [PacletDependencyManagement]
RelatedTutorials: [DependencyManagement]
---

## Usage

<code>[PacletDependencyReport]()[*owner*, *records*]</code> represents a snapshot of the dependencies of *owner*, with one record per dependency name.

## Details & Options

- *owner* is the name of the paclet that declares the dependencies. *records* is an association keyed by full dependency name. Obtain a populated report with <code>[PacletDependencyInformation]()</code>.
- A single-dependency summary shows the library, its status and its installed version. An update check adds the latest version. Expand the summary to read the declaration and any setup diagnostics.
- The expanded summary for several dependencies compares their status and versions in a table. An empty report shows a dependency count of zero.
- Use `report[name]` to retrieve one record. `Keys[report]` gives the names, `Length[report]` gives the number of records and `Normal[report]` gives the association.
- A report preserves the results of its original inspection. Evaluate <code>[PacletDependencyInformation]()</code> again to inspect the installation after a change.

## Basic Examples

Declare a dependency on the system-supplied PacletTools paclet:

```wl
consumer = PacletObject[<|
    "Name" -> "Demo/Consumer",
    "Version" -> "1.0",
    "Dependencies" -> {"PacletTools"}
|>]
```

Display the dependency snapshot:

```wl
report = PacletDependencyInformation[consumer]
```

Inspect the complete record for PacletTools:

```wl
report["PacletTools"]
```

Read the installed status from that record:

```wl
report["PacletTools"]["Status"]
```

---

Display the empty snapshot of a paclet with no declared dependencies:

```wl
PacletDependencyReport["Demo/Standalone", <||>]
```

## Scope

Declare a required library and an optional library that has no installed release:

```wl
consumer = PacletObject[<|
    "Name" -> "Demo/Consumer",
    "Version" -> "1.0",
    "Dependencies" -> {
        "PacletTools",
        <|"Name" -> "Demo/OptionalTools", "Optional" -> True|>
    }
|>]
```

Compare the two libraries in an expandable summary:

```wl
report = PacletDependencyInformation[consumer]
```

Read the status of the optional library:

```wl
report["Demo/OptionalTools"]["Status"]
```

## Properties and Relations

Declare a dependency on the system-supplied PacletTools paclet:

```wl
consumer = PacletObject[<|
    "Name" -> "Demo/Consumer",
    "Version" -> "1.0",
    "Dependencies" -> {"PacletTools"}
|>]
```

Display the dependency snapshot:

```wl
report = PacletDependencyInformation[consumer]
```

List the dependency names in the report:

```wl
Keys[report]
```

Count the dependency records:

```wl
Length[report]
```

Return all records as an association:

```wl
Normal[report]
```
