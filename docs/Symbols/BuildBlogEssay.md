---
Template: Symbol
Name: BuildBlogEssay
Context: WolframInstitute`PacletPage`
Paclet: WolframInstitute/PacletPage
URI: WolframInstitute/PacletPage/ref/BuildBlogEssay
Keywords: [essay, blog, HTML, markdown, notebook, pictures, copy code, computational essay]
SeeAlso: [BuildPacletPageSite, BuildPacletDocumentation]
RelatedGuides: [PacletPage]
RelatedTutorials: [PublishingADocumentationSite]
---

## Usage

<code>[BuildBlogEssay]()[*source*]</code> renders the essay in *source*, a markdown file or the notebook made from it, as an HTML page beside it, and returns the page's file.

<code>[BuildBlogEssay]()[*source*, *file*]</code> writes the page to *file*.

<code>[BuildBlogEssay]()[*source*, "HTML"]</code> gives the page as a string.

## Details & Options

- *source* can be a `.md` file with the frontmatter `Template: BlogEssay`, a `.nb` file, or a `Notebook` expression.
- The page is one file: its style, script and pictures are inside it, so it can be opened from disk, sent, or put on any web server.
- The page has a contents menu made from the sections, the title, the date, the author, a notice if the frontmatter has one, and one column of text with pictures.
- A click on a picture copies the code that makes it, as notebook cells. The first has the preludes the code needs, the second the definitions it uses, folded into one icon, and the code of the picture, so they evaluate in a new notebook. A notebook reads all of a cell before it evaluates any of it, which is why the packages are loaded in a cell of their own.
- What a code block is for is set by its options in the markdown:

| | |
|---|---|
| `#| figure: name` | a picture; `hero` is the wide one under the title |
| `#| alt: text` | the picture's description for people who do not see it |
| `#| role: helper` | definitions the pictures use, not shown |
| `#| role: prelude` | what copied code starts with, such as a `PacletInstall` and a `Needs`, not shown |
| `#| collapse: none` | show the code above the picture as well |
| `#| input: false` | show the picture without its code |
| `#| eval: false` | show the code without evaluating it |

- A prelude that loads a package is copied only with code that uses a symbol of that package. A package that is not installed where the page is made cannot be asked, and its prelude is copied with every picture.
- Definitions made in a picture's own code can be used by the pictures after it, as in a notebook.
- Comments in a picture's code are copied with it. Code in a comment, such as a long computation of the data that the picture is given, counts as code that the picture uses, so its definitions are copied too and it runs once its comment marks are taken away. A comment is taken for code when it parses and has a bracket, an equals sign, an `@` or an arrow.
- [BuildBlogEssay]() needs a front end, which draws the pictures.

| | | |
|---|---|---|
| `"Converter"` | `Automatic` | the function, file or URL of the MarkdownToNotebook that converts a markdown source |
| `"ImageResolution"` | `144` | the resolution of the pictures; the default is twice that of a screen of 72 dots per inch |
| `"Robots"` | `None` | what search engines are told, such as `"noindex"` |
| `"SmartQuotes"` | `True` | whether straight quotes in the text become curly |

## Basic Examples

Make an essay with one section and one picture, as a notebook:

```wl
essay = Notebook[{
    Cell["Doubling", "Title"],
    Cell["Powers of Two", "Section"],
    Cell["Each bar is twice as high as the one before it:", "Text"],
    Cell[CellGroupData[{
        Cell[BoxData[ToBoxes[Defer[BarChart[2^Range[5]]]]], "Input",
            TaggingRules -> <|"BlogEssay" -> <|"Role" -> "Figure", "Name" -> "powers"|>|>],
        Cell[BoxData[ToBoxes[BarChart[2^Range[5]]]], "Output"]
    }, {2}]]
}];
```

Render it as a page:

```wl
page = BuildBlogEssay[essay, FileNameJoin[{$TemporaryDirectory, "Doubling.html"}]]
```

Its text:

```wl
Import[page, "Plaintext"]
```

Remove the page:

```wl
DeleteFile[page]
```

A longer essay, with a wide picture under the title, a notice, three sections and definitions that its pictures share, makes a page that a browser shows like this:

![The top of a page made by BuildBlogEssay from a sample essay: a bar with the contents menu and the title, a notice, the title in red, the date, a wide picture, a note that a click on a diagram copies its code, and the first section with its text and a picture](Images/BlogEssay-Page.png)

The contents menu lists the sections, and a click on one goes there:

![The contents menu opened under the bar at the top, listing Top and the three sections of the essay](Images/BlogEssay-Menu.png)

On a narrow screen, such as a phone's, the column takes the whole width:

![The same page 500 points wide: the notice, the title, the wide picture and the text fill the screen](Images/BlogEssay-Narrow.png)

A pointer over a picture says that a click copies its code:

![A picture of rule 30 from a single cell, with the label Copy code to clipboard above it](Images/BlogEssay-Copy.png)

Pasted into a notebook, the copied code has the definitions the picture uses in one icon, and then the code of the picture. Where the code needs a package, a cell before it loads the package:

![An input cell with an icon labeled definitions, followed by the code that draws rule 30 with the function the definitions make](Images/BlogEssay-Cell.png)

## Scope

Render a markdown file. The page is written beside it, as `Essay.html`:

```wl
#| eval: false
BuildBlogEssay["path/to/Essay.md"]
```
