# 0001: Gap detection

Decided: 2026-11-20 · Changed: 2026-12-11

## Question

How do we tell a gap in the network from a dead end or a long bad stretch?

## Options

### A: Short chain between good network

Chains of bad edges up to 400 m with at least 250 m of good network at both
ends. 312 gaps on the sample data set (commit `abc1234`,
`bun pipeline/06-network-gaps/run.ts --variant A`).

### B: Weighted by severity and effort

Same chains, scored by severity, cost and effect. 288 gaps; the weights are
guesses we cannot back with data yet.

### A0: Chains up to 250 m (dropped 2026-12-11)

190 gaps; missed bridges and long crossings that the client counts as gaps.

## Decision

Variant A, chains up to 400 m.

## Reason

A matches the client's examples best (14 of 15) and needs no weights we cannot
justify. B stays the candidate once we have effort data.

## Revisit if

The client sends cost data for B, or the full data set shows far more than
about 5 % of edges as gaps.

## Affects

`pipeline/06-network-gaps/gaps.ts`, `rules.toml` (`gap.max_length`), commits
`abc1234`, `def5678`. Research: [docs/research/gap-detection.md](../research/gap-detection.md).

## History

- 2026-12-11: Raised the chain limit from 250 m to 400 m; A0 missed bridges
  (`def5678`).
