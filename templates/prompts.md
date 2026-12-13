# Prompt templates

Copy one, fill in the `<...>` parts and delete lines you do not need.
`AGENTS.md` already covers how to work: state the slice, wait, build, stop,
report. Do not repeat it here.

## Slice

Use for one commit of product code.

```text
Task: <one behaviour, one line>
Context: read <at most 3 files>. Last commit: <subject>.
Requirements: <constraints this repository's AGENTS.md does not hold>
Out of scope: <what to leave alone>
Done when: <how I will check it: a command, a test or an output>
Explain: after the slice, explain <concept> in at most 10 lines, with sources.
```

The `Explain` line is optional. It lets you learn while you build, but the
explanation stays in the chat, out of the code and the docs. If you could not
review the slice without learning the area first, run a spike first.

## Spike

Use to learn something or answer a question before you build.

```text
Question: <what I want to know, one line>
Build one script in spikes/ that answers it. No shared code, no tests beyond
an assert. Then explain the answer in at most 15 lines for someone new to
<topic>, with sources. Time box: <one session, for example>. I will delete the script.
```

## Review

Use once per pull request, in a fresh session.

```text
Review the diff of <branch> against main. Do not edit files.
Goal: <one line>. Done when: <criteria>.
Report, most important first:
1. What blocks the merge: bugs, missed callers or tests, data or secret risks.
2. Code nobody asked for: abstractions, options, "for later" code, extra docs.
3. What you did not check.
End with one recommendation: merge, merge after small fixes, or rework.
```
