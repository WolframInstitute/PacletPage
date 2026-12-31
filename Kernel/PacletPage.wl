(* ::Package:: *)

(* PacletPage publishes a documentation site around a paclet whose resource pages are already
   published, either on the Paclet Repository or as a resource deployed to a cloud account, and
   maintains it: the site's pages, its feedback form and the team pages that read what the form
   collects, the permissions each of them needs, and a check that everything is reachable.

   Catalog.wl    the published pages: titles, URLs, the notebook behind each page, the guide tree
   Shell.wl      the unified XMLElement shell and ASCII HTML serializer
   Site.wl       the site's HTML, CSS and JavaScript, serialized from Shell.wl into Assets/Web
   Page.wl       PacletPage[spec, page], returning Shell.wl's XMLElement shell with a live notebook
   Cloud.wl      publishing: the account, the pages, the source notebooks, cleanup, permissions
   Feedback.wl   the feedback form, its Databin and the team's pages
   Check.wl      reachability and version checks
   Publish.wl    the pipeline: markdown -> documentation notebooks -> paclet resource -> site
   Dependencies.wl, DependencySources.wl, DependencyDialog.wl    manage the paclets a consumer declares
   Local.wl      the site rendered on this computer, without the cloud
   Index.wl      an account's index of its documentation sites, and the API and page that show it
   BlogEssay.wl  one notebook, or its markdown, as a blog essay in a single HTML file *)

BeginPackage["WolframInstitute`PacletPage`"]

PacletPageCatalog::usage = "PacletPageCatalog[resource] gives the catalog of the documentation pages of a published paclet: \
each page's title, its published page, the notebook behind it, and the guide tree. resource is \"Publisher/Name\" or a \
Paclet Repository URL for a paclet on the repository, or the URL or CloudObject of a paclet resource deployed to a cloud account. \
PacletPageCatalog[File[dir]] or PacletPageCatalog[paclet] gives the catalog of a local or installed paclet's documentation notebooks, without the cloud.";

PacletPage::usage = "PacletPage[spec, page] gives the documentation page of a local or installed paclet as an XMLElement \
shell holding the three-column PacletPage layout (header, guide tree and tutorials, live Notebook[...] in the center frame, \
symbols rail, and footer). spec is a paclet directory, File[dir], PacletObject, installed paclet name, local catalog, or paclet: URI; \
page is a paclet: URI, an id such as \"ref/Name\", a bare page name, or Automatic. PacletPage[spec] gives the paclet's main guide, \
or the page addressed when spec is a paclet: URI.";

BuildPacletPageSite::usage = "BuildPacletPageSite[dir] renders the documentation notebooks of the paclet in dir to HTML \
on this computer and writes the site around them, under dir/build/site, without the cloud.";

PacletPageFiles::usage = "PacletPageFiles[catalog] gives the site's pages for catalog, an association of the file \
names \"index.html\" and \"page.html\" with their HTML.";

DeployPacletPage::usage = "DeployPacletPage[catalog, name] publishes the site for catalog under name in the connected \
cloud account, with its feedback form, and gives the URLs of what it published.";

DeployPacletPageFeedback::usage = "DeployPacletPageFeedback[name] publishes the feedback form of the site name and the \
team pages that list what it collects.";

PacletPageFeedback::usage = "PacletPageFeedback[name] gives the feedback the site name has collected, newest first, \
with the status of each entry.";

SubmitPacletPageFeedback::usage = "SubmitPacletPageFeedback[spec, feedback] submits documentation feedback for the paclet \
spec to its published PacletPage feedback form (and Databin), deducing the default endpoint from PublisherID and paclet name. \
SubmitPacletPageFeedback[spec, page, feedback] records feedback for the specific documentation page.";

SetPacletPageFeedbackStatus::usage = "SetPacletPageFeedbackStatus[name, id, status, note] records that the feedback \
entry id of the site name is \"open\", \"decided\", \"fixed\", \"follow-up\" or \"not a defect\", with note.
SetPacletPageFeedbackStatus[name, {update1, update2, ...}] records several statuses at once, each id -> status, \
{id, status}, {id, status, note} or an entry with \"ID\", \"Status\" and \"Note\".";

SetPacletPagePermissions::usage = "SetPacletPagePermissions[dir, permissions] sets permissions on the cloud directory \
dir and on every directory beneath it.";

