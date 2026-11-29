(* A published site's catalog with several symbol families, singletons, and a keyword-only match. *)
Get[FileNameJoin[{Directory[], "Kernel", "PacletPage.wl"}]];
names = Join[{
    "AbelianGroupQ", "AbelTransform", "AbsoluteValue", "AbstractCategory", "AbstractGroup", "AbundantQ",
    "AdaptedProcessQ", "AdditiveEnergy", "AdeleQ", "AdeleRing", "AdjointOperator", "AdjointRepresentation",
    "AstronomicalObservationCatalogue", "CauchyIntegral", "CauchySequence", "ApollonianGasket", "ApolloniusCircles",
    "ApproximateIdentity", "ApproximateIntermediateValue", "ApproximateSupremum", "AzureTail", "$Version"
}, Table["C" <> FromCharacterCode[16^^4e00 + i] <> "Value", {i, 0, 47}],
    Table["AbstractSymbol" <> IntegerString[i], {i, 26}], Table["Algebra" <> IntegerString[i], {i, 70}]];
pages = AssociationMap[Function[id, With[{name = StringDrop[id, 4]}, <|
    "Kind" -> "ref", "Name" -> name, "Title" -> name, "Keywords" -> If[name === "$Version", {"package setting"}, {}],
    "Guides" -> {}, "HTML" -> "./" <> id <> ".html", "Notebook" -> "./" <> id <> ".nb"|>]], "ref/" <> # & /@ names];
pages = Append[pages, "guide/Home" -> <|"Kind" -> "guide", "Name" -> "Home", "Title" -> "Index guide",
    "Keywords" -> {}, "Guides" -> {}, "HTML" -> "./guide/Home.html", "Notebook" -> "./guide/Home.nb"|>];
catalog = <|"Name" -> "Test/Index", "Kind" -> "Local", "Title" -> "Index", "RootGuide" -> "guide/Home",
    "Resource" -> "./home.html", "DocBase" -> "./", "Pages" -> pages|>;
files = PacletPageFiles[catalog, "SiteURL" -> "https://pacletpage.test/", "FeedbackURL" -> "/feedback/Form",
    "FeedbackThanks" -> "Our team received your report.", "FeedbackEmail" -> "docs@example.org"];
WriteString["stdout", ExportString[files, "RawJSON"]];
