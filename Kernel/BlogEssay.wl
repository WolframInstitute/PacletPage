(* ::Package:: *)

(* ==================== a notebook as a blog essay ====================

   BuildBlogEssay renders an essay, a notebook of MarkdownToNotebook's BlogEssay template or the
   markdown it is made from, as one self-contained HTML page: running text with pictures, a sticky
   contents menu, and under each picture the code that makes it, which a click copies.

   What the template says about a cell is in the cell's TaggingRules, <|"BlogEssay" -> <|"Role" -> role,
   "Name" -> name, "Alt" -> text|>|>:
     "Figure", "Hero"   the input of a picture; its outputs follow in the same group, whose state says
                        whether the code is shown as well
     "Image"            a picture without code
     "Helper"           definitions the pictures use, not shown
     "Prelude"          what copied code starts with, such as a PacletInstall and a Needs, not shown
   and the page's title, date, author, description, notice and stripe are in the notebook's. *)

BuildBlogEssay::source = "`1` is not a notebook, a notebook file or a markdown file.";
BuildBlogEssay::convert = "`1` was not converted to a notebook.";
BuildBlogEssay::write = "The page could not be written to `1`.";
BuildBlogEssay::raster = "The output `1` could not be rendered as an image.";
BuildBlogEssay::parse = "The code of `1` could not be read; its picture is shown without it.";

BuildBlogEssay::helper = "Code of the `1` cell could not be read; the code copied from the pictures that use it is incomplete.";

Options[BuildBlogEssay] = {"Converter" -> Automatic, "ImageResolution" -> 144, "Robots" -> None, "SmartQuotes" -> True};

BuildBlogEssay[source_, opts : OptionsPattern[]] := BuildBlogEssay[source, Automatic, opts];
BuildBlogEssay[source_, target_, OptionsPattern[]] := Enclose[
    Module[{nb = Confirm[essaySource[source, OptionValue["Converter"]]], html, file},
        html = Confirm @ Block[{$essayResolution = OptionValue["ImageResolution"], $essayQuotes = TrueQ[OptionValue["SmartQuotes"]]},
            essayPage[nb, OptionValue["Robots"]]
        ];
        If[target === "HTML", Return[html, Module]];
        file = Replace[target, {File[f_] :> f, Automatic :> essayTarget[source]}];
        If[! StringQ[file], Message[BuildBlogEssay::source, source]; Confirm[$Failed]];
        If[! essayWrite[file, StringToByteArray[html, "UTF-8"]], Message[BuildBlogEssay::write, file]; Confirm[$Failed]];
        File[ExpandFileName[file]]
    ],
    $Failed &
];

(* whether all of it was written *)
essayWrite[file_String, bytes_ByteArray] := With[{stream = Quiet[OpenWrite[file, BinaryFormat -> True]]},
    Head[stream] === OutputStream && With[{written = Quiet[Check[BinaryWrite[stream, bytes]; True, False]]},
        Quiet[Check[Close[stream]; True, False]] && written
    ]
];

essayTarget[File[f_]] := essayTarget[f];
essayTarget[f_String] := FileNameJoin[{DirectoryName[ExpandFileName[f]], FileBaseName[f] <> ".html"}];
essayTarget[_] := "essay.html";

essaySource[nb_Notebook, _] := nb;
essaySource[File[f_], spec_] := essaySource[f, spec];
essaySource[f_String, spec_] /; FileExistsQ[f] := Switch[ToLowerCase[FileExtension[f]],
    "nb", Replace[Quiet[Get[f]], Except[_Notebook] :> (Message[BuildBlogEssay::source, f]; $Failed)],
    "md", Replace[converter[spec][ExpandFileName[f], "Notebook"], Except[_Notebook] :> (Message[BuildBlogEssay::convert, f]; $Failed)],
    _, Message[BuildBlogEssay::source, f]; $Failed
];
essaySource[other_, _] := (Message[BuildBlogEssay::source, other]; $Failed);