UnpublishPacletPage::usage = "UnpublishPacletPage[dir, name] gives everything PublishPacletPage deployed for the \
paclet in dir, or the paclet named dir, under the site name in the connected account: the site's objects, the paclet \
resource's directory and the paclet's archives, deepest first, and the feedback form's Databin. With \"Delete\" -> True \
it deletes them, and the Databin too with \"DeleteDatabin\" -> True.";

PacletPageAssetInformation::usage = "PacletPageAssetInformation[paclet, id] reads a versioned asset record from the installed manifest offline.";
PacletPageAsset::usage = "PacletPageAsset[paclet, id] returns a verified cached File or Failure. AllowDownload enables fetching a missing file.";
CheckPacletPage::usage = "CheckPacletPage[catalog, name] checks that the site name, the pages it frames and its \
feedback form are reachable, and gives a report.";

PacletDefinitionScan::usage = "PacletDefinitionScan[dir] loads the paclet in dir and its dependencies in a fresh kernel and \
gives what the documentation cache is keyed by: each symbol's fingerprint, the digest of everything it uses, and the \
graph of the uses.";

PacletPageDependencies::usage = "PacletPageDependencies[dir, file] gives what a markdown page of the paclet in dir depends \
on: the symbols it names, every symbol those reach, and the code its cache key holds.";

PacletDependencyInformation::usage = "PacletDependencyInformation[owner] gives a report of declared libraries and their status. PacletDependencyInformation[owner, names] selects libraries. Use \"Output\" -> \"Association\" for the underlying records."

PacletDependencyReport::usage = "PacletDependencyReport[owner, records] displays a dependency snapshot. report[name] gives one library's record and Normal[report] gives the association of all records."

InstallPacletDependencies::usage = "InstallPacletDependencies[owner, names] installs the selected dependencies and checks their readiness. Give one name, a list of names, All, \"Required\", or \"Optional\". Use \"CheckReadiness\" -> False to install without running readiness checks."

UpdatePacletDependencies::usage = "UpdatePacletDependencies[owner, names] updates the selected installed dependencies to compatible releases or to their declared Git commits. Give one name, a list of names, All, \"Required\", or \"Optional\"."

UninstallPacletDependencies::usage = "UninstallPacletDependencies[owner, names] removes selected optional dependencies from the current user's paclet repository. All selects the removable optional dependencies. PacletPage protects its own installation."

PacletDependencyDialog::usage = "PacletDependencyDialog[owner] opens a desktop dialog for checking, installing, updating and removing the owner's dependencies, required and optional. The \"Title\" and \"Description\" options set the heading and introduction."

BuildPacletDocumentation::usage = "BuildPacletDocumentation[dir] converts the markdown documentation of the paclet in \
dir into documentation notebooks under Documentation/English, and its ResourceDefinition.md into the definition \
notebook its resource is deployed from.";

DeployPacletResource::usage = "DeployPacletResource[dir] builds the paclet in dir afresh, checks the archive holds \
every documentation page, and deploys the paclet resource publicly to the connected cloud account.";

SubmitPacletResource::usage = "SubmitPacletResource[dir] builds the paclet in dir afresh, checks its definition \
notebook and the archive, and submits the paclet to the Wolfram Paclet Repository, without a front end.";

PacletPageWebAssets::usage = "PacletPageWebAssets[] gives the files a documentation site's shell is made with, which a host \
such as Wolfram Studio loads to show a paclet's pages as the site does: an association of \"ShellCSS\", the stylesheet, \
and \"ShellJS\", the script module, each the absolute path of this PacletPage's own, and its \"Version\".";

PublishPacletPage::usage = "PublishPacletPage[dir, name] builds the documentation of the paclet in dir, deploys its \
resource, publishes the site name around it and checks the site; with \"Submit\" -> True it also submits the paclet \
to the Paclet Repository.";

PacletPageIndex::usage = "PacletPageIndex[] gives the documentation sites published in the connected cloud account \
that anyone may read, in the order of their names: for each, its paclet's name, latest version and description, the \
site's title and URL, the paclet resource it documents and the resource's hero image.";

PublishPacletPageIndex::usage = "PublishPacletPageIndex[] publishes an index of the documentation sites in the connected \
cloud account: an API that computes PacletPageIndex[] in the account and keeps its answer for a while, and a page, by \
default the account's root index.html, that lists the sites with their versions and icons, read from the API when it opens.";

