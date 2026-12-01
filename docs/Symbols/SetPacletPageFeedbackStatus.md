---
Template: Symbol
Name: SetPacletPageFeedbackStatus
Context: WolframInstitute`PacletPage`
Paclet: WolframInstitute/PacletPage
URI: WolframInstitute/PacletPage/ref/SetPacletPageFeedbackStatus
Keywords: [feedback, status, triage]
SeeAlso: [PacletPageFeedback, DeployPacletPageFeedback]
RelatedGuides: [PacletPage]
RelatedTutorials: [PublishingADocumentationSite]
---

## Usage

<code>[SetPacletPageFeedbackStatus]()[*name*, *id*, *status*]</code> records the status of feedback entry *id* for site *name*.

<code>[SetPacletPageFeedbackStatus]()[*name*, *id*, *status*, *note*]</code> records the status and a note.

<code>[SetPacletPageFeedbackStatus]()[*name*, {*update₁*, *update₂*, …}]</code> records a list of updates in one request.

## Details & Options

- `SetPacletPageFeedbackStatus` goes through the site's `SetStatus` endpoint, so any member of the team can use it from a signed-in Wolfram kernel.
- `name` is a site of the connected account, or the URL of a site in another account.
- Each Status button on the site's `All` page copies the same call, filled in with the entry's current status and note.
- The result is the status recorded, as an association.
- An update is `id -> status`, `{id, status}`, `{id, status, note}` or an entry with `"ID"`, `"Status"` and `"Note"`, such as a row of `PacletPageFeedback`, or the same keys in lowercase. All the updates are checked first, and sent in one request that stores them in one write; when one is not a status, none is stored. The result is the list of statuses recorded.

## Basic Examples

Record that a reported problem has been fixed and leave a note for the team:

```wl
#| eval: false
SetPacletPageFeedbackStatus[
    "MyDocs", "20261201-120000-abcdef12", "fixed", "Rebuilt the example with its output."
]
```

---

Mark an entry for follow-up:

```wl
#| eval: false
SetPacletPageFeedbackStatus["MyDocs", "20261201-120000-abcdef12", "follow-up"]
```

---

Apply two decisions in one request:

```wl
#| eval: false
SetPacletPageFeedbackStatus["MyDocs", {
    "20261201-120000-abcdef12" -> "fixed",
    {"20261201-121500-fedcba98", "decided", "Add a second example."}
}]
```
