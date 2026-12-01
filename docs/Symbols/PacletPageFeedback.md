---
Template: Symbol
Name: PacletPageFeedback
Context: WolframInstitute`PacletPage`
Paclet: WolframInstitute/PacletPage
URI: WolframInstitute/PacletPage/ref/PacletPageFeedback
Keywords: [feedback, Databin, triage]
SeeAlso: [SubmitPacletPageFeedback, SetPacletPageFeedbackStatus, DeployPacletPageFeedback]
RelatedGuides: [PacletPage]
RelatedTutorials: [PublishingADocumentationSite]
---

## Usage

<code>[PacletPageFeedback]()[*name*]</code> returns a [Dataset]() of feedback for site *name*, with the most recent entries first.

## Details & Options

- `PacletPageFeedback` reads the site's Databin, which only the publishing account can read; the rest of the team reads the same entries on the site's `All` page.
- Readers submit entries through the site's Feedback panel or programmatically with `SubmitPacletPageFeedback`.
- Each entry has the fields the form collects, `"Feedback"`, `"Where"`, `"Expected"`, `"Email"` and `"Attachments"`, the page's `"Page"`, `"Title"`, `"Link"`, `"View"` and `"Notebook"`, its `"ID"` and `"Submitted"` time, and its `"Status"` and `"Note"`.
- An entry no status names is `"open"`.

## Basic Examples

Read the current site's feedback as its publishing account:

```wl
#| eval: false
feedback = PacletPageFeedback["MyDocs"]
```

Select the open entries and display the report, page and submission date:

```wl
#| eval: false
feedback[Select[#Status === "open" &], {"Feedback", "Page", "Submitted"}]
```

---

Count feedback entries by status:

```wl
#| eval: false
PacletPageFeedback["MyDocs"][Counts, "Status"]
```