BuildBlogEssay::usage = "BuildBlogEssay[source] renders an essay as one self-contained HTML page beside source, a markdown \
file with MarkdownToNotebook's template BlogEssay or the notebook made from it: running text with pictures, each of which \
copies the code that makes it when clicked.
BuildBlogEssay[source, file] writes the page to file.
BuildBlogEssay[source, \"HTML\"] gives the page as a string.";

PacletPageCatalog::resource = "`1` names no published paclet resource: give \"Publisher/Name\", a Paclet Repository URL, \
or the URL of a resource under DeployedResources/Paclet.";
PacletPageCatalog::page = "The published page `1` could not be read (HTTP `2`).";
PacletPageCatalog::nopages = "The published page `1` links to no documentation pages.";
PacletPageCatalog::nonb = "No notebook was found behind `1`; the page is left out.";
PacletPageFiles::catalog = "`1` is not a catalog that PacletPageCatalog gives.";
DeployPacletPage::cloud = "Not connected to the Wolfram Cloud.";
DeployPacletPage::account = "Connected to the Wolfram Cloud as `1`, not as `2`; connect as `2` to publish this site.";
DeployPacletPage::export = "Publishing `1` failed: `2`.";
DeployPacletPage::source = "`1` is not a directory of documentation notebooks.";
DeployPacletPageFeedback::databin = "The feedback Databin could not be created or found: `1`.";
DeployPacletPageFeedback::deploy = "Publishing the feedback page `1` failed: `2`.";
SetPacletPageFeedbackStatus::status = "`1` is not a feedback status; use one of `2`.";
SetPacletPageFeedbackStatus::update = "`1` is not a status update: give id -> status, {id, status}, {id, status, note}, or an entry with \"ID\", \"Status\" and \"Note\".";
PacletPageIndex::cloud = "Not connected to the Wolfram Cloud.";
PacletPageIndex::dir = "`1` is not the name of a cloud directory.";
PublishPacletPageIndex::cloud = "Not connected to the Wolfram Cloud.";
PublishPacletPageIndex::account = "Connected to the Wolfram Cloud as `1`, not as `2`; connect as `2` to publish this index.";
PublishPacletPageIndex::links = "`1` is not a list of links: give label -> URL, each URL starting with https:// or http://.";
PublishPacletPageIndex::dir = "`1` is not the name of a cloud directory.";
PublishPacletPageIndex::target = "`1` is not the name of a cloud object.";
PublishPacletPageIndex::ttl = "`1` is not a number of seconds of at least 60.";
PublishPacletPageIndex::deploy = "Publishing `1` failed: `2`.";
SetPacletPagePermissions::dir = "`1` is not a cloud directory.";
SetPacletPagePermissions::listing = "Listing the cloud directory `1` failed twice; no permissions were set.";

Begin["`Private`"]

$packageDirectory = DirectoryName[$InputFileName];

$webDirectory = FileNameJoin[{ParentDirectory[$packageDirectory], "Assets", "Web"}];

(* the version of this PacletPage, the one whose code runs, and its documentation site, which a
   site's footer names and links to *)
$pacletPageVersion := $pacletPageVersion = Replace[PacletObject[File[ParentDirectory[$packageDirectory]]], {p_PacletObject :> p["Version"], _ -> None}];
$pacletPageSite = "https://www.wolframcloud.com/obj/wolframinstitute/PacletPage";

(* the shell's stylesheet and script, this PacletPage's own: the published sites and any host that
   shows a paclet's pages in the shell load the same two files *)
PacletPageWebAssets[] := <|
    "ShellCSS" -> ExpandFileName[FileNameJoin[{$webDirectory, "shell.css"}]],
    "ShellJS" -> ExpandFileName[FileNameJoin[{$webDirectory, "shell.js"}]],
    "Version" -> $pacletPageVersion
|>;

(* Reading definitions in a fresh kernel must use locally available paclets. *)
Block[{$AllowInternet = False, $AllowDataUpdates = False},
    Scan[Get[FileNameJoin[{$packageDirectory, #}]] &, {"Processes.wl", "Catalog.wl", "Site.wl", "Shell.wl", "Cloud.wl", "ExtraAssets.wl", "Versions.wl", "Feedback.wl", "Check.wl", "Publish.wl", "Local.wl", "Unpublish.wl", "Index.wl", "Dependencies.wl", "DependencySources.wl", "DependencyReport.wl", "DependencyDialog.wl", "Page.wl", "BlogEssay.wl"}]];

End[]

EndPackage[]
