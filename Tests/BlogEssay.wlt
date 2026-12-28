(* :Title: BlogEssay.wlt - tests of BuildBlogEssay *)
(* :Context: WolframInstitute`PacletPage` *)
(* :Summary:
    Offline tests on a fixture notebook. They need a front end, which draws the pictures.
    Run via run-tests.wls.
*)

(* a package that is loaded, for a prelude *)
BeginPackage["BlogEssayTestPackage`"]
tripled = 3 # &
EndPackage[]
$ContextPath = DeleteCases[$ContextPath, "BlogEssayTestPackage`"];

Begin["WolframInstitute`PacletPage`Private`"]


(* === blog essays === *)

(* an essay as MarkdownToNotebook's template BlogEssay makes it: figures, helpers and a prelude by
   the roles in the cells' TaggingRules. Its pictures are strings, which need no plotting. *)
essayRole[role_, rest___Rule] := TaggingRules -> <|"BlogEssay" -> <|"Role" -> role, rest|>|>;
essayInput[boxes_, options___] := Cell[BoxData[boxes], "Input", options];
essayOutput[text_String] := Cell[BoxData["\"" <> text <> "\""], "Output"];
essayCall[f_String, x_] := RowBox[{f, "[", x, "]"}];
essayDefinition[f_String, body_] := RowBox[{RowBox[{essayCall[f, "x_"], ":=", body}], ";"}];

fixtureEssay = Notebook[{
    Cell["A notice.", "Notice"], Cell["Is It \"Simple\"?", "Title"], Cell["January 1, 2026", "Date"],
    essayInput[RowBox[{RowBox[{essayCall["PacletInstall", "\"Pub/Absent\""], ";"}], "\n", RowBox[{essayCall["Needs", "\"PubAbsent`\""], ";"}]}], essayRole["Prelude"]],
    essayInput[RowBox[{RowBox[{essayCall["Needs", "\"BlogEssayTestPackage`\""], ";"}]}], essayRole["Prelude"]],
    essayInput[RowBox[{
        RowBox[{"(*", " ", "helpers", " ", "*)"}], "\n", essayDefinition["double", RowBox[{"2", " ", "x"}]], "\n",
        essayDefinition["fourfold", essayCall["double", essayCall["double", "x"]]], "\n", essayDefinition["unused", "x"]
    }], InitializationCell -> True, essayRole["Helper"]],
    Cell[CellGroupData[{essayInput[essayCall["Range", "3"], essayRole["Hero", "Alt" -> "three \"numbers\""]], essayOutput["hero"]}, {2}]],
    Cell[CellGroupData[{
        Cell["First Part", "Section"],
        Cell[TextData[{"It's ", StyleBox["so", FontSlant -> "Italic"], ", see ", ButtonBox["this", BaseStyle -> "Hyperlink", ButtonData -> {URL["https://r.example/?a&b"], None}],
            " and ", Cell[BoxData[SqrtBox["n"]], "InlineFormula"], "."}], "Text"],
        Cell[CellGroupData[{essayInput[essayCall["fourfold", "5"], essayRole["Figure", "Name" -> "Four Times"]], essayOutput["four"]}, {2}]],
        Cell[CellGroupData[{essayInput[essayCall["tripled", "x"], essayRole["Figure"]], essayOutput["days"]}, Open]],
        Cell["one", "Item"], Cell["inner", "Subitem"], Cell["two", "Item"],
        Cell["A <quote>.", "Text", CellFrame -> {{3, 0}, {0, 0}}],
        Cell[BoxData[GridBox[{{Cell[TextData[StyleBox["A", FontWeight -> "Bold"]], "TableText"]}, {Cell["b", "TableText"]}}]], "Text"],
        essayInput[essayCall["Quit", ""], essayRole["Code"]]
    }, Open]],
    Cell["First Part", "Section"]
}, TaggingRules -> <|"BlogEssay" -> <|"Title" -> "Is It Simple?", "Description" -> "A & B", "Stripe" -> "Click any diagram."|>|>];

essayHTMLText = BuildBlogEssay[fixtureEssay, "HTML"];
essayCopied = StringReplace[
    StringCases[essayHTMLText, "data-code=\"" ~~ code : Except["\""] .. ~~ "\"" :> code],
    {"&quot;" -> "\"", "&lt;" -> "<", "&gt;" -> ">", "&amp;" -> "&", "&#39;" -> "'"}
];

(* the lines of each copied cell, unevaluated *)
essayCopiedCells[text_String] := Cases[ToExpression[text, InputForm, Hold], Cell[BoxData[b_List], "Input"] :> DeleteCases[b, "\n"], Infinity];

VerificationTest[
    {StringQ[essayHTMLText], Max[ToCharacterCode[essayHTMLText]] < 128, StringCount[essayHTMLText, "<img "], StringFreeQ[essayHTMLText, "src=\"http" | "<link"]},
    {True, True, 3, True},
    TestID -> "BlogEssay: the page is one ASCII file with its pictures inside"
]

VerificationTest[
    Pause[1.1]; {BuildBlogEssay[fixtureEssay, "HTML"] === essayHTMLText,
        ImageQ[ImportByteArray[BaseDecode[First[StringCases[essayHTMLText, "base64," ~~ data : Except["\""] .. :> data]]], "PNG"]]},
    {True, True},
    TestID -> "BlogEssay: the same source gives the same page"
]

VerificationTest[
    StringContainsQ[essayHTMLText, #] & /@ {
        "<title>Is It &#8220;Simple&#8221;?</title>", "content=\"A &amp; B\"", "<div class=\"notice\">A notice.</div>",
        "<p>It&#8217;s <em>so</em>, see <a href=\"https://r.example/?a&amp;b\">this</a> and <math><msqrt><mi>n</mi></msqrt></math>.</p>",
        "<ul><li>one<ul><li>inner</li></ul></li><li>two</li></ul>", "<blockquote><p>A &lt;quote&gt;.</p></blockquote>",
        "<thead><tr><th>", "alt=\"three &quot;numbers&quot;\"", "<pre><code>Quit[]</code></pre>"
    },
    ConstantArray[True, 9],
    TestID -> "BlogEssay: text, lists, quotes, tables and formulas become HTML"
]

VerificationTest[
    {StringCases[essayHTMLText, "<h2 id=\"" ~~ id : Except["\""] .. :> id], StringCount[essayHTMLText, "href=\"#first-part"],
        First @ First @ StringPosition[essayHTMLText, "class=\"figure hero\""] < First @ First @ StringPosition[essayHTMLText, "class=\"stripe\""]},
    {{"first-part", "first-part-2"}, 2, True},
    TestID -> "BlogEssay: every section has an anchor of its own in the contents, and the stripe follows the hero"
]

VerificationTest[
    {Length[essayCopied], StringCount[essayHTMLText, "<pre><code>tripled[x]"], StringFreeQ[essayHTMLText, "<code>fourfold"]},
    {3, 1, True},
    TestID -> "BlogEssay: only a group that is open shows its code"
]

VerificationTest[
    Function[code, StringContainsQ[code, #] & /@ {"PubAbsent", "BlogEssayTestPackage`\\", "double[Pattern[x, Blank[]]]", "fourfold[Pattern[x, Blank[]]]", "unused"}] /@ essayCopied,
    {{True, False, False, False, False}, {True, False, True, True, False}, {True, True, False, False, False}},
    TestID -> "BlogEssay: copied code has the definitions it uses, and the packages it uses or that are not here to ask"
]

VerificationTest[
    Block[{$Context = "EssayTest`", $ContextPath = {"System`", "EssayTest`"}},
        With[{cells = essayCopiedCells[essayCopied[[2]]]},
            {StringStartsQ[essayCopied[[2]], "Cell[CellGroupData[{Cell["], Length /@ cells, Last[ToExpression[#, StandardForm] & /@ Last[cells]]}
        ]
    ],
    {True, {2, 2}, 20},
    TestID -> "BlogEssay: a click copies a cell that loads the packages and a cell with the definitions and the picture's code, which evaluates to its result"
]

VerificationTest[
    With[{copied = StringReplace[
            First @ StringCases[
                BuildBlogEssay[Notebook[{
                    essayInput[RowBox[{RowBox[{essayCall["Needs", "\"BlogEssayTestPackage`\""], ";"}]}], essayRole["Prelude"]],
                    essayInput[essayDefinition["ninefold", essayCall["tripled", essayCall["tripled", "x"]]], InitializationCell -> True, essayRole["Helper"]],
                    Cell[CellGroupData[{essayInput[essayCall["ninefold", "2"], essayRole["Figure"]], essayOutput["eighteen"]}, Open]]
                }], "HTML"],
                "data-code=\"" ~~ code : Except["\""] .. ~~ "\"" :> code
            ],
            {"&quot;" -> "\"", "&lt;" -> "<", "&gt;" -> ">", "&amp;" -> "&", "&#39;" -> "'"}
        ]},
        {
            StringContainsQ[copied, "tripled[tripled[x]]"], StringFreeQ[copied, "BlogEssayTestPackage`tripled"],
            (* no code in a string: the definition is an expression, which a notebook reads after the cell before it has loaded the package *)
            StringFreeQ[copied, "ToExpression"],
            Block[{$Context = "EssayTestShort`", $ContextPath = {"BlogEssayTestPackage`", "System`", "EssayTestShort`"}},
                Last[ToExpression[#, StandardForm] & /@ Last[essayCopiedCells[copied]]]
            ],
            Names["EssayTestShort`tripled"]
        }
    ],
    {True, True, True, 18, {}},
    TestID -> "BlogEssay: copied definitions name a package's symbols as the code does, without their context, in a cell after the one that loads the package"
]

VerificationTest[
    With[{held = HoldComplete[f[x_, flag : (True | False) : False] := {Join @@ g @@@ x, "a\"b \[Alpha]", 1.5, -x/2, #1 &}]},
        With[{text = Replace[held, HoldComplete[e_] :> essayCellText[Cell[BoxData[{RowBox[{InterpretationBox["icon", e, Selectable -> False], ";"}]}], "Input"]]]},
            {StringFreeQ[text, "@" | "|" | ":" | "essayIcon"], Cases[ToExpression[text, InputForm, Hold], InterpretationBox[_, e_, _] :> HoldComplete[e], Infinity] === {held}}
        ]
    ],
    {True, True},
    TestID -> "BlogEssay: the expression in an icon is written without operators, which a front end may read otherwise than the kernel"
]

VerificationTest[
    BuildBlogEssay[ReplaceAll[fixtureEssay, essayDefinition["unused", "x"] -> RowBox[{"unused", "[", "["}]], "HTML"] // StringQ,
    True,
    {BuildBlogEssay::helper},
    TestID -> "BlogEssay: a helper that does not parse is reported"
]

VerificationTest[
    With[{comment = RowBox[{"(*", " ", "why", " ", "*)"}], sum = RowBox[{"1", "+", "\n", "2"}], line = RowBox[{"a", "=", GridBox[{{"1"}}]}]},
        {
            essayStatements[Cell[BoxData[RowBox[{comment, "\n", RowBox[{RowBox[{"a", "=", "7"}], "\n", RowBox[{comment, "\n", RowBox[{"8", "\n", "11"}]}]}]}]], "Input"]][[All, 2]],
            essayLines[RowBox[{comment, "\n", RowBox[{line, "\n", "11"}]}]],
            essayLines[RowBox[{line, "\n", sum}]],
            essayDefinitions[Cell[BoxData[RowBox[{comment, "\n", RowBox[{"7", "\n", "11"}]}]], "Input"]][[All, 2]]
        } /. comment -> "comment"
    ],
    {{HoldComplete[BlogEssayCode`a = 7], HoldComplete[8], HoldComplete[11]}, {"comment", RowBox[{"a", "=", GridBox[{{"1"}}]}], "11"}, {RowBox[{"a", "=", GridBox[{{"1"}}]}], RowBox[{"1", "+", "\n", "2"}]}, {HoldComplete[7], HoldComplete[11]}},
    TestID -> "BlogEssay: the lines of a cell are read one by one, also after a comment"
]

(* code of text only, as MarkdownToNotebook makes it, with code in a comment before it and a note after a line *)
VerificationTest[
    With[{copied = StringReplace[
            First @ StringCases[
                BuildBlogEssay[Notebook[{
                    essayInput[RowBox[{essayDefinition["halve", RowBox[{"x", "/", "2"}]], "\n", essayDefinition["unseen", "x"]}], InitializationCell -> True, essayRole["Helper"]],
                    Cell[CellGroupData[{essayInput[RowBox[{
                        RowBox[{"(*", " ", RowBox[{"a", " ", "slow", " ", "way"}], " ", "*)"}], "\n",
                        RowBox[{"(*", " ", RowBox[{"slow", "=", RowBox[{"halve", "@", "84"}]}], " ", "*)"}], "\n",
                        RowBox[{RowBox[{RowBox[{"slow", "=", "42"}], ";"}], " ", RowBox[{"(*", " ", RowBox[{"the", " ", "answer"}], " ", "*)"}]}], "\n",
                        RowBox[{"slow", "+", "1"}]
                    }], essayRole["Figure"]], essayOutput["forty-three"]}, Open]]
                }], "HTML"],
                "data-code=\"" ~~ code : Except["\""] .. ~~ "\"" :> code
            ],
            {"&quot;" -> "\"", "&lt;" -> "<", "&gt;" -> ">", "&amp;" -> "&", "&#39;" -> "'"}
        ]},
        {
            StringContainsQ[copied, #] & /@ {"halve[Pattern[x, Blank[]]]", "unseen", "a slow way", "the answer"},
            Block[{$Context = "EssayTestComments`", $ContextPath = {"System`", "EssayTestComments`"}},
                With[{lines = First[essayCopiedCells[copied]]},
                    {Length[lines], Last[ToExpression[#, StandardForm] & /@ lines]}
                ]
            ]
        }
    ],
    {{True, False, True, True}, {5, 43}},
    TestID -> "BlogEssay: comments in code of text stay, and code in a comment has the definitions it uses"
]

VerificationTest[
    With[{html = BuildBlogEssay[Notebook[Cell[#, "Section"] & /@ {"Top", "A", "A", "A 2", "\[CapitalPi]", "\[CapitalPi]"}], "HTML"]},
        {StringCases[html, "<h2 id=\"" ~~ Shortest[id___] ~~ "\"" :> id], StringCases[html, "<li><a href=\"#" ~~ Shortest[id___] ~~ "\"" :> id]}
    ],
    {{"top-2", "a", "a-2", "a-2-2", "section", "section-2"}, {"top", "top-2", "a", "a-2", "a-2-2", "section", "section-2"}},
    TestID -> "BlogEssay: no two parts of a page have the same anchor, and none has an empty one"
]

VerificationTest[
    BlogEssayCode`mine = 11;
    With[{before = Contexts["BlogEssayCode*"]},
        {BuildBlogEssay[fixtureEssay, "HTML"] === essayHTMLText, BlogEssayCode`mine, Catenate[Names[# <> "*"] & /@ Complement[Contexts["BlogEssayCode*"], before]]}
    ],
    {True, 11, {}},
    TestID -> "BlogEssay: reading an essay's code leaves no symbols and removes nobody else's"
]

VerificationTest[
    With[{dir = CreateDirectory[]},
        {BuildBlogEssay[Notebook[{Cell["A", "Title"]}], FileNameJoin[{dir, "missing", "page.html"}]],
            FileExistsQ[BuildBlogEssay[Notebook[{Cell["A", "Title"]}], FileNameJoin[{dir, "page.html"}]]], DeleteDirectory[dir, DeleteContents -> True]}
    ],
    {$Failed, True, Null},
    {BuildBlogEssay::write},
    TestID -> "BlogEssay: a page that cannot be written is reported"
]

(* lines that cross only a few pixels of the picture's outer rows and columns are not an empty border: what is
   left around them is the 6 pixels that the crop leaves *)
VerificationTest[
    BorderDimensions[essayPicture[ToBoxes[Graphics[{GrayLevel[0.4], AbsoluteThickness[0.6],
        Line[{{-1, 7}, {0, 10}, {1, 7}}], Line[{{-60, 0}, {-60, 7}, {60, 7}}]}, ImageSize -> 650, PlotRangePadding -> 2]]], 0],
    {{6, 6}, {6, 6}},
    TestID -> "BlogEssay: a picture keeps thin lines at its edges"
]

VerificationTest[
    BuildBlogEssay["no such file.md"],
    $Failed,
    {BuildBlogEssay::source},
    TestID -> "BlogEssay: a missing source is reported"
]

End[]
