(* Versioned files outside the installed archive. Only the small JSON manifest is local. *)
assetError[reason_, item_] := Failure["PacletPageAsset", <|"MessageTemplate" -> reason, "Item" -> item|>];
assetDigestQ[s_] := StringQ[s] && StringMatchQ[s, RegularExpression["[0-9a-f]{64}"]];
assetBase[site_, v_] := StringReplace[versionRoot[site, v], "/obj/" -> "/download/", 1] <> "/Assets/";
assetLeaf[row_] := Last[StringSplit[row["url"], "/"]];
assetSuffix[row_] := row["sha256"] <> "/" <> assetLeaf[row];

assetRowQ[row_, v_] := AssociationQ[row] && StringQ[row["id"]] && StringTrim[row["id"]] =!= "" &&
    IntegerQ[row["bytes"]] && row["bytes"] > 0 && assetDigestQ[row["sha256"]] &&
    StringQ[row["url"]] && StringMatchQ[row["url"],
        "https://www.wolframcloud.com/download/" ~~ RegularExpression["[A-Za-z0-9_-]+/(?:[A-Za-z0-9_-]+/)*[A-Za-z0-9_-]+"] ~~
        "Versions/" ~~ v ~~ "/Assets/" ~~ row["sha256"] ~~ "/" ~~ RegularExpression["[A-Za-z0-9_-][A-Za-z0-9_.-]*"]];

