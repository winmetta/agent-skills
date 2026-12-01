---
name: explore-feature-idea
description: "Explore a rough feature idea or proposed approach in chat by delegating web research to a subagent. Use when asked to research whether a feature is feasible or worth exploring, compare possible solutions with sources, or explain how an unfamiliar approach would work before committing to it. Give options and assumptions for the user to question, without writing a plan or implementing."
---

# Explore a feature idea

Keep the exploration in chat. The main agent owns the recommendation and discusses it with the user. Neither the main agent nor the subagent creates or edits files, writes an implementation plan, runs a prototype, or implements changes. Reading existing files for relevant context is fine.

## Research the idea

1. Identify the intended outcome and any constraints the user gave. If the idea is clear enough to research, begin with provisional assumptions. Ask for clarification first only if the missing answer would change what to look up.
2. Use the host's native subagent tool to delegate web research. Give the subagent the goal, constraints, provisional assumptions, and specific unknowns. Ask it to search the live web, open the pages it relies on, and return the findings to you through its response. Have it check existing approaches, feasibility, prerequisites, and failure cases. Prefer official docs, specifications, source code, original research, and firsthand evidence relevant to the question. Ask for direct links, what each source actually supports, conflicting evidence, and gaps. Keep private information out of public search queries. Pass on the chat-only and no-write limits explicitly.
3. Wait for the findings before recommending an option. Verify the sources behind any claim that could change the recommendation. If delegation or the child's web access is unavailable, say which step was unavailable and browse directly if you can. If neither agent can browse, state what remains unverified and treat any assessment as provisional.

## Explain and discuss

- Lead with the most promising option and why it fits the stated goal. Compare it with the strongest viable alternative, including keeping the current behavior if that is a credible option. Describe the tradeoffs that would affect the user's decision. If evidence is too thin to choose, say what would let you choose.
- Explain how the proposed option works in plain language. Define unfamiliar terms when they first matter and walk through one concrete example from input or trigger to outcome. Give enough background to make the example understandable.
- Link sources next to the claims they support. Distinguish source-backed facts, your inferences, and assumptions about the user's situation. Call out which assumption would most likely change the recommendation and what is still unknown. Evidence of technical feasibility alone does not establish user demand.
- Let the user drive follow-up questions. If an explanation does not land, answer the specific point with a simpler example and include the missing step. If the user adds or corrects an assumption, explain what changes in the comparison or recommendation. Delegate a focused follow-up search if a new factual uncertainty could change the answer. Reuse sources already checked when they cover the new question. Keep the exchange focused on the question the user asked.
