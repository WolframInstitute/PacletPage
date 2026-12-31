(* A release owns a complete site, including the notebooks the cloud renderer
   reads. The shared index is data only. Old shells read it too. *)
versionIDQ[v_] := StringQ[v] && StringMatchQ[v, RegularExpression["[0-9]+(?:[.][0-9]+)*"]];
versionRoot[site_String, v_?versionIDQ] := site <> "Versions/" <> v;
versionIndexURL[site_] := site <> "Versions/index.json";

validVersionIndexQ[index_, name_] := AssociationQ[index] && index["paclet"] === name &&
    AssociationQ[index["versions"]] && AllTrue[Keys[index["versions"]], versionIDQ] &&
    KeyExistsQ[index["versions"], index["current"]] &&
    AllTrue[Values[index["versions"]], MatchQ[#, KeyValuePattern[{"date" -> _String, "pages" -> _Integer}]] &];

readVersionIndex[site_, name_] := With[{object = CloudObject[versionIndexURL[site]]},
    Switch[FileExistsQ[object],
        False, <|"paclet" -> name, "versions" -> <||>|>,
        True, With[{data = CloudImport[object, "RawJSON"]}, If[validVersionIndexQ[data, name], data, $Failed]],
        _, $Failed]
];

writeVersionIndex[site_, data_, permissions_] := MatchQ[
    CloudExport[toJSON[data], {"Text", "application/json"}, CloudObject[versionIndexURL[site]],
        CharacterEncoding -> "UTF-8", Permissions -> permissions], _CloudObject];

nextVersionIndex[index_, version_, date_, count_, pin_ : None] := Module[
    {record = Lookup[index["versions"], version, <||>]},
    If[pin =!= None,
        If[! assetDigestQ[pin] || Lookup[record, "manifestSHA256", pin] =!= pin, Return[$Failed]];
        record = Append[record, "manifestSHA256" -> pin]];
    Join[index, <|"current" -> version, "versions" -> Append[index["versions"],
        version -> Join[record, <|"date" -> date, "pages" -> count|>]]|>]
];

DeployPacletPage::versions = "Could not retain the release for `1`. Check the numeric version, archive, cloud notebooks and release index.";

stageVersion[site_, catalog_, archive_, permissions_] := Module[
    {version = catalog["Version"], index, root, base, pages, copies, result, release, next},
    If[! versionIDQ[version] || ! StringQ[archive] || ! FileExistsQ[archive] || catalog["Kind"] =!= "Cloud",
        Return[$Failed, Module]];
    index = readVersionIndex[site, catalog["Name"]];
    If[! AssociationQ[index] || ! StringMatchQ[catalog["Name"], RegularExpression["[A-Za-z0-9_-]+/[A-Za-z0-9_-]+"]],
        Return[$Failed, Module]];
    root = versionRoot[site, version];
    base = root <> "/Documentation/";
    release = <|"site" -> site, "version" -> version, "original" -> catalog["DocBase"],
        "install" -> root <> "/" <> StringReplace[catalog["Name"], "/" -> "__"] <> "-" <> version <> ".paclet"|>;
    If[! AllTrue[Keys[catalog["Pages"]], StringMatchQ[#, RegularExpression["(resource|ref|guide|tutorial)/[^/?#]+(/[^/?#]+)*"]] &&
        DisjointQ[StringSplit[#, "/"], {".", ".."}] &], Return[$Failed, Module]];
    pages = Association @ KeyValueMap[Function[{id, entry},
        id -> Append[entry, "Notebook" -> base <> pagePath[id] <> ".nb"]], catalog["Pages"]];
    next = nextVersionIndex[index, version, DateString[{"Year", "-", "Month", "-", "Day"}],
        Length[pages], Lookup[catalog, "ManifestSHA256", None]];
    If[! AssociationQ[next], Return[$Failed, Module]];
    copies = KeyValueMap[Function[{id, entry}, {CloudObject[entry["Notebook"]], pages[id]["Notebook"]}], catalog["Pages"]];
    If[! MatchQ[cloudCopy[archive, CloudObject[release["install"], Permissions -> permissions]], _CloudObject], Return[$Failed, Module]];
    result = With[{access = permissions}, mapBlocks[Function[pair,
        MatchQ[cloudCopy[First[pair], CloudObject[Last[pair], Permissions -> access]], _CloudObject]], copies]];
    If[! ListQ[result] || Length[result] =!= Length[copies] || ! AllTrue[result, TrueQ], Return[$Failed, Module]];
    <|"Root" -> root, "Previous" -> index,
      "Index" -> next,
      "Catalog" -> Join[catalog, <|"DocBase" -> base, "Pages" -> pages, "Release" -> release|>]|>
];

publishVersion[snapshot_, files_, permissions_, feedback_] := Module[
    {root = snapshot["Root"], site = snapshot["Catalog"]["Release"]["site"], settings},
    settings = <|"site" -> site, "name" -> snapshot["Index"]["paclet"], "owner" -> connectedAccount[],
        "permissions" -> permissions, "feedback" -> feedback|>;
    If[! MatchQ[exportPage[files["page.html"], root <> "/SitePage", permissions], _CloudObject] ||
       ! MatchQ[exportPage[files["index.html"], root <> "/Site", permissions], _CloudObject] ||
       ! MatchQ[CloudDeploy[versionAdminPage[settings], CloudObject[site <> "Admin"], Permissions -> "Private"], _CloudObject],
        Return[False, Module]];
    readVersionIndex[site, settings["name"]] === snapshot["Previous"]
];

(* An admin request never supplies an object path. Only an old version named by
   this site's own index can be removed. Require a deliberate top-level form POST. *)
purgeAllowedQ[index_, version_, confirmation_] := versionIDQ[version] && version === confirmation &&
    version =!= index["current"] && KeyExistsQ[index["versions"], version] &&
    ! KeyExistsQ[index["versions"][version], "manifestSHA256"];

purgeVersion[settings_, index_, version_, confirmation_] := Module[
    {site = settings["site"], root, objects, next = index},
    If[! purgeAllowedQ[index, version, confirmation] || readVersionIndex[site, settings["name"]] =!= index,
        Return[False, Module]];
    root = versionRoot[site, version];
    objects = cloudTree[root];
    If[! ListQ[objects] || ! AllTrue[objects, StringQ[#] && (# === root || strictlyBeneathQ[root, #]) &], Return[False, Module]];
    (* A direct resource deploy can precede the index entry. *)
    If[AnyTrue[objects, StringStartsQ[#, root <> "/Assets/"] &], Return[False, Module]];
    If[! AllTrue[objects, MatchQ[DeleteObject[CloudObject[#]], Null] &], Return[False, Module]];
    next["versions"] = KeyDrop[index["versions"], version];
    readVersionIndex[site, settings["name"]] === index && writeVersionIndex[site, next, settings["permissions"]]
];

versionAdminHTML[settings_, index_] := Module[{site = esc[settings["site"]], row},
    row[v_] := StringJoin[
        "<tr><td><a href=\"", versionRoot[site, v], "/Site\">", v, "</a>",
        If[v === index["current"], " (current)", ""], "</td><td>", esc[index["versions"][v]["date"]],
        "</td><td>", ToString[index["versions"][v]["pages"]], "</td><td>",
        If[! purgeAllowedQ[index, v, v], "Protected",
            "<form method=\"post\" action=\"" <> site <> "Admin\"><input type=\"hidden\" name=\"version\" value=\"" <> v <>
            "\"><input required name=\"confirm\" aria-label=\"Type " <> v <> " to purge\" placeholder=\"Type " <> v <>
            "\"> <button>Purge " <> v <> "</button></form>"], "</td></tr>"];
    StringJoin["<!doctype html><meta charset=utf-8><title>Release administration</title>",
        "<style>body{font:16px/1.5 system-ui;margin:5% auto;padding:0 20px;max-width:880px}table{width:100%;text-align:left;border-collapse:collapse}td,th{padding:10px;border-bottom:1px solid #ccc}button{color:#a20}a{color:#065c9d}</style>",
        "<h1>", esc[settings["name"]], "</h1><a href=\"", site, "\">Current site</a>",
        If[TrueQ[settings["feedback"]], " &middot; <a href=\"" <> site <> "Feedback/All\">Feedback</a>", ""],
        "<h2>Version history</h2><p>Purging permanently removes this site's copy of the package, notebooks and site for that version. Feedback is retained.</p>",
        "<table><tr><th>Version</th><th>Published</th><th>Pages</th><th>Action</th></tr>",
        row /@ ReverseSortBy[Keys[index["versions"]], versionKey], "</table>"]
];

versionAdminAnswer[who_, settings_, method_, headers_, form_] := Module[{index, site = settings["site"]},
    If[! StringQ[who] || ToLowerCase[who] =!= ToLowerCase[settings["owner"]], Return[plainResponse[403, "Owner only."], Module]];
    index = readVersionIndex[site, settings["name"]];
    If[! validVersionIndexQ[index, settings["name"]], Return[plainResponse[503, "Release index unavailable."], Module]];
    Switch[method,
        "GET", HTTPResponse[versionAdminHTML[settings, index], <|"ContentType" -> "text/html; charset=utf-8",
            "Headers" -> {"Cache-Control" -> "private, no-store", "Content-Security-Policy" -> "frame-ancestors 'none'; script-src 'none'; base-uri 'none'; form-action 'self'"}|>],
        "POST",
            If[Lookup[headers, "referer", ""] =!= site <> "Admin" || Lookup[headers, "sec-fetch-dest", ""] =!= "document" ||
               Lookup[headers, "sec-fetch-user", ""] =!= "?1", Return[plainResponse[403, "Use the administration form."], Module]];
            If[! purgeAllowedQ[index, Lookup[form, "version"], Lookup[form, "confirm"]],
                Return[plainResponse[400, "Type the exact version of a previous release."], Module]];
            If[TrueQ[purgeVersion[settings, index, form["version"], form["confirm"]]],
                HTTPResponse["", <|"StatusCode" -> 303, "Headers" -> {"Location" -> site <> "Admin"}|>],
                plainResponse[500, "Purge incomplete. Check the release index and objects before retrying."]],
        _, plainResponse[405, "Use GET or POST."]]
];

versionAdminPage[settings_] := Delayed[versionAdminAnswer[$RequesterWolframID, settings, HTTPRequestData["Method"],
    requestHeaders[], toAssociation[HTTPRequestData["FormRules"]]]];
