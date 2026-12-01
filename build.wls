#!/usr/bin/env wolframscript
(* Builds PacletPage's documentation: BuildPacletDocumentation converts docs/ into
   Documentation/English and ResourceDefinition.md into ResourceDefinition.nb.
   See release.wls to publish the paclet and site. *)

$ProgressReporting = False

dir = DirectoryName[$InputFileName]
PacletDirectoryLoad[dir]
Needs["WolframInstitute`PacletPage`"]

result = BuildPacletDocumentation[dir]
If[ ! AssociationQ[result], Exit[1]]
Print[Length[result["Notebooks"]], " pages", If[StringQ[result["Definition"]], " and the definition notebook", ""],
    ": ", Length[result["Converted"]], " converted, ", Length[result["Cached"]], " from the cache, ",
    Length[result["Evaluated"]], " with their examples evaluated afresh"]
If[ result["Failed"] =!= {}, Print["failed: ", result["Failed"]]; Exit[1]]