readAssetManifest[path_, name_, v_, pin_] := Module[{bytes, digest, data, rows},
    If[! StringQ[path] || FileType[path] =!= File || ! versionIDQ[v],
        Return[assetError["Missing manifest or invalid version.", path]]];
    bytes = Quiet[Check[ReadByteArray[path], $Failed]];
    If[! ByteArrayQ[bytes], Return[assetError["Unreadable manifest.", path]]];
    digest = Hash[bytes, "SHA256", "HexString"];
    If[pin =!= Automatic && pin =!= digest, Return[assetError["Manifest SHA-256 mismatch.", path]]];
    data = Quiet[Check[ImportByteArray[bytes, "RawJSON"], $Failed]];
    If[! AssociationQ[data] || data["schemaVersion"] =!= 1 || data["paclet"] =!= name ||
       data["version"] =!= v || ! ListQ[rows = data["assets"]] || ! AllTrue[rows, assetRowQ[#, v] &] ||
       ! DuplicateFreeQ[(#["id"] & /@ rows)],
        Return[assetError["Invalid asset manifest or paclet identity.", path]]];
    <|"Path" -> path, "ManifestSHA256" -> digest, "Rows" -> rows|>
];

installedManifest[p_, key_, pin_] := If[PacletObjectQ[p] && StringQ[key],
    readAssetManifest[p["AssetLocation", key], p["Name"], p["Version"], pin],
    assetError["Expected a paclet and named manifest.", key]];

Options[PacletPageAssetInformation] = {"Manifest" -> "BridgeManifest", "ManifestSHA256" -> Automatic};
PacletPageAssetInformation[p_, id_String, OptionsPattern[]] := With[
    {manifest = installedManifest[p, OptionValue["Manifest"], OptionValue["ManifestSHA256"]]},
    If[FailureQ[manifest], manifest,
        SelectFirst[manifest["Rows"], #["id"] === id &, assetError["Unknown asset id.", id]]]];

(* Stream large files to disk. A successful cloud response may be a login page. *)
assetFileQ[path_, row_] := FileType[path] === File && FileByteCount[path] === row["bytes"] &&
    FileHash[path, "SHA256", "HexString"] === row["sha256"] &&
    Module[{s = OpenRead[path, BinaryFormat -> True], prefix},
        If[! MatchQ[s, _InputStream], Return[False]];
        prefix = WithCleanup[BinaryReadList[s, "Byte", 512], Close[s]];
        ListQ[prefix] && ! StringContainsQ[FromCharacterCode[prefix],
            RegularExpression["(?i)<!doctype\\s+html|<html(?:\\s|>)"]]];

assetFetch[url_, path_, limit_] := Module[{curl = curlExecutable[], run},
    If[! StringQ[curl] || ! TrueQ[$AllowInternet], Return[False]];
    run = Quiet[RunProcess[{curl, "-q", "--fail", "--silent", "--location", "--proto", "=https",
        "--proto-redir", "=https", "--connect-timeout", "20", "--max-time", "1800",
        "--max-filesize", ToString[limit], "--output", path, "--write-out", "%{http_code}", "--", url}]];
    AssociationQ[run] && run["ExitCode"] === 0 && run["StandardOutput"] === "200"
];

$assetCache := FileNameJoin[{$UserBaseDirectory, "ApplicationData", "PacletPage", "Assets"}];
resolveAsset[row_, download_] := Module[{dir, dest, tmp},
    dir = FileNameJoin[{$assetCache, row["sha256"]}];
    dest = FileNameJoin[{dir, assetLeaf[row]}];
    If[! FileExistsQ[dest],
        If[! TrueQ[download], Return[assetError["Asset is not cached.", row["id"]]]];
        If[! DirectoryQ[dir], Quiet[CreateDirectory[dir, CreateIntermediateDirectories -> True]]];
        If[! DirectoryQ[dir], Return[assetError["Cannot create asset cache.", dir]]];
        tmp = FileNameJoin[{dir, CreateUUID[".partial-"]}];
        WithCleanup[
            If[TrueQ[assetFetch[row["url"], tmp, row["bytes"]]] && TrueQ[assetFileQ[tmp, row]],
                Quiet[RenameFile[tmp, dest, OverwriteTarget -> False]]],
            If[FileExistsQ[tmp], DeleteFile[tmp]]]];
    (* This also verifies a concurrent writer's result. Never evict a lazy reader's file. *)
    If[TrueQ[assetFileQ[dest, row]], File[dest], assetError["Missing or corrupt asset.", row["id"]]]
];

Options[PacletPageAsset] = Append[Options[PacletPageAssetInformation], "AllowDownload" -> False];
PacletPageAsset[p_, id_String, OptionsPattern[]] := With[
    {row = PacletPageAssetInformation[p, id, "Manifest" -> OptionValue["Manifest"],
        "ManifestSHA256" -> OptionValue["ManifestSHA256"]]},
    If[FailureQ[row], row, resolveAsset[row, OptionValue["AllowDownload"]]]];

(* Staging may be a git-ignored subdirectory of the project. Exclude it
   from the package, its source archive and a chained submission alike. *)
assetPath[path_] := FileNameJoin[FileNameSplit[ExpandFileName[path]]];

assetExclusions[dir_, spec_, exclusions_] := Module[{root, path, rel},
    If[! AssociationQ[spec] || ! StringQ[spec["Directory"]], Return[exclusions]];
    root = assetPath[dir] <> $PathnameSeparator;
    path = assetPath[spec["Directory"]];
    If[! StringStartsQ[path, root], Return[exclusions]];
    rel = StringDrop[path, StringLength[root]];
    DeleteDuplicates[Join[Flatten[{exclusions}], {rel, rel ~~ $PathnameSeparator ~~ ___}]]
];

(* Catch renamed copies too. Other packages can legitimately ship local WXF
   data. Only hash candidates whose length occurs in this manifest. *)
containsPayloadQ[location_, rows_] := With[{sizes = GroupBy[rows, (#["bytes"] &) -> (#["sha256"] &)]},
    AnyTrue[FileNames["*", location, Infinity], Function[path,
        FileType[path] === File && With[{size = FileByteCount[path]},
            KeyExistsQ[sizes, size] && MemberQ[sizes[size], FileHash[path, "SHA256", "HexString"]]]]]
];

(* Validate the actual ZIP, including reused builds. The manifest is the only
   file that must be present in both the paclet and the public asset tree. *)
assetArchiveQ[archive_, p_, key_, manifest_] := Module[{files, banned, dir, location, copy},
    files = Import[archive, {"ZIP", "FileNames"}];
    banned = assetLeaf /@ manifest["Rows"];
    If[! ListQ[files] || archivePages[archive] === {} ||
        AnyTrue[files, MemberQ[banned, FileNameTake[#]] ||
            StringEndsQ[ToLowerCase[#], ".tte" | ".lean" | ".tar.gz"] &], Return[False]];
    dir = CreateDirectory[];
    WithCleanup[
        location = ExtractPacletArchive[archive, dir];
        If[! StringQ[location] || ! DirectoryQ[location],
            location = First[Select[FileNames["*", dir], DirectoryQ], dir]];
        copy = PacletObject[File[location]];
        PacletObjectQ[copy] && copy["Name"] === p["Name"] && copy["Version"] === p["Version"] &&
            AssociationQ[installedManifest[copy, key, manifest["ManifestSHA256"]]] &&
            ! containsPayloadQ[location, manifest["Rows"]],
        DeleteDirectory[dir, DeleteContents -> True]]
];

assetPlan[p_, spec_, built_, dry_] := Module[
    {key, dir, site, v = p["Version"], manifest, rows, base, paths, files, release},
    If[! AssociationQ[spec] || ! siteNameQ[spec["Site"]] || ! StringQ[spec["Directory"]] ||
        ! DirectoryQ[spec["Directory"]], Return[assetError["Expected Site and staging Directory.", spec]]];
    key = Lookup[spec, "Manifest", "BridgeManifest"];
    dir = assetPath[spec["Directory"]];
    site = spec["Site"];
    manifest = installedManifest[p, key, Automatic];
    If[FailureQ[manifest], Return[manifest]];
    rows = manifest["Rows"];
    base = If[dry, If[rows === {}, "", StringDrop[First[rows]["url"], -StringLength[assetSuffix[First[rows]]]]],
        assetBase[siteURL[site], v]];
    If[(rows =!= {} && ! StringEndsQ[base, "/" <> site <> "Versions/" <> v <> "/Assets/"]) ||
        ! AllTrue[rows, #["url"] === base <> assetSuffix[#] &],
        Return[assetError["Asset URL does not match the release site.", site]]];
    paths = Map[Function[row, With[{path = FileNameJoin[{dir, row["sha256"], assetLeaf[row]}]},
        If[FileExistsQ[path], path, FileNameJoin[{dir, assetLeaf[row]}]]]], rows];
    files = Select[FileNames["*", dir, Infinity], FileType[#] === File &];
    If[Sort[DeleteDuplicates[paths]] =!= Sort[files] ||
        ! TrueQ[And @@ MapThread[assetFileQ, {paths, rows}]],
        Return[assetError["Staging files differ from the manifest.", dir]]];
    If[built["Documentation"]["Missing"] =!= {} || Length[built["Documentation"]["Flagged"]] > 0 ||
        ! TrueQ[assetArchiveQ[built["Archive"], p, key, manifest]],
        Return[assetError["Incomplete documentation, mismatched manifest or bundled payload.", built["Archive"]]]];
    release = <|"url" -> base <> "manifest.json", "sha256" -> manifest["ManifestSHA256"],
        "bytes" -> FileByteCount[manifest["Path"]], "Path" -> manifest["Path"]|>;
    <|"Site" -> site, "Version" -> v, "Name" -> p["Name"], "Release" -> release,
      "Blobs" -> MapThread[Append[#1, "Path" -> #2] &, {rows, paths}]|>
];

assetPublicQ[row_] := With[{tmp = FileNameJoin[{$TemporaryDirectory, CreateUUID["pp-read-"]}]},
    WithCleanup[TrueQ[assetFetch[row["url"], tmp, row["bytes"]]] && TrueQ[assetFileQ[tmp, row]],
        If[FileExistsQ[tmp], DeleteFile[tmp]]]];

assetObject[row_] := CloudObject[StringReplace[row["url"], "/download/" -> "/obj/", 1], Permissions -> "Public"];
assetExists[row_] := FileExistsQ[assetObject[row]];
assetPut[row_] := MatchQ[CopyFile[row["Path"], assetObject[row], OverwriteTarget -> False], _CloudObject];

ensureAsset[row_] := Switch[assetExists[row],
    True, assetPublicQ[row],
    False, TrueQ[assetFileQ[row["Path"], row]] && TrueQ[assetPut[row]] && assetPublicQ[row],
    _, False];

stageAssetPlan[plan_] := Module[{release = plan["Release"], index, record},
    index = readVersionIndex[siteURL[plan["Site"]], plan["Name"]];
    If[! AssociationQ[index], Return[False]];
    record = Lookup[index["versions"], plan["Version"], <||>];
    If[Lookup[record, "manifestSHA256", release["sha256"]] =!= release["sha256"], Return[False]];
    (* Reject drift before writing even a new blob. Never replace existing objects. *)
    Switch[assetExists[release],
        True, TrueQ[assetPublicQ[release]] && AllTrue[plan["Blobs"], assetPublicQ],
        False, AllTrue[plan["Blobs"], ensureAsset] && ensureAsset[release],
        _, False]
];

extraAssetCheck[catalog_, site_] := Module[{url = versionIndexURL[site], index, v, pin, base, tmp, manifest, bad},
    index = Quiet[Check[ImportString[fetchText[url], "RawJSON"], $Failed]];
    If[! validVersionIndexQ[index, catalog["Name"]], Return[check["ExtraAssets", url, False, "Invalid release index"]]];
    v = Replace[catalog["Version"], Except[_String] -> index["current"]];
    pin = Lookup[Lookup[index["versions"], v, <||>], "manifestSHA256", None];
    If[! assetDigestQ[pin] || Lookup[catalog, "ManifestSHA256", pin] =!= pin,
        Return[check["ExtraAssets", url, False, "Missing or conflicting manifest pin"]]];
    base = assetBase[site, v];
    url = base <> "manifest.json";
    tmp = FileNameJoin[{$TemporaryDirectory, CreateUUID["pp-manifest-"]}];
    manifest = WithCleanup[If[TrueQ[assetFetch[url, tmp, 64*1024^2]],
        readAssetManifest[tmp, catalog["Name"], v, pin], $Failed], If[FileExistsQ[tmp], DeleteFile[tmp]]];
    If[! AssociationQ[manifest], Return[check["ExtraAssets", url, False, "Manifest verification failed"]]];
    bad = Select[manifest["Rows"], #["url"] =!= base <> assetSuffix[#] || ! TrueQ[assetPublicQ[#]] &];
    check["ExtraAssets", url, bad === {}, <|"Count" -> Length[manifest["Rows"]], "Failed" -> (#["id"] & /@ bad)|>]
];
