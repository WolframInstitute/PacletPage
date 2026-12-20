#!/usr/bin/env wolframscript
(* Releases PacletPage with PublishPacletPage, in one kernel and so one cloud account: builds the
   documentation, deploys the paclet resource, publishes the site with authoring notebooks,
   and checks it. A release built from a commit alone is tagged
   v<version> on it, and the tag pushed.

       wl -f release.wls             (or --dry-run: the build and the resource, not deployed)

   The account is PACLETPAGE_ACCOUNT, by default the Wolfram Institute's. With PACLETPAGE_PARALLEL=0
   the pages are built in this kernel alone. A tree copied without its repository, as onto a pod,
   names the commit it was copied from in PACLETPAGE_COMMIT; its tag is then made where the
   repository is. *)

$ProgressReporting = False

dir = DirectoryName[$InputFileName]
PacletDirectoryLoad[dir]
Needs["WolframInstitute`PacletPage`"]

account = Replace[Environment["PACLETPAGE_ACCOUNT"], Except[_String?(StringLength[#] > 0 &)] -> "wolframinstitute@wolframinstitute.org"]
repository = FileExistsQ[FileNameJoin[{dir, ".git"}]]
commit = If[repository, Automatic,
    Replace[Environment["PACLETPAGE_COMMIT"], Except[_String?(StringMatchQ[#, RegularExpression["[0-9a-f]{40}"]] &)] -> Automatic]]
documentationOptions = Get[FileNameJoin[{dir, "DocumentationOptions.wl"}]]
result = PublishPacletPage[dir, "PacletPage",
    "Account" -> account,
    "DryRun" -> MemberQ[Rest[$ScriptCommandLine], "--dry-run"],
    "Monitor" -> True,
    "VersionHistory" -> True,
    (* PACLETPAGE_PARALLEL=0 builds the pages in this kernel alone, on a machine others share *)
    (* no example shows PacletPage's own version, so a new version alone converts no page again *)
    "BuildOptions" -> {"Parallel" -> Replace[Environment["PACLETPAGE_PARALLEL"], {"0" | "False" -> False, _ -> Automatic}], "CacheVersion" -> False},
    (* the release takes the archive its gate built from the same commit, in the same tree *)
    "ResourceOptions" -> {"Build" -> Automatic, "Commit" -> commit, "PageFeatures" -> documentationOptions["PageFeatures"]},
    "SiteOptions" -> Join[documentationOptions["SiteOptions"], {"FeedbackOptions" -> {"Domains" -> {"wolframinstitute.org", "wolfram.com"}}, "VersionLabel" -> True, "Footer" -> True}]
]
If[ ! AssociationQ[result], Exit[1]]
Print["documentation: ", Length[result["Build"]["Notebooks"]], " pages, failed ", result["Build"]["Failed"]]
Print["resource: ", result["Resource"]["Resource"], If[result["Resource"]["Deployed"], "", " (dry run)"]]
If[ AssociationQ[result["Site"]], Print["site: ", result["Site"]["Site"]]]
(* a release tagged v<version> on the commit it was built from, when it was built from a commit
   alone, without changes beside it *)
tagRelease[resource_Association] := With[{commit = resource["Commit"], tag = "v" <> resource["Version"]},
    Which[
        ! TrueQ[resource["Deployed"]] || ! StringQ[commit] || ! StringMatchQ[commit, RegularExpression["[0-9a-f]{40}"]],
            Print["tag: none, the release was not built from a commit alone"],
        ! repository,
            Print["tag: ", tag, " on ", commit, ", to be made in the repository"],
        True,
            RunProcess[{"git", "-C", dir, "tag", "-a", tag, commit, "-m", "PacletPage " <> resource["Version"]}];
            Print["tag: ", tag, If[MatchQ[RunProcess[{"git", "-C", dir, "push", "origin", tag}], KeyValuePattern["ExitCode" -> 0]], " pushed", " not pushed"]]
    ]
]
If[ AssociationQ[result["Check"]],
    Scan[Print["check failed: ", #["Check"], ": ", #["Detail"]] &, Select[Normal[result["Check"]["Checks"]], ! TrueQ[#["OK"]] &]];
    Print["check: ", If[TrueQ[result["Check"]["OK"]], "everything is reachable", "problems found"]];
    If[TrueQ[result["Check"]["OK"]], tagRelease[result["Resource"]]];
    Exit[If[TrueQ[result["Check"]["OK"]], 0, 1]]
]
