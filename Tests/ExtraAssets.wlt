(* All cloud and transport operations in these tests use local fixtures. *)
Begin["WolframInstitute`PacletPage`Private`"]

assetFixture[fn_] := Module[{root = CreateDirectory[], source, manifest, sha, site, row, json, p, pin},
    WithCleanup[
        site = "https://www.wolframcloud.com/obj/demo/Bridge";
        source = FileNameJoin[{root, "sample.tte"}];
        Export[source, "verified payload", "Text"];
        sha = FileHash[source, "SHA256", "HexString"];
        row = <|"id" -> "demo", "bytes" -> FileByteCount[source], "sha256" -> sha,
            "url" -> assetBase[site, "1.0.0"] <> sha <> "/sample.tte",
            "bridge" -> <|"domain" -> "A\[Times]B", "requires" -> {"A", "B"}|>|>;
        json = <|"schemaVersion" -> 1, "paclet" -> "Demo/Bridge", "version" -> "1.0.0", "assets" -> {row}|>;
        manifest = FileNameJoin[{root, "bridges.json"}];
        With[{stream = OpenWrite[manifest, BinaryFormat -> True]},
            WithCleanup[BinaryWrite[stream, StringToByteArray[StringReplace[
                ExportString[json /. "A\[Times]B" -> "domainPlaceholder", "RawJSON"], "domainPlaceholder" -> "A\[Times]B"], "UTF-8"]], Close[stream]]];
        pin = FileHash[manifest, "SHA256", "HexString"];
        Put[Unevaluated[PacletObject[<|"Name" -> "Demo/Bridge", "Version" -> "1.0.0",
            "Extensions" -> {{"Asset", "Assets" -> {{"BridgeManifest", "bridges.json"}}}}|>]],
            FileNameJoin[{root, "PacletInfo.wl"}]];
        p = PacletObject[File[root]];
        Block[{$assetCache = FileNameJoin[{root, "cache"}], assetFetch, accountBase, readVersionIndex,
            assetExists, assetPut, fetchText, $AllowInternet = False},
            accountBase[] := "https://www.wolframcloud.com/obj/demo";
            fn[p, row, source, manifest, pin, json, site]],
        DeleteDirectory[root, DeleteContents -> True]]
];

VerificationTest[
    assetFixture[Function[{p, row, src, path, pin, data, site},
        {PacletPageAssetInformation[p, "demo", "ManifestSHA256" -> pin] === row,
         FailureQ[PacletPageAssetInformation[p, "absent"]],
         FailureQ[PacletPageAssetInformation[p, "demo", "ManifestSHA256" -> row["sha256"]]],
         FailureQ[readAssetManifest[path, data["paclet"], "2.0.0", pin]],
         FailureQ[readAssetManifest[path, "Another/Paclet", "1.0.0", pin]]}]],
    ConstantArray[True, 5], TestID -> "Assets: raw pin and installed identity, preserving metadata"
]

VerificationTest[
    assetFixture[Function[{p, row, src, path, pin, data, site},
        Export[path, Append[data, "assets" -> {row, row}], "RawJSON"];
        {FailureQ[PacletPageAssetInformation[p, "demo"]],
         NoneTrue[{"../sample.tte", "..", "%2e%2e", "a?b", "a/b", "a#b", ""},
            Function[leaf, assetRowQ[Append[row, "url" -> StringReplace[row["url"], "sample.tte" -> leaf]], "1.0.0"]]],
         ! assetRowQ[row, "1.0.1"], ! assetRowQ[Append[row, "bytes" -> 0], "1.0.0"]}]],
    ConstantArray[True, 4], TestID -> "Assets: duplicate ids and unsafe or drifting paths fail closed"
]