(* ==================== the notebook's cells as blocks ==================== *)

essayOptions[(Notebook | Cell)[_, rest___]] := Association[Cases[{rest}, _Rule | _RuleDelayed]];
essayAssociation[a_] := Replace[a, {l_List :> Association[l], Except[_Association] -> <||>}];
essayTag[expr_] := essayAssociation[Lookup[essayAssociation[Lookup[essayOptions[expr], TaggingRules, <||>]], "BlogEssay", <||>]];
essayStyle[Cell[_, s_String, ___]] := s;
essayStyle[_] := "";

(* cells in order: an input with its outputs is one block, any other group, such as a section, its
   cells; positions in a group's state are the cells it shows *)
essayBlocks[cells_List] := Catenate[essayBlock /@ cells];
essayBlock[Cell[CellGroupData[cells : {first_, __}, state_ : Open], ___]] /; MemberQ[{"Input", "Code"}, essayStyle[first]] := With[
    {visible = Switch[state, _List, state, Closed, {1}, _, Range[Length[cells]]]},
    {<|
        "Type" -> "Figure", "Tag" -> essayTag[first], "Input" -> first, "ShowCode" -> MemberQ[visible, 1],
        "Outputs" -> Cases[cells[[Select[visible, 1 < # <= Length[cells] &]]], c_Cell /; StringStartsQ[essayStyle[c], "Output"]]
    |>}
];
essayBlock[Cell[CellGroupData[cells_List, ___], ___]] := essayBlocks[cells];
essayBlock[cell_Cell] := With[{tag = essayTag[cell], style = essayStyle[cell]},
    {<|"Tag" -> tag, "Cell" -> cell, "Style" -> style, "Type" -> Which[
        MemberQ[{"Helper", "Prelude"}, tag["Role"]], tag["Role"],
        style === "Output" || tag["Role"] === "Image", "Picture",
        MemberQ[{"Input", "Code", "Program", "ExternalLanguage"}, style], "Program",
        KeyExistsQ[$essayHeadings, style], "Heading",
        MemberQ[{"Title", "Date", "Author", "Notice", "Subtitle"}, style], style,
        StringStartsQ[style, "Item" | "Subitem" | "Subsubitem"], "Item",
        MatchQ[First[cell], BoxData[_GridBox]], "Table",
        tag["Role"] === "Quote" || MatchQ[essayOptions[cell][CellFrame], {{_?Positive, 0 | False}, {0 | False, 0 | False}}], "Quote",
        style === "DisplayFormula", "Formula",
        True, "Text"
    ]|>}
];
essayBlock[_] := {};

$essayHeadings = <|"Chapter" -> "h2", "Section" -> "h2", "Subsection" -> "h3", "Subsubsection" -> "h4"|>;

(* ==================== running text ==================== *)

(* the quotes and apostrophes of prose, as a typesetter sets them *)
essayQuotes[s_String] := If[ ! TrueQ[$essayQuotes], s,
    StringReplace[s, {
        "'" ~~ r : (("s" | "t" | "re" | "ve" | "ll" | "d" | "m") ~~ WordBoundary) :> "\[CloseCurlyQuote]" <> r,
        p : (StartOfString | WhitespaceCharacter | "(" | "[" | "\[LongDash]") ~~ "\"" :> p <> "\[OpenCurlyDoubleQuote]",
        p : (StartOfString | WhitespaceCharacter | "(" | "[" | "\[LongDash]" | "\[OpenCurlyDoubleQuote]") ~~ "'" :> p <> "\[OpenCurlyQuote]",
        "\"" -> "\[CloseCurlyDoubleQuote]", "'" -> "\[CloseCurlyQuote]"
    }]
];

essayText[TextData[l_List]] := essayText /@ l;
essayText[TextData[x_]] := {essayText[x]};
essayText[BoxData[b_]] := {essayFormula[b]};
essayText[s_String] := With[{parts = StringSplit[essayQuotes[s], "\n"]}, Sequence @@ Riffle[parts, XMLElement["br", {}, {}]]];
essayText[StyleBox[x_, spec___]] := Fold[
    XMLElement[#2, {}, Flatten[{#1}]] &,
    essayText[x],
    Pick[{"em", "strong", "s"}, {
        MemberQ[{spec}, "TI" | (FontSlant -> "Italic" | Italic)],
        MemberQ[{spec}, FontWeight -> "Bold" | Bold],
        ! FreeQ[{spec}, "StrikeThrough" -> True]
    }]
];
essayText[ButtonBox[x_, opts___]] := With[{url = essayLink[Lookup[Association[Cases[{opts}, _Rule]], ButtonData, None]]},
    If[url === None, essayText[x], XMLElement["a", {"href" -> url}, Flatten[{essayText[x]}]]]
];
essayText[Cell[BoxData[b_], ___]] := essayFormula[b];
essayText[Cell[x_, ___]] := Sequence @@ Flatten[{essayText[x]}];
essayText[x_List] := Sequence @@ (essayText /@ x);
essayText[other_] := essayFormula[other];

essayLink[{URL[u_String], ___} | URL[u_String]] := u;
essayLink[u_String] /; StringStartsQ[u, "http"] := u;
essayLink[u_String] /; StringStartsQ[u, "paclet:"] := With[{path = StringDelete[u, StartOfString ~~ "paclet:"]},
    If[ StringMatchQ[path, ("ref" | "guide" | "tutorial") ~~ "/" ~~ __],
        "https://reference.wolfram.com/language/" <> path <> ".html",
        "https://resources.wolframcloud.com/PacletRepository/resources/" <> path
    ]
];
essayLink[_] := None;

(* a formula in a line: code as code, simple mathematics as MathML, which browsers typeset, and
   anything else as a picture *)
essayFormula[b_] := Which[
    StringQ[essayCode[b]], XMLElement["code", {}, {essayCode[b]}],
    FreeQ[essayMath[b], $Failed], XMLElement["math", {}, {essayMath[b]}],
    True, With[{picture = essayPicture[b]}, If[picture === $Failed, "", essayImage[picture, "", {"class" -> "inline"}]]]
];
essayCode[s_String] := s;
essayCode[RowBox[l_List]] := With[{parts = essayCode /@ l}, If[AllTrue[parts, StringQ], StringJoin[parts], $Failed]];
essayCode[ButtonBox[b_, ___]] := essayCode[b];
essayCode[BoxData[b_]] := essayCode[b];
essayCode[_] := $Failed;

essayMath[s_String] := Which[
    StringMatchQ[s, NumberString], XMLElement["mn", {}, {s}],
    StringMatchQ[s, LetterCharacter ..], XMLElement["mi", {}, {s}],
    StringMatchQ[s, Whitespace | ""], XMLElement["mspace", {"width" -> "0.2em"}, {}],
    True, XMLElement["mo", {}, {s}]
];
essayMath[RowBox[l_List]] := XMLElement["mrow", {}, essayMath /@ l];
essayMath[(FormBox | StyleBox | TagBox | Cell | ButtonBox)[b_, ___]] := essayMath[b];
essayMath[(BoxData | TextData)[b_]] := essayMath[b];
essayMath[SqrtBox[b_, ___]] := XMLElement["msqrt", {}, {essayMath[b]}];
essayMath[RadicalBox[b_, n_, ___]] := XMLElement["mroot", {}, essayMath /@ {b, n}];
essayMath[FractionBox[a_, b_, ___]] := XMLElement["mfrac", {}, essayMath /@ {a, b}];
essayMath[SubscriptBox[a_, b_, ___]] := XMLElement["msub", {}, essayMath /@ {a, b}];
essayMath[SuperscriptBox[a_, b_, ___]] := XMLElement["msup", {}, essayMath /@ {a, b}];
essayMath[SubsuperscriptBox[a_, b_, c_, ___]] := XMLElement["msubsup", {}, essayMath /@ {a, b, c}];
essayMath[_] := $Failed;

(* the text alone, for a heading's anchor and the page's title *)
essayPlain[expr_] := StringTrim[StringJoin[essayPlainPart[expr]]];
essayPlainPart[s_String] := s;
essayPlainPart[l_List] := StringJoin[essayPlainPart /@ l];
essayPlainPart[XMLElement[_, _, c_]] := essayPlainPart[c];
essayPlainPart[_] := "";

(* ==================== pictures ==================== *)

(* what an output shows, in light colors on white, with the empty border cut off. The border has no tolerance: with
   one, BorderDimensions takes a row of pixels that only thin lines cross for empty, and cuts off the root of a tree *)
essayPicture[BoxData[b_]] := essayPicture[b];
essayPicture[b_] := With[{im = Quiet @ Rasterize[Style[RawBoxes[b], LightDark -> "Light", ShowStringCharacters -> False], "Image", Background -> White, ImageResolution -> $essayResolution]},
    If[ ! ImageQ[im],
        Message[BuildBlogEssay::raster, Short[b]]; $Failed,
        ImagePad[im, -Map[Max[0, # - 6] &, BorderDimensions[im, 0], {2}]]
    ]
];

(* a picture's PNG without the chunks of text that date it, so the same source gives the same page:
   after the signature of 8 bytes, each chunk is 4 bytes of length, 4 of type, the data, and 4 of checksum *)
essayPNG[im_] := With[{bytes = Normal[ExportByteArray[im, "PNG"]]},
    ByteArray[Join[Take[bytes, 8], Catenate[Reap[
        Module[{at = 9, size},
            While[at < Length[bytes],
                size = 12 + FromDigits[bytes[[at ;; at + 3]], 256];
                If[! MemberQ[{"tEXt", "iTXt", "zTXt", "eXIf", "tIME"}, FromCharacterCode[bytes[[at + 4 ;; at + 7]]]], Sow[bytes[[at ;; at + size - 1]]]];
                at += size
            ]
        ]
    ][[2, 1]]]]]
];

essayImage[im_, alt_String, attributes_List : {}] := With[{size = Round[ImageDimensions[im] 72 / $essayResolution]},
    XMLElement["img", Join[attributes, {
        "src" -> "data:image/png;base64," <> BaseEncode[essayPNG[im]],
        "width" -> ToString[First[size]], "height" -> ToString[Last[size]], "alt" -> alt}], {}]
];

essayFigure[block_, code_] := Module[{tag = block["Tag"], hero, images, alt, shown},
    hero = tag["Role"] === "Hero";
    alt = Lookup[tag, "Alt", Lookup[tag, "Name", ""]];
    images = DeleteCases[essayPicture[First[#]] & /@ block["Outputs"], $Failed];
    shown = essayImage[#, alt] & /@ images;
    XMLElement["div",
        Join[{"class" -> If[hero, "figure hero", "figure"]}, If[StringQ[tag["Name"]], {"id" -> "figure-" <> essaySlug[tag["Name"]]}, {}]],
        Join[
            If[TrueQ[block["ShowCode"]], {essayProgram[block["Input"]]}, {}],
            Which[
                shown === {}, {},
                StringQ[code], {XMLElement["button", {"class" -> "c2c", "type" -> "button", "data-code" -> code, "aria-label" -> "Copy the code of this picture"}, shown]},
                True, shown
            ]
        ]
    ]
];

(* code shown on the page, as it is written *)
essayProgram[cell_Cell] := XMLElement["pre", {}, {XMLElement["code", {}, {essaySourceText[cell]}]}];
essaySourceText[Cell[s_String, ___]] := s;
essaySourceText[Cell[BoxData[b_], ___]] := With[{code = essayCode[If[ListQ[b], RowBox[b], b]]},
    If[ StringQ[code], code,
        Replace[Quiet[UsingFrontEnd[FrontEndExecute[FrontEnd`ExportPacket[Cell[BoxData[b], "Input"], "InputText"]]]], {{s_String, ___} :> s, _ -> ""}]
    ]
];
essaySourceText[Cell[t_, ___]] := essayPlain[essayText[t]];

(* ==================== the code a click copies ====================

   The text of one Input cell, which a notebook takes as a cell when it is pasted. It has the
   preludes the picture needs, the definitions its code uses, from the helpers and the pictures
   before it, folded into one iconized object, and then the code as it is in the notebook. *)

(* the context the code is read in; a page has one of its own, so that removing it takes nobody's symbols *)
$essayContext = "BlogEssayCode`";

(* the packages the preludes load, where they are installed, in the order they load them. Code is
   read and written with them on the context path as a notebook has them after the preludes: the
   last loaded first, before System`. A notebook evaluates the preludes' lines of a pasted cell
   before it reads the lines after them, so a definition in an icon names their symbols as the code
   does, without their contexts *)
$essayPackages = {};
essayPackages[preludes_List] := Select[
    DeleteDuplicates[Cases[preludes[[All, All, 2]], HoldPattern[Needs[c_String, ___]] :> c, Infinity]],
    Function[c, Block[{$ContextPath = {"System`"}, $Context = $essayContext}, Quiet[Needs[c]]]; Names[c <> "*"] =!= {}]
];
essayContextPath[] := Join[Reverse[$essayPackages], {"System`", $essayContext}];

(* the top expressions of a cell, each {boxes, held expression, the names it defines, the names it uses} *)
essayStatements[Cell[BoxData[b_], ___]] := Catenate[essayStatement /@ essayLines[b]];
essayStatements[_] := {};

(* the same of a helper, of which only the expressions are needed: read as text where it is text, since
   boxes written inside its strings do not survive another parse as boxes *)
essayDefinitions[cell : Cell[BoxData[b_], ___]] := With[{code = essayCode[If[ListQ[b], RowBox[b], b]]},
    If[ StringQ[code],
        Replace[essayHeld[code, InputForm], {$Failed -> {$Failed}, held_ :> ({None, #, essayDefines[#], essayNames[#]} & /@ essaySplit[held])}],
        essayStatements[cell]
    ]
];
essayDefinitions[_] := {};

(* the expressions of a cell's boxes, one after another. Code of several lines may be one row, which
   the kernel would read as a product: code that is only text is parsed again, as the front end parses
   what is typed, and a row with other boxes in it is split where its lines end *)
essayLines[b_List] := DeleteCases[Flatten[b], _String?essayBlankQ];
essayLines[b : RowBox[row_List]] /; ! FreeQ[b, _String?(StringMatchQ[#, "\n" ..] &)] := With[{code = essayCode[b]},
    Replace[If[StringQ[code], essayTextLines[code], None], None :> essayRows[b]]
];
essayLines[b_] := {b};

(* the lines of code that is only text: its top expressions, each parsed as the front end parses what
   is typed, and the comments between them, which that parse leaves out. A comment after the end of an
   expression stays on its line; one inside an expression is left out *)
essayTextLines[code_String] := Module[{tree, parts},
    Quiet[Needs["CodeParser`"]];
    tree = Quiet[CodeParser`CodeConcreteParse[code, "SourceConvention" -> "SourceCharacterIndex"]];
    If[ ! MatchQ[tree, _[_, _List, ___]] || ! FreeQ[tree, _CodeParser`ErrorNode | _CodeParser`SyntaxErrorNode | _CodeParser`GroupMissingCloserNode | _CodeParser`UnterminatedGroupNode],
        Return[None]
    ];
    parts = essayTextPart[code, #] & /@ DeleteCases[tree[[2]], CodeParser`LeafNode[_, _String?essayBlankQ, ___]];
    If[MemberQ[parts, None] || parts === {}, None, Catenate[parts]]
];
essayTextPart[_, CodeParser`LeafNode[Token`Comment, c_String, ___]] := {essayComment[c]};
essayTextPart[code_, node_] := Module[{ends, trailing, boxes},
    ends = Cases[node, CodeParser`LeafNode[t_, s_String, a_Association] /; t =!= Token`Comment && ! StringMatchQ[s, WhitespaceCharacter ... | ";"] :> a[CodeParser`Source][[2]], Infinity];
    trailing = Cases[node, CodeParser`LeafNode[Token`Comment, c_String, a_Association] /; a[CodeParser`Source][[1]] > Max[ends] :> c, Infinity];
    boxes = Replace[
        Quiet[UsingFrontEnd[FrontEndExecute[FrontEnd`UndocumentedTestFEParserPacket[StringTake[code, Last[node][CodeParser`Source]], True]]]],
        {{BoxData[parsed_], ___} :> DeleteCases[Flatten[{parsed}], _String?essayBlankQ], _ -> {}}
    ];
    Which[
        boxes === {}, None,
        trailing === {}, boxes,
        True, Append[Most[boxes], RowBox[Join[{Last[boxes]}, Catenate[{" ", essayComment[#]} & /@ trailing]]]]
    ]
];
essayComment[c_String] := RowBox[{"(*", " ", StringTrim[StringTake[c, {3, -3}]], " ", "*)"}];

(* the names of code in the comments of lines: code left in a comment, such as a long computation of
   the data a picture is given, runs once its comment marks are taken away, so the definitions it uses
   are copied too. A comment is taken for code when it parses and has a bracket, an equals sign, an @ or
   an arrow, which words seldom have *)
essayCommentNames[lines_List] := Union @@ Cases[lines, c : RowBox[{"(*", ___, "*)"}] :> With[{text = essayCode[c]},
    If[ StringQ[text] && StringContainsQ[text, "[" | "=" | "@" | "->"],
        Replace[essayHeld[StringTake[text, {3, -3}], InputForm], {held_HoldComplete :> essayNames[held], _ -> {}}],
        {}
    ]
], {0, Infinity}];
(* a row of lines has one box between its line ends, where an expression that goes on over a line has
   several; after a comment the lines that follow are such a row inside the first *)
essayRows[b : RowBox[row_List]] := With[{lines = DeleteCases[SplitBy[row, essayLineEndQ], {_?essayLineEndQ, ___}]},
    If[ MemberQ[row, _?essayLineEndQ] && AllTrue[lines, Length[#] === 1 &],
        DeleteCases[Catenate[essayRows @@@ lines], _String?essayBlankQ],
        {b}
    ]
];
essayRows[b_] := {b};
essayLineEndQ[b_] := StringQ[b] && StringMatchQ[b, "\n" ..];
essayBlankQ[s_String] := StringMatchQ[s, WhitespaceCharacter ...];
essayStatement[b_] := With[{held = essayHeld[b]},
    If[held === $Failed, {$Failed}, {b, #, essayDefines[#], essayNames[#]} & /@ essaySplit[held]]
];
essayHeld[b_, form_ : StandardForm] := Block[{$Context = $essayContext, $ContextPath = essayContextPath[]},
    Replace[Quiet[ToExpression[b, form, HoldComplete]], Except[_HoldComplete] -> $Failed]
];
(* the statements of a line, without the empty ones that comments and closing semicolons leave *)
essaySplit[held_HoldComplete] := DeleteCases[
    Replace[
        List @@ (HoldComplete /@ held),
        {HoldComplete[Verbatim[CompoundExpression][a___]] :> Sequence @@ List @@ (HoldComplete /@ HoldComplete[a]), h_ :> h},
        {1}
    ],
    HoldComplete[Null] | HoldComplete[]
];
(* the names in an expression that are the essay's own, and those of the packages, in full *)
essayNames[held_] := Union[Cases[held, s_Symbol :> With[{context = Context[Unevaluated[s]]},
    Which[context === $essayContext, SymbolName[Unevaluated[s]], MemberQ[$essayPackages, context], context <> SymbolName[Unevaluated[s]], True, Nothing]
], {0, Infinity}, Heads -> True]];

essayDefines[HoldComplete[(Set | SetDelayed | UpSet | UpSetDelayed)[l_, _]]] := essayDefined[HoldComplete[l]];
essayDefines[HoldComplete[(TagSet | TagSetDelayed | SetAttributes | ClearAttributes | SetOptions)[f_, ___]]] := essayDefined[HoldComplete[f]];
essayDefines[_] := {};
essayDefined[HoldComplete[f_Symbol]] := If[Context[Unevaluated[f]] === $essayContext, {SymbolName[Unevaluated[f]]}, {}];
essayDefined[HoldComplete[Verbatim[Condition][l_, _]]] := essayDefined[HoldComplete[l]];
essayDefined[HoldComplete[l_List]] := Union @@ (essayDefined /@ List @@ (HoldComplete /@ HoldComplete @@ HoldComplete[l][[{1}, All]]));
essayDefined[HoldComplete[(Options | Attributes | Default | Format | MessageName | Part)[f_, ___]]] := essayDefined[HoldComplete[f]];
essayDefined[HoldComplete[h_[___]]] := essayDefined[HoldComplete[h]];
essayDefined[_] := {};

(* the statements a picture's code needs, in their order: those that define a name it uses, directly
   or through another, and with them the helpers that define nothing, such as SeedRandom[1] *)
essayNeeded[names_List, statements_List] := Module[{uses = names, more},
    While[(more = Union[uses, Sequence @@ Cases[statements, {_, _, d_, u_} /; IntersectingQ[d, uses] :> u]]) =!= uses, uses = more];
    Select[statements, IntersectingQ[#[[3]], uses] || #[[3]] === {} &]
];

(* a prelude that loads a package goes with the code that uses a symbol of it; any other, and one
   whose package is not here to ask, goes with every picture *)
essayPreludeQ[prelude_List, names_List] := With[{contexts = Union[Cases[prelude[[All, 2]], HoldPattern[Needs[c_String, ___]] :> c, Infinity]]},
    ! SubsetQ[$essayPackages, contexts] || contexts === {} || AnyTrue[contexts, Function[c, AnyTrue[names, StringStartsQ[c]]]]
];

(* an expression shown as an icon with a name; what it stands for stays unevaluated *)
essayIcon[HoldComplete[e_], name_String] := Replace[
    ToBoxes[IconizedObject[0, name]],
    InterpretationBox[b_, _, o___] :> With[{shown = b /. {
            TagBox["Integer", "IconizedItem"] -> TagBox[Replace[HoldComplete[e], {HoldComplete[h_Symbol[___]] :> SymbolName[Unevaluated[h]], _ :> "Expression"}], "IconizedItem"],
            TagBox["16", "IconizedItem"] -> TagBox[ToString[ByteCount[Unevaluated[e]]], "IconizedItem"]
        }}, InterpretationBox[shown, e, o]]
];
(* what a prelude installs, as an icon named after it *)
essayIconized[b_] := b /. RowBox[{"PacletInstall", "[", arg_, "]"}] :> RowBox[{"PacletInstall", "[", Replace[arg, {
    RowBox[{x_, ",", rest___}] :> RowBox[{essayInstallIcon[x], ",", rest}],
    x_ :> essayInstallIcon[x]
}], "]"}];
essayInstallIcon[x_InterpretationBox] := x;
essayInstallIcon[x_] := With[{held = essayHeld[x]},
    With[{name = FirstCase[held, s_String :> Last[StringSplit[s, "/"], s], None, Infinity]}, If[StringQ[name], essayIcon[held, name], x]]
];

(* the copied cells: one with the preludes, then one with the definitions and the code of the picture. A notebook reads
   all of a cell, icons included, before it evaluates its first line, so a package has to be loaded in a cell before *)
essayClipboard[code_List, input_Cell, preludes_List, statements_List] := Module[{names, needed, cells, own = essayLines[First[First[input]]]},
    names = Union[Union @@ code[[All, 4]], essayCommentNames[own]];
    needed = essayNeeded[names, statements];
    names = Union[names, Sequence @@ needed[[All, 4]]];
    cells = Cell[BoxData[Riffle[#, "\n"]], "Input"] & /@ DeleteCases[{
        Catenate[(essayIconized /@ DeleteDuplicates[#[[All, 1]]]) & /@ Select[preludes, essayPreludeQ[#, names] &]],
        Join[
            If[ needed === {}, {},
                {RowBox[{essayIcon[Replace[Flatten[HoldComplete @@ needed[[All, 2]], 1, HoldComplete], HoldComplete[d___] :> HoldComplete[CompoundExpression[d, Null]]], "definitions"], ";"}]}
            ],
            own
        ]
    }, {}];
    Block[{$Context = $essayContext, $ContextPath = essayContextPath[]},
        essayCellText[Replace[cells, {{cell_} :> cell, _ :> Cell[CellGroupData[cells, Open]]}]]
    ]
];

(* cells as text to paste. The expressions in icons are written without operators: a front end reads some of them
   otherwise than the kernel writes them, such as f @@ g @@@ l and x:a | b:c *)
essayCellText[cell_] := Module[{texts = <||>, text, write},
    write[args__] := StringTake[ToString[args, CharacterEncoding -> "ASCII", PageWidth -> Infinity], {14, -2}];
    text = write[
        HoldComplete[#] &[cell] /. InterpretationBox[b_, e_, o___] :> With[{name = "essayIcon" <> ToString[Length[texts]] <> "$"},
            texts["\"" <> name <> "\""] = write[FullForm[HoldComplete[e]]]; InterpretationBox[b, name, o] /; True],
        InputForm
    ];
    StringReplace[text, Normal[texts]]
];

(* the figures' copied texts, by the place of their block; earlier pictures' definitions count as helpers *)
essayCodes[blocks_List] := Block[{$essayPackages = {}, $essayContext = "BlogEssayCode" <> StringDelete[CreateUUID[], "-"] <> "`"},
    WithCleanup[essayReadCodes[blocks], Quiet[Remove[Evaluate[$essayContext <> "*"]]]]
];
essayReadCodes[blocks_List] := Module[{preludes, statements = {}, codes = <||>, read},
    (* code that does not parse is named: a picture whose copied code lacks it would not evaluate *)
    read[f_, cell_, name_] := With[{found = f[cell]},
        If[MemberQ[found, $Failed], Message[BuildBlogEssay::helper, name]]; DeleteCases[found, $Failed]];
    preludes = read[essayStatements, #["Cell"], "prelude"] & /@ Select[blocks, #["Type"] === "Prelude" &];
    $essayPackages = essayPackages[preludes];
    MapIndexed[
        Switch[#1["Type"],
            "Helper", statements = Join[statements, read[essayDefinitions, #1["Cell"], Lookup[#1["Tag"], "Name", "helper"]]],
            "Figure", With[{code = essayStatements[#1["Input"]]},
                If[ code === {} || MemberQ[code, $Failed],
                    Message[BuildBlogEssay::parse, Lookup[#1["Tag"], "Name", First[#2]]],
                    codes[First[#2]] = essayClipboard[code, #1["Input"], preludes, statements];
                    statements = Join[statements, Select[code, #[[3]] =!= {} &]]
                ]]
        ] &,
        blocks
    ];
    codes
];

(* ==================== the page ==================== *)

(* one anchor for each heading: numbered where it is taken, by another heading or by the page itself *)
essayAnchors[slugs_List] := Module[{used = {"top", "tip"}},
    Function[slug, Module[{base = Replace[slug, "" -> "section"], id, n = 1},
        id = base;
        While[MemberQ[used, id], id = base <> "-" <> ToString[++n]];
        AppendTo[used, id];
        id
    ]] /@ slugs
];
essaySlug[s_String] := StringTrim[StringReplace[ToLowerCase[RemoveDiacritics[s]], RegularExpression["[^a-z0-9]+"] -> "-"], "-"];

essayParagraph[tag_String, block_] := XMLElement[tag, {}, Flatten[{essayText[First[block["Cell"]]]}]];

essayTable[Cell[BoxData[GridBox[rows_List, ___]], ___]] := With[
    {header = Length[rows] > 1 && AllTrue[First[rows], ! FreeQ[#, FontWeight -> ("Bold" | Bold)] &],
     entry = Function[{tag, x}, XMLElement[tag, {}, Flatten[{essayText[Replace[x, Cell[c_, ___] :> c]]}]]]},
    XMLElement["div", {"class" -> "table"}, {XMLElement["table", {}, Join[
        If[header, {XMLElement["thead", {}, {XMLElement["tr", {}, entry["th", #] & /@ First[rows]]}]}, {}],
        {XMLElement["tbody", {}, XMLElement["tr", {}, Function[x, entry["td", x]] /@ #] & /@ If[header, Rest[rows], rows]]}
    ]]}]
];

(* items in a row as one list, nested by their level *)
essayLevel[style_String] := Which[StringStartsQ[style, "Subsub"], 3, StringStartsQ[style, "Sub"], 2, True, 1];
essayList[items_List] := With[{level = Min[essayLevel[#["Style"]] & /@ items]},
    XMLElement[If[StringContainsQ[First[items]["Style"], "Numbered"], "ol", "ul"], {},
        Map[
            Function[group, XMLElement["li", {}, Join[Flatten[{essayText[First[First[group]["Cell"]]]}], If[Length[group] > 1, {essayList[Rest[group]]}, {}]]]],
            Split[items, essayLevel[#2["Style"]] > level &]
        ]
    ]
];

essayHTML[{i_Integer, block_}, codes_, anchors_] := Switch[block["Type"],
    "Figure", essayFigure[block, Lookup[codes, i, None]],
    "Picture", essayFigure[<|"Tag" -> block["Tag"], "Outputs" -> {block["Cell"]}|>, None],
    "Heading", XMLElement[$essayHeadings[block["Style"]], {"id" -> anchors[i]}, Flatten[{essayText[First[block["Cell"]]]}]],
    "Text" | "Formula", essayParagraph["p", block],
    "Subtitle", XMLElement["p", {"class" -> "subtitle"}, Flatten[{essayText[First[block["Cell"]]]}]],
    "Quote", XMLElement["blockquote", {}, {essayParagraph["p", block]}],
    "Table", essayTable[block["Cell"]],
    "Program", essayProgram[block["Cell"]],
    _, Nothing
];

essayPage[nb : Notebook[cells_List, ___], robots_] := Module[{meta = essayTag[nb], blocks = essayBlocks[cells], codes, body, first, anchors, headings, cellOf, title, body2},
    cellOf[type_] := FirstCase[blocks, b_ /; b["Type"] === type :> Flatten[{essayText[First[b["Cell"]]]}], None];
    codes = essayCodes[blocks];
    title = Replace[cellOf["Title"], {None :> Lookup[meta, "Title", "Untitled"], x_ :> essayPlain[x]}];
    body = Select[Transpose[{Range[Length[blocks]], blocks}], ! MemberQ[{"Title", "Date", "Author", "Notice", "Helper", "Prelude"}, #[[2]]["Type"]] &];
    headings = Select[body, #[[2]]["Type"] === "Heading" &];
    anchors = AssociationThread[headings[[All, 1]], essayAnchors[essaySlug[essayPlain[essayText[First[#[[2]]["Cell"]]] // List]] & /@ headings]];
    first = If[body =!= {} && body[[1, 2]]["Type"] === "Figure" && body[[1, 2]]["Tag"]["Role"] === "Hero", 1, 0];
    body2 = Join @@ (If[#[[1, 2]]["Type"] === "Item", {essayList[#[[All, 2]]]}, essayHTML[#, codes, anchors] & /@ #] & /@
        Split[body, #1[[2]]["Type"] === "Item" && #2[[2]]["Type"] === "Item" &]);
    fillTemplate[readAsset["essay.html"], <|
        "title" -> esc[title],
        "description" -> esc[Lookup[meta, "Description", ""]],
        "robots" -> If[StringQ[robots], "<meta name=\"robots\" content=\"" <> esc[robots] <> "\">", ""],
        "css" -> readAsset["essay.css"],
        "js" -> readAsset["essay.js"],
        "contents" -> xmlToHTML[Function[h, XMLElement["li", {}, {XMLElement["a", {"href" -> "#" <> anchors[h[[1]]]}, Flatten[{essayText[First[h[[2]]["Cell"]]]}]]}]] /@
            Select[headings, $essayHeadings[#[[2]]["Style"]] === "h2" &]],
        "notice" -> Replace[cellOf["Notice"], {None -> "", x_ :> xmlToHTML[XMLElement["div", {"class" -> "notice"}, x]]}],
        "date" -> Replace[cellOf["Date"], {None -> "", x_ :> xmlToHTML[XMLElement["time", {}, x]]}],
        "author" -> Replace[cellOf["Author"], {None -> "", x_ :> xmlToHTML[XMLElement["p", {"class" -> "author"}, x]]}],
        "hero" -> xmlToHTML[Take[body2, first]],
        "stripe" -> If[Length[codes] > 0 && StringQ[meta["Stripe"]], xmlToHTML[XMLElement["div", {"class" -> "stripe"}, {essayQuotes[meta["Stripe"]]}]], ""],
        "body" -> xmlToHTML[Drop[body2, first]]
    |>]
];
