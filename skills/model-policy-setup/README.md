# Model policy ladder

Notes for maintaining the ladder in [assets/model-policy.md](assets/model-policy.md). `/model-policy-setup` does not copy this file into `~/.claude`, so no session loads it.

Last checked: 2026-12-22 against [slopalytics, coding score vs. cost, frontier](https://slopalytics.com/?models=claude-opus-5-5,claude-sonnet-5-5,claude-opus-5-6,claude-sonnet-5-6,claude-fable-5-2,claude-haiku-5-5&hide-reasoning=none,max,xhigh&frontier=true&code=true). Drop `&code=true` for the all-tasks index.

## Values

"Code only" is on: Terminal-Bench 4.0 and FrontierCode 2.0, weighted equally. Our subagents write and check code, so the coding score decides; the all-tasks index is a cross-check for plans and copy.

| Model and effort        | Cost per task | Coding score | All tasks | Decision                                           |
| ----------------------- | ------------- | ------------ | --------- | -------------------------------------------------- |
| **Haiku 5.5 `low`**     | $0.22         | 9.9          | 17.2      | step 1, search only                                |
| Haiku 5.5 `medium`      | $0.45         | 15.7         | 22.1      | skip: Sonnet `low` costs a quarter more, scores 3× |
| Haiku 5.5 `high`        | $0.89         | 23.0         | 26.3      | skip: dearer than Sonnet `low`, half its score     |
| **Sonnet 5.6 `low`**    | $0.56         | 45.1         | 45.9      | step 2                                             |
| **Sonnet 5.6 `medium`** | $0.74         | 49.8         | 49.1      | step 3                                             |
| Sonnet 5.6 `high`       | $1.34         | 54.3         | 54.2      | skip: Opus `low` costs the same, scores 4 more     |
| **Opus 5.6 `low`**      | $1.32         | 58.5         | 58.7      | step 4, session model                              |
| Opus 5.6 `medium`       | $1.42         | 58.2         | 58.9      | step 5, review                                     |
| **Opus 5.6 `high`**     | $1.89         | 59.0         | 61.2      | step 6                                             |
| Fable 5.2 `low`         | $3.01         | 44.9         | 50.6      | skip: below Sonnet 5.6 `low` at 5× the cost        |
| Fable 5.2 `medium`      | $3.71         | 46.6         | 53.5      | skip                                               |
| Fable 5.2 `high`        | $11.17        | 53.5         | 58.1      | skip: below Opus 5.6 `low` at 8× the cost          |

Opus 5.5 and Sonnet 5.5 lie below the 5.6 models at every effort. `xhigh` and `max` are hidden in the chart and never on the ladder.

Opus `low`, `medium` and `high` lie within one point of each other on code; the chart shows no error bars, so treat them as equal there. `high` gains 2.5 on the all-tasks index. The benchmark scores single tasks; it says nothing about long orchestrated sessions, and it has no time per task for the 5.6 models yet.

Anthropic's [effort guidance](https://platform.claude.com/docs/en/build-with-claude/effort) for Opus 5.6 starts at `medium`, its default, and says to use `low` where quality holds and raise effort where the gain is worth the cost. The benchmark shows quality holds at `low` for coding, so the ladder starts there. The docs name no effort per task type for Opus, and none for code review.

## Refreshing the ladder

1. Open the link above; add new Claude models to `models=`.
2. Read cost and score of each Claude point from the chart (the points' `aria-label`s hold both).
3. Drop points that cost about as much as a stronger neighbour.
4. Update the table here and the ladder (with its month) in the rule; set "Last checked" to today.
5. Commit. Everyone then runs `bunx skills update -g -y` and `/model-policy-setup`.