VerificationTest[
    assetFixture[Function[{p, row, src, path, pin, data, site}, Module[{calls = 0, miss, hit, again, corrupt},
        assetFetch[_, tmp_, _] := (calls++; CopyFile[src, tmp]; True);
        miss = PacletPageAsset[p, "demo"];
        hit = PacletPageAsset[p, "demo", "AllowDownload" -> True];
        again = PacletPageAsset[p, "demo"];
        If[MatchQ[hit, File[_String]], Export[First[hit], "tampered payload", "Text"]];
        corrupt = PacletPageAsset[p, "demo", "AllowDownload" -> True];
        {FailureQ[miss], MatchQ[hit, File[_String]], hit === again, calls, FailureQ[corrupt],
            FileExistsQ[FileNameJoin[{$assetCache, row["sha256"], "sample.tte"}]]}]]],
    {True, True, True, 1, True, True}, TestID -> "Assets: offline miss, explicit download, revalidated hits, never evict"
]

VerificationTest[
    assetFixture[Function[{p, row, src, path, pin, data, site}, Module[{dest, invalid, winner},
        dest = FileNameJoin[{$assetCache, row["sha256"], "sample.tte"}];
        assetFetch[_, tmp_, _] := (Export[tmp, "<html>sign in</html>", "Text"]; True);
        invalid = PacletPageAsset[p, "demo", "AllowDownload" -> True];
        assetFetch[_, tmp_, _] := (CopyFile[src, tmp]; CopyFile[src, dest]; True);
        winner = PacletPageAsset[p, "demo", "AllowDownload" -> True];
        Export[src, "<!DOCTYPE html><html>", "Text"];
        {FailureQ[invalid], winner === File[dest], FileNames[".partial-*", DirectoryName[dest]],
            assetFileQ[src, <|"bytes" -> FileByteCount[src], "sha256" -> FileHash[src, "SHA256", "HexString"]|>]}]]],
    {True, True, {}, False}, TestID -> "Assets: reject HTML even with matching digest, verify concurrent winner and clean temporary files"
]

VerificationTest[
    assetFixture[Function[{p, row, src, path, pin, data, site}, Module[{log = {}, plan, ok, drift},
        plan = <|"Name" -> "Demo/Bridge", "Version" -> "1.0.0", "Site" -> "Bridge",
            "Blobs" -> {Append[row, "Path" -> src]},
            "Release" -> <|"url" -> assetBase[site, "1.0.0"] <> "manifest.json", "Path" -> path,
                "sha256" -> pin, "bytes" -> FileByteCount[path]|>|>;
        readVersionIndex[_, _] := <|"versions" -> <||>|>;
        assetExists[_] := False;
        assetPut[r_] := (AppendTo[log, {"put", assetLeaf[r]}]; True);
        assetFetch[url_, tmp_, _] := (AppendTo[log, {"get", FileNameTake[url]}];
            CopyFile[If[url === row["url"], src, path], tmp]; True);
        ok = stageAssetPlan[plan];
        assetExists[_] := True;
        assetFetch[_, tmp_, _] := (CopyFile[src, tmp]; True);
        drift = stageAssetPlan[plan];
        {ok, drift, log}]]],
    {True, False, {{"put", "sample.tte"}, {"get", "sample.tte"}, {"put", "manifest.json"}, {"get", "manifest.json"}}},
    TestID -> "Assets: read back blobs before releasing manifest, reject drift before writes"
]

VerificationTest[
    assetFixture[Function[{p, row, src, path, pin, data, site}, Module[{index, catalog, ok},
        index = nextVersionIndex[<|"paclet" -> data["paclet"], "versions" -> <||>|>, "1.0.0", "today", 2, pin];
        catalog = <|"Name" -> data["paclet"], "Version" -> "1.0.0", "ManifestSHA256" -> pin|>;
        fetchText[_] := ExportString[index, "RawJSON"];
        assetFetch[url_, tmp_, _] := (CopyFile[If[url === row["url"], src, path], tmp]; True);
        ok = extraAssetCheck[catalog, site]["OK"];
        Export[src, "different", "Text"];
        {ok, extraAssetCheck[catalog, site]["OK"], extraAssetCheck[Append[catalog, "ManifestSHA256" -> "bad"], site]["OK"]}]]],
    {True, False, False}, TestID -> "Assets: anonymous check verifies index, manifest and actual bytes"
]

