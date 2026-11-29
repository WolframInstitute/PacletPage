(* ::Package:: *)

(* ==================== unified PacletPage XMLElement shell & HTML serializer ====================

   One implementation builds the three-column PacletPage shell as XMLElement expressions:
   - PacletPage[spec, page, opts] returns the shell XMLElement directly (with live Notebook[...]),
     using only safe HTML layout tags so hosts such as Wolfram Studio render it natively.
   - PacletPageFiles[catalog, opts] calls the same shellXML builder with a notebook frame and serializes
     it to ASCII HTML via xmlToHTML for index.html. *)

(* ==================== ASCII HTML serializer ==================== *)

$htmlVoidTags = {"wbr", "input", "br", "hr", "img", "meta", "link"};
$svgSelfClosingTags = {"rect", "path", "circle", "line", "polyline", "polygon"};

xmlAttrHTML[k_String -> True] := " " <> k;
xmlAttrHTML[k_String -> v_String] := " " <> k <> "=\"" <> esc[v] <> "\"";
xmlAttrHTML[_] := "";

xmlToHTML[s_String] := esc[s];
xmlToHTML[Nothing] := "";
xmlToHTML[list_List] := StringJoin[xmlToHTML /@ list];
xmlToHTML[XMLElement["script", attrs_List, {code_String}]] :=
    "<script" <> StringJoin[xmlAttrHTML /@ attrs] <> ">" <> code <> "</script>";
xmlToHTML[XMLElement[tag_String, attrs_List, children_List]] := With[
    {a = StringJoin[xmlAttrHTML /@ attrs]},
    Which[
        MemberQ[$htmlVoidTags, tag], "<" <> tag <> a <> ">",
        MemberQ[$svgSelfClosingTags, tag] && children === {}, "<" <> tag <> a <> "/>",
        True, "<" <> tag <> a <> ">" <> xmlToHTML[children] <> "</" <> tag <> ">"
    ]
];

(* ==================== shared accent tint & layout control specs ==================== *)

(* Parse #rgb or #rrggbb and compute the 92% lighter active-background tint in pure arithmetic,
   avoiding ColorConvert/Lighter so kernels without those functions compute it directly. *)
cssTintHex[hex_String, frac_ : 0.92] := cssMixHex[hex, "#ffffff", frac];

(* the color frac of the way from hex to toward, both #rgb or #rrggbb: the dark theme's active
   colors mix the accent with its rail and with white *)
