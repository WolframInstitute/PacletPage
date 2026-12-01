---
Template: TechNote
Name: UsingTheDependencyDialog
Title: Using the Dependency Dialog
Context: WolframInstitute`PacletPage`
Paclet: WolframInstitute/PacletPage
URI: WolframInstitute/PacletPage/tutorial/UsingTheDependencyDialog
Keywords: [dependencies, dialog, optional libraries, install, upgrade, readiness, setup, desktop]
RelatedGuides: [PacletDependencyManagement, PacletPage]
---

## Inspect installed libraries

The dependency dialog shows the libraries declared by a paclet, their installed versions, and the available actions. The screenshots use `Demo/Consumer` from [Dependency Management](paclet:WolframInstitute/PacletPage/tutorial/DependencyManagement), with an additional optional Wolfram/Parser library.

Open the dialog from a desktop notebook:

```wl
#| eval: false
PacletDependencyDialog["Demo/Consumer"]
```

![The dependency dialog of Demo/Consumer as it opens: PacletPage installed and required, TypeTheory not installed with an Install button, Parser installed with an Uninstall button, and Check readiness, Check for updates and Close in the footer](Images/DependencyDialog-Opened.png)

The dialog uses **Library dependencies** when the consumer has a required library and **Optional libraries** when all are optional.

Each row is a library, in the order the consumer declares them:

- The library's short name, with its full name in a tooltip. Two libraries of the same short name show their full names.
- The installed version and, once looked up, the latest compatible one.
- The consumer's description of the library, or the installed library's own description.
- The download size, the license and links to setup instructions, where the consumer gives them.
- **Required** for a library the consumer cannot work without.

Opening the dialog reads local installations. **Not checked** means a compatible release has yet to be looked up. A missing library offers **Install**. A user-installed optional library can offer **Uninstall**. Required libraries and PacletPage itself are protected.

## Install a library

Click **Install** beside TypeTheory. The row shows the transfer in place of its buttons: **Preparing**, **Checking release**, then the download, with a percentage when the publisher gives the archive's size. **Cancel** stops the transfer, and the library keeps the version it had, so the same window can try again. The other actions wait until the transfer ends.

![The dialog while TypeTheory downloads: its row shows Downloading 42% with a progress bar and a Cancel button, and the other buttons are disabled](Images/DependencyDialog-Downloading.png)

When the transfer ends, the row reads the installation again and states what happened:

| Notice | Meaning |
|---|---|
| **Installed**, **Updated**, **Removed** | The action succeeded and the installed version is the one shown |
| **Restart required** | A version of the library was already loaded in this kernel; restart it to use the new one |
| **Needs setup** | The library is installed, but the consumer's readiness check failed |
| **Cancelled** | The transfer stopped and nothing changed |
| **Failed**, **Unconfirmed** | The action did not succeed, or its result could not be read back |

Hover over a notice to read its details.

## Check for updates

**Check for updates** looks up the latest compatible release of each installed library. While it runs, the button becomes **Cancel check** and the footer names the library being checked. A cancelled check stops after the current library and keeps the results it has.

![The dialog after Check for updates: each installed library shows its latest version, Parser 1.9.12 offers Upgrade to 1.9.13, and the footer reads 1 upgrade](Images/DependencyDialog-Updates.png)

Choose **Upgrade** to install an offered release. The footer counts the available upgrades. **Unavailable** indicates a failed lookup. **Offline** indicates that internet access is disabled and the source requires it.

A Git dependency can change while its version stays the same. Here Parser 1.9.13 is installed at a different commit than the consumer declares. The row shows **Revision mismatch** immediately. Hover over the notice to read the requested commit. Choose **Check for updates**, then **Upgrade**, to install it.

![Parser 1.9.13 showing Revision mismatch before the first update check](Images/DependencyDialog-GitRevision.png)

## Check readiness

A readiness check tests whether an installed library can run in the current kernel. **Check readiness** becomes available when an installed library has a check declared by the consumer.

![The dialog after Check readiness: TypeTheory shows the notice Needs setup, and the footer reads 1 failed](Images/DependencyDialog-NeedsSetup.png)

A library whose check fails shows **Needs setup**, and the footer counts the libraries that passed and failed. Hover over the notice for the reason, here "The readiness check `` Demo`Consumer`TypeTheoryReadyQ `` did not succeed." A check can return a `Failure` with its own message, such as what to install next. Installing a library runs its check too.

## Copy a command instead

Use the link below a row's buttons to copy its command. For example, the **Install** action for TypeTheory copies this command:

```wl
#| eval: false
InstallPacletDependencies["Demo/Consumer", "WolframInstitute/TypeTheory"]
```

The link reads **Copied** until the next action. When the dialog's window is selected again, it reads the installation again, so a library installed or removed elsewhere shows its new state.

## Customize the heading and description

The dialog title appears after the consumer's name in the window title. Add an introduction to tell users which computation the libraries enable:

```wl
#| eval: false
PacletDependencyDialog["Demo/Consumer",
    "Title" -> "Proof libraries",
    "Description" -> "Install TypeTheory to check proofs in this notebook."]
```

![The dialog titled Proof libraries, with the description Install TypeTheory to check proofs in this notebook, and the rows PacletPage, TypeTheory and Parser](Images/DependencyDialog-Titled.png)

`"Description" -> ""` leaves out the introduction. Opening the dialog again for the same consumer brings its window forward, with the title and description of the new call.

## Match the notebook appearance

The dialog takes the light or dark appearance of the notebook that opens it, and its notebook theme where the front end has themes. Opened from a dark notebook, it is dark:

![The dependency dialog in dark appearance, opened from a dark notebook](Images/DependencyDialog-Dark.png)

Opening it again from another notebook gives it that notebook's appearance.

## Remind users at startup

A consumer can remind its users of missing optional libraries when it loads in a desktop notebook:

```wl
#| eval: false
PacletDependencyDialog["Demo/Consumer", "Notify"]
```

When an optional library is missing, the desktop reminder prints the command to open the dialog. Closing the dialog records the preference for that consumer. In a script, use <code>[PacletDependencyInformation]()</code> to inspect the local installation.
