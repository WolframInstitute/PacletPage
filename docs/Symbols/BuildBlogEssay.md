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
- A click on a picture copies a notebook cell with the code that makes it. The cell starts with the preludes the code needs, has the definitions it uses folded into one icon, and ends with the code of the picture, so it evaluates in a new notebook.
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

## Scope

Render a markdown file. The page is written beside it, as `Essay.html`:

```wl
#| eval: false
BuildBlogEssay["path/to/Essay.md"]
```
