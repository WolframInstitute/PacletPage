#!/usr/bin/env wolframscript
(* The screenshots of the BuildBlogEssay page: the sample essay SampleEssay.txt, rendered with this
   checkout's BuildBlogEssay and opened in Chrome through a web session, one image per view, written
   next to this script.

       wolframscript -f docs/Symbols/Images/BlogEssay.wls

   The views are the top of the page, a picture with the label that a pointer over it shows, the
   contents menu opened, the page on a narrow screen, and the cell that a click on a picture copies, as
   a notebook shows it once pasted. The browser draws one pixel per point, the size a documentation
   notebook shows an image at; the cell is drawn at two, so that its icon can be read. *)

$images = DirectoryName[$InputFileName];
$repo = DirectoryName[$images, 3];
PacletDirectoryLoad[$repo];
Needs["WolframInstitute`PacletPage`"];

$dir = CreateDirectory[];
source = CopyFile[FileNameJoin[{$images, "SampleEssay.txt"}], FileNameJoin[{$dir, "Essay.md"}]];
page = BuildBlogEssay[source];
If[ ! StringQ[page] && ! MatchQ[page, File[_String]], Print["the page was not made: ", page]; Exit[1]];
page = Replace[page, File[f_] :> f];

session = StartWebSession["Chrome", Visible -> False];
js[code_String] := WebExecute[session, "JavascriptExecute" -> code];
(* the window is set by its outside; this makes the page inside it w by h *)
resize[{w_, h_}] := Module[{inner},
    WebExecute[session, "SetWindowSize" -> {w, h}];
    inner = js["return [window.innerWidth, window.innerHeight]"];
    WebExecute[session, "SetWindowSize" -> {2 w - inner[[1]], 2 h - inner[[2]]}]
];
(* crop is {{left, top}, {right, bottom}} in points from the top left of the window *)
capture[name_String, crop_ : All] := Module[{image = WebExecute[session, "CapturePage"], w, h},
    {w, h} = ImageDimensions[image];
    If[ crop =!= All, image = ImageTake[image, Clip[Round[crop[[All, 2]]], {1, h}], Clip[Round[crop[[All, 1]]], {1, w}]]];
    Export[FileNameJoin[{$images, "BlogEssay-" <> name <> ".png"}], image];
    Print[name, ": ", ImageDimensions[image]]
];

resize[{1100, 780}];
WebExecute[session, "OpenPage" -> "file://" <> page];
Pause[1];
(* the column of text and a margin on each side, which a documentation notebook shows at its size *)
column[top_, bottom_] := With[{m = js["const m = document.querySelector('main').getBoundingClientRect(); return [m.left, m.right]"]},
    {{m[[1]] - 40, top}, {m[[2]] + 40, bottom}}];
capture["Page", column[0, 780]];

(* a pointer over the picture of rule 30 from one cell, with the label it shows *)
js["document.querySelectorAll('.c2c')[2].scrollIntoView({block: 'center'})"];
Pause[0.5];
WebExecute[session, "HoverElement" -> WebExecute[session, "LocateElements" -> "CSSSelector" -> ".c2c"][[3]]];
Pause[0.5];
(* from the paragraph before the picture, over which the label shows, to the picture's bottom, across
   the column of text *)
capture["Copy", Module[{r = js["const c = document.querySelectorAll('.c2c')[2], a = c.getBoundingClientRect(), b = document.getElementById('tip').getBoundingClientRect(), f = c.closest('figure') || c.parentElement, p = f.previousElementSibling.getBoundingClientRect(), m = document.querySelector('main').getBoundingClientRect(); return [m.left, Math.min(b.top, p.top), m.right, a.bottom]"]},
    {{r[[1]] - 16, r[[2]] - 16}, {r[[3]] + 16, r[[4]] + 16}}]];

(* the contents menu, opened *)
js["window.scrollTo(0, 0)"];
WebExecute[session, "ClickElement" -> First[WebExecute[session, "LocateElements" -> "CSSSelector" -> "nav summary"]]];
Pause[0.5];
capture["Menu", column[0, 300]];
js["document.querySelector('nav details').open = false"];

(* the narrow layout, which starts below 600 points *)
resize[{500, 860}];
js["window.scrollTo(0, 0)"];
Pause[0.5];
capture["Narrow"];
DeleteObject[session];

(* what a click on that picture copies, pasted into a notebook *)
cell = ToExpression[Import[page, "XMLObject"] // Cases[#, XMLElement["button", {___, "data-code" -> c_, ___}, _] :> c, Infinity] & // Part[#, 3] &];
Export[FileNameJoin[{$images, "BlogEssay-Cell.png"}],
    Rasterize[Notebook[{cell}, WindowSize -> {640, All}, StyleDefinitions -> "Default.nb", LightDark -> "Light"], "Image", ImageResolution -> 144]];
Print["Cell: done"];