cssHexRGB[hex_String] := With[{digits = StringDrop[hex, 1]},
    FromDigits[#, 16] & /@ If[StringLength[digits] === 3, StringJoin[#, #] & /@ Characters[digits], StringPartition[digits, 2]]
];
cssMixHex[hex_String, toward_String, frac_] :=
    "#" <> StringJoin[IntegerString[Round[#1 * (1 - frac) + #2 * frac], 16, 2] & @@@ Transpose[{cssHexRGB[hex], cssHexRGB[toward]}]];

$layoutControlNames = {"LeftSidebar", "RightSidebar", "Fullscreen"};

(* Normalize "LayoutControls" into an ordered list of canonical control names, or $Failed. *)
normalizeLayoutControls[False | None | {}] := {};
normalizeLayoutControls[True | All] := $layoutControlNames;
normalizeLayoutControls[name_String] /; MemberQ[$layoutControlNames, name] := {name};
normalizeLayoutControls[names_List] /; AllTrue[names, StringQ[#] && MemberQ[$layoutControlNames, #] &] :=
    Select[$layoutControlNames, MemberQ[names, #] &];
normalizeLayoutControls[_] := $Failed;

$layoutControlSpecs = <|
    "LeftSidebar" -> <|
        "ID" -> "toggleSideL",
        "Kind" -> "left",
        "Label" -> "Toggle left sidebar",
        "Pressed" -> True,
        "Shapes" -> {
            XMLElement["rect", {"x" -> "3", "y" -> "4", "width" -> "14", "height" -> "12", "rx" -> "2"}, {}],
            XMLElement["path", {"d" -> "M8 4v12"}, {}]
        }
    |>,
    "RightSidebar" -> <|
        "ID" -> "toggleSideR",
        "Kind" -> "right",
        "Label" -> "Toggle right sidebar",
        "Pressed" -> True,
        "Shapes" -> {
            XMLElement["rect", {"x" -> "3", "y" -> "4", "width" -> "14", "height" -> "12", "rx" -> "2"}, {}],
            XMLElement["path", {"d" -> "M12 4v12"}, {}]
        }
    |>,
    "Fullscreen" -> <|
        "ID" -> "toggleFull",
        "Kind" -> "fullscreen",
        "Label" -> "Toggle fullscreen",
        "Pressed" -> False,
        "Shapes" -> {
            XMLElement["path", {"d" -> "M3 8V3h5M12 3h5v5M17 12v5h-5M8 17H3v-5"}, {}]
        }
    |>
|>;

layoutSVGXML[shapes_List] := XMLElement["svg", {
    "aria-hidden" -> "true",
    "viewBox" -> "0 0 20 20",
    "fill" -> "none",
    "stroke" -> "currentColor",
    "stroke-width" -> "1.5",
    "stroke-linecap" -> "round",
    "stroke-linejoin" -> "round"
}, shapes];

(* Published pages have established fragment and control IDs. An embedded shell can occur
   several times in one document, so its host identifies elements by their shared classes. *)
shellID[cfg_, name_] := If[TrueQ[Lookup[cfg, "DocumentIDs", False]], "id" -> name, Nothing];

layoutButtonXML[spec_Association, cfg_] := With[{pressed = TrueQ[spec["Pressed"]]},
    XMLElement["button", Join[
        {shellID[cfg, spec["ID"]]},
        {
            "class" -> "pp-layout-btn" <> If[pressed, " on", ""],
            "type" -> "button",
            "data-pp-layout" -> spec["Kind"],
            "aria-label" -> spec["Label"],
            "title" -> spec["Label"],
            "aria-pressed" -> If[pressed, "true", "false"]
        }
    ], {layoutSVGXML[spec["Shapes"]]}]
];

layoutControlsXML[controls_List, hasLeft_, hasSymbols_, cfg_, standalone_ : False] := Module[{active, cls},
    active = Select[controls, Switch[#,
        "LeftSidebar", TrueQ[hasLeft],
        "RightSidebar", TrueQ[hasSymbols],
        _, True
    ] &];
    If[ active === {}, Return[Nothing, Module]];
    cls = If[TrueQ[standalone], "pp-layout-controls pp-layout-controls-bar", "pp-layout-controls"];
    XMLElement["div", Join[
        {"class" -> cls, "role" -> "group", "aria-label" -> "Layout"},
        {"data-pp-layout-controls" -> StringRiffle[$layoutControlSpecs[#]["Kind"] & /@ active, ","]}
    ], layoutButtonXML[$layoutControlSpecs[#], cfg] & /@ active]
];

(* The theme switch shows the site's selected mode, or the other theme in a host with a
   binary switch. A site with "DarkMode" -> False leaves the switch out. *)
themeButtonXML["off", _] := Nothing;
themeButtonXML[_, cfg_] := XMLElement["button", {
    shellID[cfg, "themeToggle"], "class" -> "pp-theme-btn", "type" -> "button",
    "aria-label" -> "Dark mode", "title" -> "Dark mode", "aria-pressed" -> "false"
}, {
    XMLElement["svg", {"class" -> "pp-auto", "aria-hidden" -> "true", "viewBox" -> "0 0 20 20", "fill" -> "none", "stroke" -> "currentColor",
        "stroke-width" -> "1.5"}, {
        XMLElement["circle", {"cx" -> "10", "cy" -> "10", "r" -> "6.5"}, {}],
        XMLElement["path", {"d" -> "M10 3.5a6.5 6.5 0 0 0 0 13z", "fill" -> "currentColor"}, {}]
    }],
    XMLElement["svg", {"class" -> "pp-moon", "aria-hidden" -> "true", "viewBox" -> "0 0 20 20", "fill" -> "none", "stroke" -> "currentColor",
        "stroke-width" -> "1.5", "stroke-linecap" -> "round", "stroke-linejoin" -> "round"},
        {XMLElement["path", {"d" -> "M16 12.5A6.5 6.5 0 0 1 7.5 4a6.5 6.5 0 1 0 8.5 8.5z"}, {}]}],
    XMLElement["svg", {"class" -> "pp-sun", "aria-hidden" -> "true", "viewBox" -> "0 0 20 20", "fill" -> "none", "stroke" -> "currentColor",
        "stroke-width" -> "1.5", "stroke-linecap" -> "round", "stroke-linejoin" -> "round"}, {
        XMLElement["circle", {"cx" -> "10", "cy" -> "10", "r" -> "3.5"}, {}],
        XMLElement["path", {"d" -> "M10 2v2M10 16v2M2 10h2M16 10h2M4.3 4.3l1.4 1.4M14.3 14.3l1.4 1.4M4.3 15.7l1.4-1.4M14.3 5.7l1.4-1.4"}, {}]
    }]
}];

(* The header's button that copies the address of the page shown: a chain link, a check mark for a
   moment once the address is copied. The shell's script makes the address, a host's own where it
   gives one. *)
copyLinkButtonXML[] := XMLElement["button", {
    "class" -> "pp-layout-btn pp-copy-link", "type" -> "button", "data-pp-tool" -> "copylink",
    "aria-label" -> "Copy link to this page", "title" -> "Copy link to this page"
}, {
    XMLElement["svg", {"class" -> "pp-link-icon", "aria-hidden" -> "true", "viewBox" -> "0 0 20 20", "fill" -> "none", "stroke" -> "currentColor",
        "stroke-width" -> "1.5", "stroke-linecap" -> "round", "stroke-linejoin" -> "round"}, {
        XMLElement["path", {"d" -> "M8.5 11.5a3 3 0 0 0 4.2 0l2.6-2.6a3 3 0 0 0-4.2-4.2l-1 1"}, {}],
        XMLElement["path", {"d" -> "M11.5 8.5a3 3 0 0 0-4.2 0l-2.6 2.6a3 3 0 0 0 4.2 4.2l1-1"}, {}]
    }],
    XMLElement["svg", {"class" -> "pp-check-icon", "aria-hidden" -> "true", "viewBox" -> "0 0 20 20", "fill" -> "none", "stroke" -> "currentColor",
        "stroke-width" -> "1.8", "stroke-linecap" -> "round", "stroke-linejoin" -> "round"},
        {XMLElement["path", {"d" -> "M4.5 10.5l3.5 3.5 7.5-8"}, {}]}]
}];

fullExitXML[controls_List, cfg_] := If[ MemberQ[controls, "Fullscreen"],
    XMLElement["button", Join[
        {shellID[cfg, "ppFullExit"]},
        {
            "class" -> "pp-full-exit",
            "type" -> "button",
            "data-pp-layout" -> "fullscreen-exit",
            "aria-label" -> "Exit fullscreen",
            "title" -> "Exit fullscreen (Esc)"
        }
    ], {layoutSVGXML[{XMLElement["path", {"d" -> "M8 3v5H3M17 8h-5V3M12 17v-5h5M3 12h5v5"}, {}]}]}],
    Nothing
];

filterInputXML[filter_String, cfg_] := XMLElement["input", {
    shellID[cfg, "q"], "class" -> "pp-filter", "type" -> "search", "data-pp-filter" -> filter,
    "autocomplete" -> "off", "spellcheck" -> "false", "enterkeyhint" -> "go",
    "placeholder" -> "Filter guides, tutorials and symbols  (/)",
    "title" -> "Type to filter; Enter opens the best match; Esc clears",
    "aria-label" -> "Filter the navigation; Enter opens the best match",
    If[filter === "", Nothing, "value" -> filter]
}, {}];

splitterXML[side_String, cfg_] := With[{left = side === "Left"},
    XMLElement["div", {shellID[cfg, If[left, "splitL", "splitR"]],
        "class" -> If[left, "pp-split pp-split-left", "pp-split pp-split-right"],
        "role" -> "separator", "aria-orientation" -> "vertical", "tabindex" -> "0",
        "aria-label" -> If[left, "Resize the guides rail", "Resize the symbols rail"],
        "title" -> "Drag to resize; double-click to reset"
    }, {}]
];

resourceLinkXML[url_String, label_String, cfg_] := If[url === "", Nothing,
    XMLElement["a", {shellID[cfg, "resourcelink"], "class" -> "pp-home",
        "href" -> url, "target" -> "_blank", "rel" -> "noopener"}, {
        label, " ", XMLElement["svg", {"viewBox" -> "0 0 24 24"}, {XMLElement["path", {"d" -> "M7 17 17 7M9 7h8v8"}, {}]}]
    }]
];

(* Parse a FeedbackEmail template ("To:" and "Subject:" header lines, blank line, body) and fill
   {title}, {page}, {link}, {view}, {notebook}, {date}, matching Assets/Web/page.html. *)
parseFeedbackEmail["", _Association] := None;
parseFeedbackEmail[tpl_String, info_Association] := Module[{lines, i = 1, n, headers = <||>, body, fill, to, subject, filledBody, mailto},
    lines = StringSplit[StringReplace[tpl, {"\r\n" -> "\n", "\r" -> "\n"}], "\n", All];
    n = Length[lines];
    While[i <= n && StringTrim[lines[[i]]] === "", i++];
    While[i <= n && StringTrim[lines[[i]]] =!= "",
        Replace[
            StringCases[lines[[i]], StartOfString ~~ Whitespace ... ~~ k : (LetterCharacter | "-") .. ~~ ":" ~~ Whitespace ... ~~ v : ___ ~~ EndOfString :> {ToLowerCase[k], StringTrim[v]}, 1],
            {{{k_, v_}} :> (headers[k] = v)}
        ];
        i++
    ];
    to = StringDelete[Lookup[headers, "to", ""], Whitespace];
    If[ ! emailAddressQ[to], Return[None, Module]];
    fill[s_String] := StringReplace[s, "{" ~~ k : WordCharacter .. ~~ "}" /; KeyExistsQ[info, k] :> info[k]];
    subject = fill[Lookup[headers, "subject", ""]];
    body = If[i < n, StringRiffle[Drop[lines, i], "\n"], ""];
    filledBody = fill[body];
    mailto = "mailto:" <> to <> "?subject=" <> URLEncode[subject] <> "&body=" <> URLEncode[StringReplace[filledBody, "\n" -> "\r\n"]];
    <|"To" -> to, "Subject" -> subject, "Body" -> filledBody, "Mailto" -> mailto|>
];
parseFeedbackEmail[_, _Association] := None;

(* Page tools bar (#pagetools / .pp-pagetools): Feedback and View source / View built page,
   matching Assets/Web/page.html. *)
pageToolsXML[cfg_Association] := Module[
    {showFeedback = TrueQ[Lookup[cfg, "Feedback", True]],
        showSource = TrueQ[Lookup[cfg, "ViewSource", True]],
        fbURL = Replace[Lookup[cfg, "FeedbackURL", ""], Except[_String] -> ""],
        fbMailTpl = Replace[Lookup[cfg, "FeedbackEmailTemplate", ""], Except[_String] -> ""],
        fbThanks = Replace[Lookup[cfg, "FeedbackThanks", ""], Except[_String] -> ""],
        allFeedback = TrueQ[Lookup[cfg, "AllFeedbackLink", True]],
        view = Lookup[cfg, "View", "built"],
        viewLabel = Lookup[cfg, "ViewLabel", "built page"],
        sourceType = Replace[Lookup[cfg, "SourceType", ""], Except[_String] -> ""],
        sourceURL = Replace[Lookup[cfg, "SourceURL", ""], Except[_String] -> ""],
        info, mailInfo, fbHref, fbTitle, fbEl, srcEl, tools},
    info = <|
        "title" -> Lookup[cfg, "ActiveTitle", ""],
        "page" -> Lookup[cfg, "Current", ""],
        "link" -> "paclet:" <> cfg["Name"] <> "/" <> Lookup[cfg, "Current", ""],
        "view" -> viewLabel,
        "notebook" -> Replace[Lookup[cfg, "PageFile", ""], Except[_String] -> ""],
        "date" -> DateString[TimeZoneConvert[Now, 0], "ISODate"]
    |>;
    mailInfo = parseFeedbackEmail[fbMailTpl, info];
    fbEl = If[ showFeedback,
        fbHref = Which[
            fbURL =!= "", fbURL,
            AssociationQ[mailInfo], mailInfo["Mailto"],
            True, "#feedback"
        ];
        fbTitle = Which[
            fbURL =!= "", "Report a problem with this page or suggest an improvement",
            AssociationQ[mailInfo], "Report a problem with this page (opens an email to " <> mailInfo["To"] <> ")",
            True, "Report a problem with this page or suggest an improvement"
        ];
        XMLElement["a", DeleteCases[Join[
            {
                "class" -> "pp-pagetool",
                "data-pp-tool" -> "feedback",
                "href" -> fbHref,
                "title" -> fbTitle,
                "data-pp-feedback-paclet" -> cfg["Name"],
                "data-pp-feedback-page" -> Lookup[cfg, "Current", ""],
                "data-pp-feedback-title" -> Lookup[cfg, "ActiveTitle", ""],
                "data-pp-feedback-view" -> viewLabel
            },
            If[fbURL =!= "", {
                "data-pp-feedback-url" -> fbURL,
                If[allFeedback && StringEndsQ[fbURL, "/Form"], "data-pp-all-feedback" -> StringReplace[fbURL, RegularExpression["/Form$"] -> "/All"], Nothing]
            }, {}],
            If[AssociationQ[mailInfo], {
                "data-pp-feedback-to" -> mailInfo["To"],
                "data-pp-feedback-subject" -> mailInfo["Subject"],
                "data-pp-feedback-body" -> mailInfo["Body"]
            }, {}],
            If[fbThanks =!= "", {"data-pp-feedback-thanks" -> fbThanks}, {}],
            Which[
                StringStartsQ[fbHref, "mailto:"], {"target" -> "_top"},
                StringStartsQ[fbHref, "http://" | "https://"], {"target" -> "_blank", "rel" -> "noopener"},
                True, {}
            ]
        ], Nothing], {"Feedback"}],
        Nothing
    ];
    srcEl = If[ showSource,
        XMLElement["button", DeleteCases[Join[
            {
                "class" -> "pp-pagetool",
                "type" -> "button",
                "data-pp-tool" -> "viewtoggle",
                "data-view" -> view,
                "title" -> If[view === "source",
                    "Showing the authoring source this page is built from. Click for the built page.",
                    "Show the authoring source this page is built from."]
            },
            If[sourceType =!= "", {"data-pp-source-type" -> sourceType}, {}],
            If[sourceURL =!= "", {"data-pp-source-url" -> sourceURL}, {}]
        ], Nothing], {If[view === "source", "View built page", "View source"]}],
        Nothing
    ];
    tools = DeleteCases[{fbEl, srcEl}, Nothing];
    If[tools === {}, Nothing, XMLElement["div", {"class" -> "pp-pagetools"}, tools]]
];

(* ==================== unified navigation builders ==================== *)

(* Break long CamelCase names cleanly at word boundaries with <wbr>. *)
camelBreakXML[s_String] := Module[{parts},
    parts = StringSplit[s, RegularExpression["(?<=[a-z0-9])(?=[A-Z])"]];
    If[Length[parts] <= 1, {s}, Riffle[parts, XMLElement["wbr", {}, {}]]]
];

pageMatchesFilterQ[page_Association, filter_String] := With[{q = StringTrim[filter]},
    q === "" ||
    StringContainsQ[page["Title"], q, IgnoreCase -> True] ||
    StringContainsQ[page["Name"], q, IgnoreCase -> True] ||
    AnyTrue[Lookup[page, "Keywords", {}], StringContainsQ[#, q, IgnoreCase -> True] &]
];

(* A navigation link for either the static HTML site or the WL XMLElement expression. *)
navLinkXML[id_String, page_Association, class_String, cfg_Association] := Module[
    {current = Lookup[cfg, "Current", None], notebooks = Lookup[cfg, "Notebooks", <||>],
        activeQ, cls, href, kw, nbAttr},
    activeQ = (StringQ[current] && id === current);
    cls = "link " <> class <> If[activeQ, " active", ""];
    href = Lookup[cfg, "LinkPrefix", "paclet:" <> cfg["Name"] <> "/"] <> id;
    kw = If[Lookup[page, "Keywords", {}] === {}, {}, {"data-kw" -> ToLowerCase[StringRiffle[page["Keywords"], " "]]}];
    nbAttr = If[KeyExistsQ[notebooks, id], {"data-nb" -> notebooks[id]}, {}];
    XMLElement["a", Join[{"class" -> cls, "data-id" -> id}, kw, nbAttr, {"href" -> href}], camelBreakXML[page["Title"]]]
];

guideTreeLI[pages_Association, node_Association, cfg_Association] := With[
    {id = node["ID"], kids = node["Children"], current = Lookup[cfg, "Current", None]},
    With[{
        a = navLinkXML[id, pages[id], "gd", cfg],
        activeCls = If[id === current, " active", ""]
    },
        If[ kids === {},
            XMLElement["li", {"class" -> "leaf" <> activeCls}, {a}],
            With[{openAttr = If[(id === current || MemberQ[treeIDs[node], current]), {"open" -> "open"}, {}]},
                XMLElement["li", {"class" -> "branch" <> activeCls}, {
                    XMLElement["details", openAttr, {
                        XMLElement["summary", {}, {a}],
                        XMLElement["ul", {}, guideTreeLI[pages, #, cfg] & /@ kids]
                    }]
                }]
            ]
        ]
    ]
];

(* Unified left rail: definition pages, root guide and its tree, unreached guides, separator,
   tutorials, applications, and symbols when they have no rail of their own. *)
leftRailXML[catalog_Association, cfg_Association] := Module[
    {pages = catalog["Pages"],
        homeID = Lookup[cfg, "HomeID", catalog["RootGuide"]],
        showRootGuide = TrueQ[Lookup[cfg, "ShowRootGuide", True]],
        strip = TrueQ[Lookup[cfg, "StripTitleNumbers", True]],
        filter = Replace[Lookup[cfg, "Filter", ""], Except[_String] -> ""],
        current = Lookup[cfg, "Current", None],
        includeSymbols = !TrueQ[Lookup[cfg, "SymbolsRail", True]],
        definitions, shown, tree, reached, others, tutorials, tuts, apps, references, referenceSections, syms, out = {}, listSection, rootItems},
    definitions = Select[Keys[pages], StringStartsQ[#, "resource/"] &];
    tree = If[StringQ[homeID] && StringStartsQ[homeID, "guide/"] && KeyExistsQ[pages, homeID], guideTree[pages, homeID, {}], None];
    reached = If[AssociationQ[tree], treeIDs[tree], {}];
    others = SortBy[Select[Keys[pages], StringStartsQ[#, "guide/"] && ! MemberQ[reached, #] &], guideKey[pages[#]] &];
    tutorials = SortBy[Select[Keys[pages], StringStartsQ[#, "tutorial/"] &], tutorialKey[pages[#]] &];
    (* Ordered by numbered titles above; strip numbering for display unless StripTitleNumbers -> False. *)
    shown = If[strip, Map[shownPage, pages], pages];
    If[ StringTrim[filter] === "",
        rootItems = DeleteCases[Join[
            Map[XMLElement["li", {"class" -> "leaf" <> If[# === current, " active", ""]}, {navLinkXML[#, shown[#], "res", cfg]}] &, definitions],
            If[ AssociationQ[tree],
                Join[
                    If[showRootGuide,
                        {XMLElement["li", {"class" -> "leaf" <> If[homeID === current, " active", ""]}, {navLinkXML[homeID, shown[homeID], "gd", cfg]}]},
                        {}
                    ],
                    guideTreeLI[shown, #, cfg] & /@ tree["Children"]
                ],
                {}
            ]
        ], Nothing];
        If[rootItems =!= {},
            AppendTo[out, XMLElement["ul", {"class" -> "pp-nav-root"}, rootItems]]
        ];
        If[ others =!= {},
            AppendTo[out, XMLElement["div", {"class" -> "pp-nav-label"}, {If[AssociationQ[tree], "Other guides", "Guides"]}]];
            AppendTo[out, XMLElement["ul", {"class" -> "pp-nav-root"}, guideTreeLI[shown, guideTree[shown, #, reached], cfg] & /@ others]]
        ],
        With[{matchedGuides = Select[Join[definitions, reached, others], pageMatchesFilterQ[shown[#], filter] &]},
            If[ matchedGuides =!= {},
                    AppendTo[out, XMLElement["ul", {"class" -> "pp-nav-root"},
                    Map[XMLElement["li", {"class" -> "leaf" <> If[# === current, " active", ""]},
                        {navLinkXML[#, shown[#], If[StringStartsQ[#, "resource/"], "res", "gd"], cfg]}] &, matchedGuides]]]
            ]
        ]
    ];
    listSection[ids_List, heading_String, cls_String] := Module[{kept = Select[ids, pageMatchesFilterQ[shown[#], filter] &]},
        If[kept === {}, Return[{}, Module]];
        {
            XMLElement["div", {"class" -> "pp-nav-label"}, {heading}],
            XMLElement["ul", {"class" -> "pp-nav-tutorials"},
                Map[Function[id,
                    With[{p = railPage[shown[id]], liAttrs = If[id === current, {"class" -> "active"}, {}]},
                        XMLElement["li", liAttrs, {
                            navLinkXML[id, p, cls <> If[TrueQ[Lookup[p, "Stub", False]], " stub", ""], cfg]
                        }]
                    ]
                ], kept]
            ]
        }
    ];
    tuts = Select[tutorials, ! applicationQ[shown[#]] && pageMatchesFilterQ[shown[#], filter] &];
    apps = Select[tutorials, applicationQ[shown[#]] && pageMatchesFilterQ[shown[#], filter] &];
    If[ (tuts =!= {} || apps =!= {}) && out =!= {},
        AppendTo[out, XMLElement["div", {"class" -> "pp-nav-sep"}, {}]]
    ];
    out = Join[out, listSection[tuts, "Tutorials", "tut"], listSection[apps, "Applications", "app"]];
    (* the reference pages other than symbols, a format's, a service's and so on, under a heading
       for their kind, after the tutorials *)
    references = GroupBy[SortBy[Select[Keys[pages], otherReferencePageQ], ToLowerCase[shown[#]["Title"]] &], referenceKind];
    referenceSections = Catenate[KeyValueMap[listSection[#2, referenceKindLabel[#1], "ref"] &, KeySortBy[references, referenceKindLabel]]];
    If[ referenceSections =!= {} && tuts === {} && apps === {} && out =!= {},
        AppendTo[out, XMLElement["div", {"class" -> "pp-nav-sep"}, {}]]
    ];
    out = Join[out, referenceSections];
    If[ includeSymbols,
        syms = Select[SortBy[Select[Keys[shown], symbolPageQ], symbolKey[shown[#]] &], pageMatchesFilterQ[shown[#], filter] &];
        If[ syms =!= {},
            If[out =!= {}, AppendTo[out, XMLElement["div", {"class" -> "pp-nav-sep"}, {}]]];
            out = Join[out, {
                XMLElement["div", {"class" -> "pp-nav-label"}, {"Symbols"}],
                XMLElement["ul", {"class" -> "pp-nav-symbols"},
                    Map[Function[id,
                        With[{liAttrs = If[id === current, {"class" -> "active"}, {}]},
                            XMLElement["li", liAttrs, {navLinkXML[id, shown[id], "sym", cfg]}]
                        ]
                    ], syms]
                ]
            }]
        ]
    ];
    DeleteCases[out, Nothing]
];

(* On a streamed site the first symbol batch is visible before the guide tree arrives.
   The notebook host receives all links as declarative elements. Both use the same rail
   markup, picker and styles. Only the site serializes early interactions and the inert tail. *)
$symbolRailPreScript = StringJoin[
    "(function (rail) {",
    "if (rail.classList.contains('indexable')) {",
    "var choice = null; try { choice = localStorage.getItem('pp-symbol-index:' + location.pathname); } catch (e) {}",
    "if (choice === 'on' || choice === 'off') rail.classList.toggle('indexed', choice === 'on');",
    "}",
    "if (!rail.classList.contains('indexed')) return;",
    "function choose(value) { rail.dataset.pendingLetter = value; delete rail.dataset.extraBatches; }",
    "rail.onclick = function (event) {",
    "if (event.target.matches('.symbol-letters button')) choose(event.target.value);",
    "if (event.target.matches('.symbol-more')) rail.dataset.extraBatches = Number(rail.dataset.extraBatches || 0) + 1;",
    "};",
    "rail.onchange = function (event) { if (event.target.id === 'symbol-first-letter') choose(event.target.value); };",
    "})(document.currentScript.parentNode);"
];

symbolRailParts[catalog_Association, cfg_Association] := Module[
    {pages = catalog["Pages"], enabled = TrueQ[Lookup[cfg, "SymbolsRail", True]],
        setting = Lookup[cfg, "SymbolIndex", Automatic], stream = TrueQ[Lookup[cfg, "StreamSymbols", False]],
        filter = Lookup[cfg, "Filter", ""],
        resource = Replace[Lookup[cfg, "Resource", ""], Except[_String] -> ""],
        ids, indexable, indexed, letters, buckets, initial, group, batch, batchSize = 45,
        positions, label, remaining, count, initialOf, rowXML, rowsXML, buttonXML, optionXML,
        symbolCountText, moreText, ulEl, remainingEl, letterButtons, letterOptions, railEl, railClass, prefixShown},
    ids = SortBy[Select[Keys[pages], symbolPageQ[#] && pageMatchesFilterQ[pages[#], filter] &], symbolKey[pages[#]] &];
    indexable = enabled && setting =!= False && Length[ids] > 24;
    indexed = indexable && TrueQ[setting];
    initialOf[id_String] := Replace[ToUpperCase[StringTake[StringDrop[id, 4], UpTo[1]]], "" -> "#"];
    buckets = If[indexable, GroupBy[ids, initialOf], <||>];
    letters = Join[
        CharacterRange["A", "Z"],
        Select[Keys[buckets], ! StringMatchQ[#, RegularExpression["[A-Z]"] | "$"] &],
        If[KeyExistsQ[buckets, "$"], {"$"}, {}]
    ];
    (* the index opens on All, every symbol, and a letter narrows it *)
    initial = If[indexable, "All", ""];
    group = If[indexable, ids, {}];
    batch = Which[stream && indexed, Take[group, UpTo[batchSize]], enabled, ids, True, {}];
    positions = If[indexed, KeyTake[AssociationThread[ids -> Range[0, Length[ids] - 1]], batch], <||>];
    remaining = If[stream && indexed, Select[ids, ! KeyExistsQ[positions, #] &], {}];
    label = If[indexable, "All names", ""];
    prefixShown = indexed && initial =!= "All" && Length[group] > batchSize;
    count[number_Integer] := StringReplace[IntegerString[number], RegularExpression["(?<=\\d)(?=(?:\\d{3})+$)"] -> ","];
    rowXML[id_String] := XMLElement["li", DeleteCases[{
        If[KeyExistsQ[positions, id], "data-position" -> IntegerString[positions[id]], Nothing],
        If[indexable && ! StringStartsQ[id, "ref/" ~~ RegularExpression["[a-zA-Z$]"]], "data-letter" -> initialOf[id], Nothing]
    }, Nothing], {navLinkXML[id, pages[id], "sym", cfg]}];
    rowsXML[names_List] := rowXML /@ names;
    buttonXML[letter_String] := XMLElement["button", DeleteCases[{
        "type" -> "button",
        "value" -> letter,
        "aria-label" -> If[letter === "All", "Show all symbols", "Jump to " <> letter],
        "aria-pressed" -> If[letter === initial, "true", "false"],
        If[letter === "All" || KeyExistsQ[buckets, letter], Nothing, "disabled" -> "disabled"]
    }, Nothing], {letter}];
    optionXML[letter_String] := XMLElement["option", {"value" -> letter}, {letter}];
    symbolCountText = If[indexable, initial <> " \:00b7 " <> count[Length[group]] <> If[Length[group] === 1, " symbol", " symbols"], ""];
    moreText = If[indexable && Length[group] > batchSize, "Show " <> IntegerString[Min[batchSize, Length[group] - batchSize]] <> " more", ""];
    ulEl = XMLElement["ul", {"class" -> "pp-nav-symbols"}, rowsXML[batch]];
    remainingEl = If[remaining === {}, Nothing, XMLElement["template", {"id" -> "symbol-rest"}, rowsXML[remaining]]];
    letterButtons = If[indexable, buttonXML /@ Prepend[letters, "All"], {}];
    letterOptions = If[indexable, optionXML /@ Prepend[Select[letters, KeyExistsQ[buckets, #] &], "All"], {}];
    railClass = StringRiffle[Join[If[indexable, {"indexable"}, {}], If[indexed, {"indexed"}, {}]], " "];
    railEl = XMLElement["nav", DeleteCases[{
        shellID[cfg, "side-right"],
        "class" -> StringTrim["pp-side-right " <> railClass],
        "data-batch-size" -> IntegerString[batchSize],
        "aria-label" -> "Symbols"
    }, Nothing], {
        If[stream, XMLElement["script", {}, {$symbolRailPreScript}], Nothing],
        If[indexable, XMLElement["div", {"class" -> "symbol-index"}, {
            XMLElement["div", {"class" -> "symbol-heading"}, {
                XMLElement["h2", {}, {"Symbols"}],
                XMLElement["span", {"class" -> "symbol-total"}, {count[Length[ids]]}],
                If[indexable, XMLElement["button", {
                    "type" -> "button", "class" -> "symbol-index-toggle",
                    "aria-pressed" -> If[indexed, "true", "false"],
                    "aria-label" -> "Index by first letter", "title" -> "Index by first letter"
                }, {"A\:2013Z"}], Nothing]
            }],
            XMLElement["div", {"class" -> "symbol-browse"}, {
                XMLElement["div", {"class" -> "symbol-letters", "role" -> "group", "aria-label" -> "First letter"}, letterButtons],
                XMLElement["div", {"class" -> "symbol-letter-picker"}, {
                    XMLElement["label", {If[stream, "for" -> "symbol-first-letter", Nothing]}, {"First letter"}],
                    XMLElement["div", {"class" -> "symbol-select"}, {
                        XMLElement["select", {shellID[cfg, "symbol-first-letter"]}, letterOptions]
                    }]
                }],
                XMLElement["div", DeleteCases[{"class" -> "symbol-prefix", If[prefixShown, Nothing, "hidden" -> "hidden"]}, Nothing], {
                    XMLElement["label", {If[stream, "for" -> "symbol-prefix", Nothing]}, {"Symbol group"}],
                    XMLElement["div", {"class" -> "symbol-select"}, {
                        XMLElement["select", {shellID[cfg, "symbol-prefix"]}, {
                            XMLElement["option", {"value" -> ""}, {label}]
                        }],
                        XMLElement["span", {"class" -> "symbol-selection", "aria-hidden" -> "true"}, {label}]
                    }]
                }]
            }],
            XMLElement["div", {"class" -> "symbol-count", "role" -> "status"}, If[symbolCountText === "", {}, {symbolCountText}]],
            If[stream, XMLElement["noscript", {}, {XMLElement["a", {"href" -> resource}, {"Open the documentation"}]}], Nothing]
        }], Nothing],
        XMLElement["div", {"class" -> "symbol-scroll"}, {
            ulEl,
            XMLElement["button", DeleteCases[{
                "class" -> "symbol-more",
                "type" -> "button",
                If[indexed && Length[group] > batchSize, Nothing, "hidden" -> "hidden"]
            }, Nothing], If[moreText === "", {}, {moreText}]]
        }]
    }];
    <|
        "Rail" -> railEl,
        "Remaining" -> remainingEl,
        "HasSymbols" -> (enabled && ids =!= {}),
        "List" -> ulEl,
        "Slots" :> <|
            "railClass" -> railClass,
            "batchSize" -> IntegerString[batchSize],
            "indexHidden" -> If[indexable, "", "hidden"],
            "symbolTotal" -> count[Length[ids]],
            "letterButtons" -> xmlToHTML[letterButtons],
            "letterOptions" -> xmlToHTML[letterOptions],
            "prefixHidden" -> If[prefixShown, "", "hidden"],
            "initialOption" -> "<option value=\"\">" <> esc[label] <> "</option>",
            "initialGroup" -> esc[label],
            "symbolCount" -> esc[symbolCountText],
            "symbols" -> xmlToHTML[ulEl],
            "moreHidden" -> If[indexed && Length[group] > batchSize, "", "hidden"],
            "moreText" -> moreText,
            "remainingSymbols" -> xmlToHTML[remainingEl]
        |>
    |>
];

(* ==================== unified header, footer & shell ==================== *)

formatVersionTag[label_String] := If[StringMatchQ[label, DigitCharacter ~~ ___], "v" <> label, label];

drawerButtonXML[cfg_, side_, label_, glyph_] := XMLElement["button", {
    shellID[cfg, If[side === "left", "navToggle", "symToggle"]], "class" -> "pp-drawer-toggle",
    "type" -> "button", "data-pp-drawer" -> side, "aria-label" -> label, "aria-expanded" -> "false"
}, {glyph}];

headerXML[cfg_, layout_, hasLeft_, hasSymbols_] := With[{
    title = cfg["Title"], ver = Lookup[cfg, "VersionTag", None],
    sub = Lookup[cfg, "Subtitle", ""], filter = Lookup[cfg, "Filter", ""]
},
    XMLElement["header", {shellID[cfg, "hdr"], "class" -> "pp-hdr"}, {
        If[hasLeft, drawerButtonXML[cfg, "left", "Guides and tutorials", "\:2630"], Nothing],
        XMLElement["a", {shellID[cfg, "homelink"], "class" -> "pp-brand link", "href" -> Lookup[cfg, "BrandURL", "#"]}, {
            XMLElement["span", {"class" -> "pp-name"}, {title,
                If[StringQ[ver] && ver =!= "", XMLElement["span", {"class" -> "pp-ver"}, {formatVersionTag[ver]}], Nothing]}],
            If[StringQ[sub] && sub =!= "", XMLElement["span", {"class" -> "pp-sub"}, {sub}], Nothing]
        }],
        If[TrueQ[Lookup[cfg, "ShowFilter", True]], filterInputXML[filter, cfg], Nothing],
        If[hasSymbols, drawerButtonXML[cfg, "right", "Symbols", "\:22ee"], Nothing],
        XMLElement["div", {"class" -> "pp-actions"}, {
            layout, copyLinkButtonXML[], themeButtonXML[Lookup[cfg, "Theme", "auto"], cfg],
            resourceLinkXML[Lookup[cfg, "Resource", ""], Lookup[cfg, "ResourceLabel", "Resource page"], cfg]
        }]
    }]
];

footerXML[cfg_] := With[{ver = Lookup[cfg, "PacletPageVersion", $pacletPageVersion]},
    XMLElement["footer", {shellID[cfg, "ftr"], "class" -> "pp-ftr"}, {
        "Published with ", XMLElement["a", {"href" -> $pacletPageSite, "target" -> "_blank", "rel" -> "noopener"},
            {"PacletPage" <> If[StringQ[ver], " " <> ver, ""]}]
    }]
];

shellAccentStyle[accent_String] := "--pp-accent: " <> accent <> "; --pp-light-active-bg: " <> cssTintHex[accent] <>
    "; --pp-light-active-fg: " <> accent <> "; --pp-dark-active-bg: " <> cssMixHex[accent, "#1e2023", 0.78] <>
    "; --pp-dark-active-fg: " <> cssMixHex[accent, "#ffffff", 0.35] <> ";";

(* Frame hosts can stream the large symbol list before the guide tree. After parsing, both
   hosts present the same left/content/right layout and keyboard order. *)
shellXML[catalog_Association, cfg_Association] := Module[
    {header = TrueQ[Lookup[cfg, "Header", True]],
        stream = TrueQ[Lookup[cfg, "StreamSymbols", False]], controls = Lookup[cfg, "LayoutControls", {}],
        accent = Lookup[cfg, "Accent", Automatic], left, right, symbols, hasLeft, hasRight, layout, content},
    left = leftRailXML[catalog, cfg];
    hasLeft = left =!= {};
    symbols = symbolRailParts[catalog, cfg];
    hasRight = symbols["HasSymbols"];
    right = symbols["Rail"];
    layout = layoutControlsXML[controls, hasLeft, hasRight, cfg, !header];
    content = If[KeyExistsQ[cfg, "Content"], cfg["Content"], {pageToolsXML[cfg], cfg["Notebook"]}];
    XMLElement["div", {
        "class" -> StringRiffle[{"pp-shell", If[hasLeft, Nothing, "pp-no-left"], If[hasRight, Nothing, "pp-no-symbols"]}, " "],
        If[StringQ[accent], "style" -> shellAccentStyle[accent], Nothing],
        "data-paclet-page" -> catalog["Name"],
        If[StringQ[Lookup[cfg, "Current", None]], "data-paclet-id" -> cfg["Current"], Nothing],
        If[StringQ[Lookup[cfg, "ActiveTitle", None]], "data-paclet-title" -> cfg["ActiveTitle"], Nothing],
        "data-paclet-view" -> Lookup[cfg, "View", "built"]
    }, {
        If[header, headerXML[cfg, layout, hasLeft, hasRight], layout],
        fullExitXML[controls, cfg],
        XMLElement["div", {shellID[cfg, "main"], "class" -> "pp-main"}, {
            XMLElement["div", {shellID[cfg, "scrim"], "class" -> "pp-scrim"}, {}],
            If[stream && hasRight, right, Nothing],
            If[hasLeft, XMLElement["nav", {shellID[cfg, "side"], "class" -> "pp-side", "aria-label" -> "Guides and tutorials"}, left], Nothing],
            If[hasLeft, splitterXML["Left", cfg], Nothing],
            XMLElement["main", {shellID[cfg, "content"], "class" -> "pp-content"}, content],
            If[hasRight, splitterXML["Right", cfg], Nothing],
            If[!stream && hasRight, right, Nothing]
        }],
        If[TrueQ[Lookup[cfg, "Footer", False]], footerXML[cfg], Nothing],
        symbols["Remaining"]
    }]
];
