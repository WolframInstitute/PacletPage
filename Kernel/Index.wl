(* ::Package:: *)

(* ==================== an account's index of its documentation sites ====================

   The index lists the documentation sites PacletPage published in an account. A site is an object
   X of the account's root with its frame XPage beside it (Cloud.wl), which anyone may read: a
   private site answers 401 to an anonymous read and is left out. Its page links the paclet
   resource under DeployedResources/Paclet/ it was made for; a site that links none is not one.
   Two sites of one resource, such as a staging copy and the paclet's own, give the one named as
   the paclet. The resource's ResourceObject.wl, read as the account, gives the paclet's name,
   latest version and description; the resource's page, its hero image.

   PublishPacletPageIndex deploys an API that computes the index in the account and keeps its last
   answer for a while, and a page, by default the account's root index.html, that reads the API,
   so the page lists the sites as they are when it is read. *)

(* the format of the API's kept answer: an answer of another format is computed again *)
$indexFormat = 2;

(* the URL of the account's root, ending in "/" *)
indexBase[] := StringTrim[accountBase[], "/"] <> "/";

(* the text of an HTML fragment *)
indexText[s_String] := StringTrim @ htmlUnescape[StringReplace[s, "<" ~~ Shortest[___] ~~ ">" -> ""]];

firstMatch[body_String, pattern_] := First[StringCases[body, pattern, 1], Missing["NotFound"]];

(* the names of the account's root, and the sites among them *)
rootNames[] := URLDecode[Last[StringSplit[First[#], "/"]]] & /@ CloudObjects[$CloudRootDirectory];
siteNames[names_List] := Select[names, MemberQ[names, # <> "Page"] &];

(* the bodies of urls read as anyone reads them, all at once; Missing where the answer is not 200 *)
readBodies[{}] := {};
readBodies[urls_List] := Replace[URLRead[HTTPRequest /@ urls, {"StatusCode", "Body"}],
    {<|"StatusCode" -> 200, "Body" -> body_String|> :> body, other_ :> Missing["HTTP", other]}, {1}];

(* A site's header: the shell's title, its version label when it shows one, and the line under the
   title; an older site's title reads "Title - Line under it". The site's resource is the first
   link to a paclet resource. *)
siteRecord[name_String, base_String, body_String] := Module[{title, sub = Missing["NotFound"], version, resource},
    title = firstMatch[body, "<span class=\"pp-name\">" ~~ t : (Except["<"] ...) ~~ "<" :> indexText[t]];
    If[ MissingQ[title],
        With[{full = firstMatch[body, "<title>" ~~ t : Shortest[___] ~~ "</title>" :> indexText[t]]},
            If[StringQ[full], {title, sub} = PadRight[StringSplit[full, " - ", 2], 2, Missing["NotFound"]]]]
    ];
    If[ MissingQ[sub], sub = firstMatch[body, "<span class=\"pp-sub\">" ~~ s : (Except["<"] ...) ~~ "<" :> indexText[s]]];
    version = firstMatch[body, "<span class=\"pp-ver\">v" ~~ v : (Except["<"] ..) ~~ "<" :> indexText[v]];
    resource = firstMatch[body, "href=\"" ~~ r : (Except["\""] ..) ~~ "\"" /; StringContainsQ[r, "/DeployedResources/Paclet/"] :> htmlUnescape[r]];
    If[ MissingQ[resource],
        Nothing,
        <|
            "Site" -> name, "Title" -> Replace[title, _Missing | "" -> name], "Subtitle" -> Replace[sub, _Missing -> ""],
            "DocsVersion" -> Replace[version, _Missing -> Null], "URL" -> base <> URLEncode[name],
            "Resource" -> StringTrim[resource, "/"] <> "/"
        |>
    ]
];
siteRecord[_, _, _Missing] := Nothing;

(* a staging copy and its paclet's site link one resource: the site named as the paclet stays *)
oneSitePerResource[records_List] := Values @ Map[
    Function[group, First[SortBy[group, {! StringEndsQ[#Resource, "/" <> #Site <> "/"] &, StringLength[#Site] &, #Site &}]]],
    GroupBy[records, #Resource &]
];

(* the resource's own record, read as the account; nothing where the account cannot read it *)
resourceFields[resource_String] := With[{object = CloudObject[resource <> "ResourceObject.wl"]},
    If[ TrueQ[FileExistsQ[object]],
        With[{ro = CloudGet[object]}, If[MatchQ[ro, _[_Association]], Select[KeyTake[First[ro], {"Name", "Version", "Description"}], StringQ], <||>]],
        <||>
    ]
];

heroImage[body_String] := Replace[firstMatch[body, "<img class=\"hero-image\" src=\"" ~~ i : (Except["\""] ..) ~~ "\"" :> htmlUnescape[i]], _Missing -> Null];
heroImage[_] := Null;

(* The hero as the index's icon: its centre square on white, 192 pixels, made once for each image
   and version and kept public in the index's directory; the hero itself where it cannot be made. *)
iconImage[img_?ImageQ] := With[{m = Min[ImageDimensions[img]]}, ImageResize[ImageCrop[RemoveAlphaChannel[img, White], {m, m}], {192, 192}]];
makeIcon[hero_String, object_CloudObject] := With[{img = Import[hero, "PNG"]},
    ImageQ[img] && MatchQ[CloudExport[iconImage[img], "PNG", object, Permissions -> "Public"], _CloudObject]
];
iconURL[dir_String, site_String, hero_String, version_] := With[
    {object = CloudObject[dir <> "/Icons/" <> site <> "-" <> IntegerString[Hash[{hero, version}, "CRC32"], 36] <> ".png"]},
    If[TrueQ[FileExistsQ[object]] || makeIcon[hero, object], First[object], hero]
];
iconURL[_, _, Null, _] := Null;

(* the name a card is headed by: the paclet's name without its publisher, or the site's *)
indexName[paclet_String, _] := Last[StringSplit[paclet, "/"]];
indexName[_, site_String] := site;

(* the account's sites, in the order of their names *)
pacletPageIndex[dir_String, icons_] := Module[{base = indexBase[], sites, records, pages},
    sites = siteNames[rootNames[]];
    records = oneSitePerResource @ MapThread[siteRecord[#1, base, #2] &, {sites, readBodies[base <> URLEncode[#] & /@ sites]}];
    pages = readBodies[Lookup[records, "Resource", {}]];
    SortBy[
        MapThread[
            Function[{record, page},
                With[{fields = resourceFields[record["Resource"]], hero = heroImage[page]},
                    With[{paclet = Lookup[fields, "Name", Null], version = Lookup[fields, "Version", record["DocsVersion"]]},
                        <|
                            "Name" -> indexName[paclet, record["Site"]], record, "Paclet" -> paclet, "Version" -> version,
                            "Description" -> Lookup[fields, "Description", ""], "HeroImage" -> hero,
                            "Image" -> If[TrueQ[icons], iconURL[dir, record["Site"], hero, version], hero]
                        |>
                    ]
                ]
            ],
            {records, pages}
        ],
        {ToLowerCase[#Name] &, #Site &}
    ]
];

(* The kept answer, computed again when it is older than ttl seconds or of another format. A
   refresh asked for computes it again once a minute at most, since anyone may ask. *)
cachedIndex[dir_String, ttl_?NumericQ, refresh_] := Module[{object = CloudObject[dir <> "/MetadataCache"], cached = None},
    If[TrueQ[FileExistsQ[object]], cached = CloudGet[object]];
    If[ AssociationQ[cached] && cached["Format"] === $indexFormat && DateObjectQ[cached["Computed"]] &&
            QuantityMagnitude[Now - cached["Computed"], "Seconds"] < If[TrueQ[refresh], Min[60, ttl], ttl],
        cached,
        With[{result = <|"Format" -> $indexFormat, "Account" -> $UserURLBase, "Computed" -> Now, "Sites" -> pacletPageIndex[dir, True]|>},
            CloudPut[result, object];
            result
        ]
    ]
];

(* the JSON the index page reads: each site's keys in camel case, "url" for "URL" *)
indexKey["URL"] = "url";
indexKey[key_String] := Decapitalize[key];
indexJSON[result_Association] := toJSON[<|
    "account" -> result["Account"], "computed" -> Round[UnixTime[result["Computed"]]],
    "sites" -> Map[KeyMap[indexKey], result["Sites"]]
|>];

indexResponse[dir_String, ttl_, refresh_] := HTTPResponse[indexJSON[cachedIndex[dir, ttl, refresh]], <|
    "StatusCode" -> 200, "ContentType" -> "application/json; charset=utf-8",
    "Headers" -> {"Access-Control-Allow-Origin" -> "*", "Cache-Control" -> "public, max-age=120"}
|>];

(* ==================== the index page ==================== *)

indexLinkQ[label_ -> url_] := StringQ[label] && StringTrim[label] =!= "" && StringQ[url] && StringStartsQ[url, "https://" | "http://"];
indexLinkQ[_] := False;

indexArrow = "<svg viewBox=\"0 0 16 16\" fill=\"none\" stroke=\"currentColor\" stroke-width=\"2\" stroke-linecap=\"round\"><path d=\"M5 11 11 5M6 5h5v5\"/></svg>";

(* the page: the header's links, the first of them highlighted, and the footer's *)
indexPageHTML[spec_Association] := Module[{links = spec["Links"]},
    fillTemplate[readAsset["account-index.html"], <|
        "IndexDocumentTitle" -> esc[spec["Name"]] <> " &#183; Paclets",
        "IndexMetaDescription" -> esc[spec["Description"]],
        "IndexName" -> esc[spec["Name"]],
        "IndexTitle" -> esc[spec["Title"]],
        "IndexDescription" -> esc[spec["Description"]],
        "IndexLinks" -> StringJoin[MapIndexed[
            "<a class=\"btn " <> If[#2 === {1}, "btn-primary", "btn-ghost"] <> "\" href=\"" <> esc[Last[#1]] <> "\">" <> esc[First[#1]] <> " " <> indexArrow <> "</a>\n      " &,
            links]],
        "IndexFooter" -> esc[spec["Name"]] <> StringJoin[(" &#183; <a href=\"" <> esc[Last[#]] <> "\">" <> esc[First[#]] <> "</a>") & /@ links],
        "IndexPacletPage" -> esc[$pacletPageSite],
        "IndexAPI" -> esc[spec["API"]],
        "IndexAPIJSON" -> toJSON[spec["API"]]
    |>]
];

Options[PacletPageIndex] = {"Directory" -> "PacletPageRepository", "Icons" -> False};

PacletPageIndex[opts : OptionsPattern[]] := Which[
    ! TrueQ[$CloudConnected], Message[PacletPageIndex::cloud]; $Failed,
    ! StringQ[OptionValue["Directory"]] || StringTrim[OptionValue["Directory"], "/"] === "",
        Message[PacletPageIndex::dir, OptionValue["Directory"]]; $Failed,
    True, pacletPageIndex[StringTrim[OptionValue["Directory"], "/"], TrueQ[OptionValue["Icons"]]]
];

Options[PublishPacletPageIndex] = {
    "Account" -> Automatic,
    "Name" -> Automatic,
    "Title" -> "Paclets & Documentation",
    "Description" -> Automatic,
    "Links" -> {},
    "Directory" -> "PacletPageRepository",
    "Target" -> "index.html",
    "CacheTime" -> 600
};

PublishPacletPageIndex[opts : OptionsPattern[]] := Module[
    {links, dir, target, ttl, name, description, api, page, apiURL, pageURL, sites},
    links = Replace[OptionValue["Links"], a_Association :> Normal[a]];
    dir = OptionValue["Directory"];
    target = OptionValue["Target"];
    ttl = OptionValue["CacheTime"];
    Which[
        ! ListQ[links] || ! AllTrue[links, indexLinkQ], Message[PublishPacletPageIndex::links, OptionValue["Links"]]; Return[$Failed, Module],
        ! StringQ[dir] || ! siteNameQ[StringTrim[dir, "/"]], Message[PublishPacletPageIndex::dir, dir]; Return[$Failed, Module],
        ! StringQ[target] || StringTrim[target, "/"] === "", Message[PublishPacletPageIndex::target, target]; Return[$Failed, Module],
        ! (NumericQ[ttl] && ttl >= 60), Message[PublishPacletPageIndex::ttl, ttl]; Return[$Failed, Module],
        ! publishingAccountQ[PublishPacletPageIndex, OptionValue["Account"]], Return[$Failed, Module]
    ];
    dir = StringTrim[dir, "/"];
    name = Replace[OptionValue["Name"], Except[_String?(StringTrim[#] =!= "" &)] :> $UserURLBase];
    description = Replace[OptionValue["Description"], Except[_String] :>
        "Wolfram Language paclets from " <> name <> ", each with its documentation site. Versions are read live from the published resources."];

    api = CloudDeploy[
        With[{d = dir, t = N[ttl]}, APIFunction[{"refresh" -> "Boolean" -> False}, indexResponse[d, t, #refresh] &]],
        CloudObject[dir <> "/Metadata"], Permissions -> "Public"];
    If[ ! MatchQ[api, _CloudObject], Message[PublishPacletPageIndex::deploy, dir <> "/Metadata", api]; Return[$Failed, Module]];
    apiURL = First[api];

    page = CloudExport[
        indexPageHTML[<|"Name" -> name, "Title" -> OptionValue["Title"], "Description" -> description, "Links" -> links, "API" -> apiURL|>],
        {"Text", "text/html"}, CloudObject[target], CharacterEncoding -> "UTF-8", Permissions -> "Public"];
    If[ ! MatchQ[page, _CloudObject], Message[PublishPacletPageIndex::deploy, target, page]; Return[$Failed, Module]];
    (* the account's root index is read at the root's own URL *)
    pageURL = If[StringTrim[target, "/"] === "index.html", indexBase[], First[page]];

    (* the first answer computes the index, as anyone reads it, and keeps it *)
    sites = Replace[URLRead[HTTPRequest[apiURL, <|"Query" -> {"refresh" -> "true"}|>], {"StatusCode", "Body"}], {
        <|"StatusCode" -> 200, "Body" -> body_String|> :> Replace[ImportString[body, "RawJSON"], {data_Association :> Length[Lookup[data, "sites", {}]], _ -> Missing["NotRead"]}],
        other_ :> Missing["HTTP", other]
    }];
    <|"Index" -> pageURL, "API" -> apiURL, "Sites" -> sites|>
];
