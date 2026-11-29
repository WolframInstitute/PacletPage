(* shell-fixture.wls: the shell PacletPage writes around a page in "Expression" mode, as HTML, for
   Tests/shell.test.cjs: a small paclet's notebooks, its catalog, and the shell of one symbol's page,
   the notebook replaced by a placeholder. Run from the paclet's directory. *)
$ProgressReporting = False;
Get[FileNameJoin[{Directory[], "Kernel", "PacletPage.wl"}]];
Begin["WolframInstitute`PacletPage`Private`"];
fixtureDir = CreateDirectory[];
put[path_List, nb_] := With[{file = FileNameJoin[Join[{fixtureDir, "Documentation", "English"}, path]]},
    If[! DirectoryQ[DirectoryName[file]], CreateDirectory[DirectoryName[file], CreateIntermediateDirectories -> True]];
    Export[file, nb, "NB"]];
Export[FileNameJoin[{fixtureDir, "PacletInfo.wl"}], "PacletObject[<|\"Name\" -> \"Test/Shell\", \"Version\" -> \"1.0.0\"|>]", "Text"];
link[label_, uri_] := ButtonBox[label, BaseStyle -> "Link", ButtonData -> "paclet:Test/Shell/" <> uri];
put[{"Guides", "Shell.nb"}, Notebook[{Cell["Shell Guide", "GuideTitle"],
    Cell[TextData[{link["Alpha", "ref/Alpha"], " ", link["Beta", "ref/Beta"]}], "InlineGuideFunctionListing"],
    Cell[TextData[link["Sub", "guide/Sub"]], "GuideFunctionsSection"]}]];
put[{"Guides", "Sub.nb"}, Notebook[{Cell["Sub Guide", "GuideTitle"], Cell[TextData[link["Gamma", "ref/Gamma"]], "InlineGuideFunctionListing"]}]];
Scan[put[{"ReferencePages", "Symbols", # <> ".nb"}, Notebook[{Cell[#, "ObjectName"]}, TaggingRules -> {"Metadata" -> {"title" -> #, "keywords" -> {"kw" <> #}}}]] &,
    {"Alpha", "AlphaBeta", "Beta", "Gamma"}];
put[{"Tutorials", "Steps.nb"}, Notebook[{Cell["Shell Steps", "Title"], Cell["Some text.", "Text"]}]];
catalog = PacletPageCatalog[File[fixtureDir]];
(* Indexable symbols exercise the same native controls and row order in both hosts. *)
extra = Table[With[{n = "Symbol" <> IntegerString[i, 10, 2]},
    "ref/" <> n -> Join[catalog["Pages"]["ref/Alpha"], <|"Name" -> n, "Title" -> n|>]], {i, 24}];
catalog = MapAt[Join[#, Association[extra]] &, catalog, Key["Pages"]];
pair[options___Rule] := <|
    "embedded" -> xmlToHTML[PacletPage[catalog, "ref/Alpha", "FeedbackURL" -> "https://shell.test/feedback/Form",
        options] /. _Notebook -> XMLElement["div", {"class" -> "pp-notebook"}, {"The notebook"}]],
    "site" -> PacletPageFiles[catalog, "FeedbackURL" -> "https://shell.test/feedback/Form", "SourceURL" -> "/source", options]
|>;
result = ExportString[<|"defaults" -> pair[], "configured" -> pair["Footer" -> True, "VersionLabel" -> True]|>,
    "RawJSON", "Compact" -> True];
DeleteDirectory[fixtureDir, DeleteContents -> True];
End[];
WriteString["stdout", WolframInstitute`PacletPage`Private`result];