VerificationTest[
    Module[{index, pin = StringRepeat["a", 64]},
        index = nextVersionIndex[<|"versions" -> <||>|>, "1", "today", 2, pin];
        index = nextVersionIndex[index, "1", "today", 3];
        index = nextVersionIndex[index, "2", "today", 1];
        index = nextVersionIndex[index, "3", "today", 1];
        {purgeAllowedQ[index, "1", "1"], purgeAllowedQ[index, "2", "2"], purgeAllowedQ[index, "3", "3"],
            nextVersionIndex[index, "1", "today", 2, StringRepeat["b", 64]]}],
    {False, True, False, $Failed}, TestID -> "Assets: retained release keeps its pin across refresh and promotion"
]

VerificationTest[
    assetFixture[Function[{p, row, src, path, pin, data, site}, Module[{plan, log = {}},
        plan = <|"Name" -> data["paclet"], "Version" -> "1.0.0", "Site" -> "Bridge",
            "Blobs" -> {Append[row, "Path" -> src]},
            "Release" -> <|"url" -> assetBase[site, "1.0.0"] <> "manifest.json", "Path" -> path,
                "sha256" -> pin, "bytes" -> FileByteCount[path]|>|>;
        readVersionIndex[_, _] := <|"versions" -> <||>|>;
        assetExists[_] := False;
        assetPut[r_] := (AppendTo[log, assetLeaf[r]]; True);
        assetFetch[_, tmp_, _] := (CopyFile[path, tmp]; True);
        {stageAssetPlan[plan], log}]]],
    {False, {"sample.tte"}}, TestID -> "Assets: failed readback prevents manifest publication"
]

VerificationTest[
    assetFixture[Function[{p, row, src, path, pin, data, site}, Module[{dir, staging, spec, built, plan, invalid},
        dir = DirectoryName[src];
        staging = CreateDirectory[FileNameJoin[{dir, "extra-assets"}]];
        CreateDirectory[FileNameJoin[{staging, row["sha256"]}]];
        CopyFile[src, FileNameJoin[{staging, row["sha256"], "sample.tte"}]];
        spec = <|"Site" -> "Bridge", "Directory" -> staging|>;
        built = <|"Archive" -> "fixture", "Documentation" -> <|"Missing" -> {}, "Flagged" -> <||>|>|>;
        Block[{assetArchiveQ = True &},
            plan = assetPlan[p, spec, built, True];
            invalid = assetPlan[p, KeyDrop[spec, "Site"], built, True];
            Export[FileNameJoin[{staging, "extra.txt"}], "unlisted", "Text"];
            {AssociationQ[plan], FailureQ[invalid], FailureQ[assetPlan[p, spec, built, True]],
             AnyTrue[assetExclusions[dir, spec, {}], StringMatchQ["extra-assets", #] &],
             containsPayloadQ[dir, {row}]}
        ]]]],
    {True, True, True, True, True}, TestID -> "Assets: dry run checks complete staging tree and explicit site"
]

VerificationTest[
    assetFixture[Function[{p, row, src, path, pin, data, site}, Module[{spec, script},
        spec = archiveTarget[DirectoryName[src]];
        script = archiveLoadScript["/tmp/test.paclet", spec];
        {spec["Assets"], SyntaxQ[script], StringFreeQ[script, "Needs["],
            StringContainsQ[script, "AssetLocation"], StringContainsQ[archiveLoadScript["p", "Pub`Name`"], "Needs["]}]]],
    {{"BridgeManifest"}, True, True, True, True}, TestID -> "Assets: archive check selects documentation or kernel from extensions"
]

VerificationTest[
    Module[{index, settings, deleted = False},
        index = <|"versions" -> <|"1" -> <||>, "2" -> <||>|>, "current" -> "2"|>;
        settings = <|"site" -> "https://example.test/obj/demo/Bridge", "name" -> "Demo/Bridge"|>;
        Block[{readVersionIndex = Function[Null, index], cloudTree = Function[root, {root <> "/Assets/manifest.json"}],
            DeleteObject = Function[Null, deleted = True]},
            {purgeVersion[settings, index, "1", "1"], deleted}]
    ],
    {False, False}, TestID -> "Assets: direct deployment prevents purge even before index promotion"
]

End[]
