---
Template: Symbol
Name: PacletDependencyDialog
Context: WolframInstitute`PacletPage`
Paclet: WolframInstitute/PacletPage
URI: WolframInstitute/PacletPage/ref/PacletDependencyDialog
Keywords: [notebook, setup, desktop, optional libraries]
SeeAlso: [PacletDependencyInformation, InstallPacletDependencies, UpdatePacletDependencies, UninstallPacletDependencies]
RelatedGuides: [PacletDependencyManagement]
RelatedTutorials: [DependencyManagement, UsingTheDependencyDialog]
---

## Usage

<code>[PacletDependencyDialog]()[*owner*]</code> opens a desktop notebook dialog for the dependencies of *owner*.

<code>[PacletDependencyDialog]()[*owner*, "Notify"]</code> offers to open the setup dialog when a declared optional dependency is missing and the reminder is enabled.

## Details & Options

- The dialog follows the light or dark appearance of the notebook that opened it, including its notebook theme when supported.
- `"Title" -> "text"` sets the dialog heading. The window title shows the consumer name followed by this heading. The default `Automatic` uses **Library dependencies** when the dialog includes a required library and **Optional libraries** otherwise. A custom title must contain non-whitespace text.
- `"Description" -> "text"` sets the introduction below the heading. The default `Automatic` displays “Install, upgrade, or remove libraries as needed.” An empty string hides the introduction. An offline notice takes precedence over the introduction.
- Calling the dialog again for the same consumer applies the supplied options to the open window. Omitted options use their defaults. After a kernel restart, reopening setup reads the local installation again in the same window.
- Opening the dialog reads the local installation. **Check for updates** looks up compatible releases for installed libraries. **Upgrade** appears when a newer release is available or a user installation needs a different Git commit at the same version. **Install** looks up the release when you choose a missing library.
- **Check readiness** runs the tests supplied by the consumer for installed libraries that can run in this kernel. Each footer button becomes available when at least one library qualifies. Installing or removing a library updates both buttons.
- A running check shows a spinner and **Cancel check**. Cancellation takes effect after the current library. The footer summarizes completed checks. Hover over a row’s failure or setup notice to read the details.
- **Uninstall** removes user-installed copies of optional libraries. PacletPage protects its own installation. A Git dependency supplied by an external checkout has no **Uninstall** action.
- Rows follow declaration order. Each row shows the short library name and the consumer's description or, when available, the description from the installed library. Authors can declare a description so users can read it before installation. Rows can also include the download size, license and setup links.
- Use the copy control to run the corresponding install, update or uninstall command in another notebook. Returning to the dialog refreshes the installed versions and available actions.
- An operation keeps the dialog open. A transfer shows progress and offers cancellation. Opening setup again selects the existing dialog for that consumer.
- The `"Notify"` form is suitable for a consumer’s optional desktop startup hook. Dismissing setup records a local preference for that consumer. Scripts may use the other dependency functions directly.

| | | |
|---|---|---|
| `"Title"` | `Automatic` | Heading shown in the dialog and window title |
| `"Description"` | `Automatic` | Introductory text. Use `""` to omit it |

## Basic Examples

Declare a dependency on the system-supplied PacletTools paclet:

```wl
consumer = PacletObject[<|
    "Name" -> "Demo/Consumer",
    "Version" -> "1.0",
    "Dependencies" -> {"PacletTools"}
|>]
```

Open the dialog in a desktop notebook and inspect the PacletTools row:

```wl
#| eval: false
PacletDependencyDialog[consumer]
```

---

Declare a private optional library that has no local installation:

```wl
consumer = PacletObject[<|
    "Name" -> "Demo/Consumer",
    "Version" -> "1.0",
    "Dependencies" -> {<|"Name" -> "Demo/OptionalTools", "Optional" -> True|>}
|>]
```

Open the optional-library dialog with a heading and description for the consumer:

```wl
#| eval: false
PacletDependencyDialog[consumer,
    "Title" -> "Optional tools",
    "Description" -> "Install these tools to enable the consumer's export commands."
]
```

Offer the setup dialog at desktop startup when the optional dependency is absent:

```wl
#| eval: false
PacletDependencyDialog[consumer, "Notify"]
```
