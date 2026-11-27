# abm-agency-rubric

A small Perl command-line tool for scoring a shortlist of ABM agencies the way the buyer-side method in
[Best ABM Agency in 2026](https://www.onegtmlab.dev/blog/best-abm-agency) describes it, and for reading ABM results account by
account. It names no agency: you supply the shortlist and the scores. Perl 5.20 or later, core modules only.

## 1. The weighted rubric

The guide scores each agency out of 10 on six weighted criteria, using only what the agency publishes about itself:

| Criterion | Weight | Named levels |
|---|---|---|
| Named proof | 25% | `revenue` 10 (result tied to a named client with revenue or pipeline), `outcome` 8, `names` 6 |
| Breadth of the system | 20% | a score from 0 to 10 (account selection, contact data, paid reach, direct outreach and account-level reporting all working from the same target list) |
| Who does the work | 15% | `named` 10, `structure` 8 (a team structure without names), `none` 4 |
| Build capability | 15% | `own` 10, `platform` 6 (platform setup only), `none` 4 |
| Speed | 15% | `week` 10, `weeks` 7 (two to four weeks), `none` 4 (no timeline published) |
| Terms clarity | 10% | `nomin` 10 (no minimum term), `stated` 7, `none` 4 |

```bash
perl bin/abm-rubric criteria
perl bin/abm-rubric score examples/candidates.csv
```

The CSV is `name,proof,breadth,who,build,speed,terms`. Each cell is a named level or a number from 0 to 10. Candidates are
ranked best first. As the guide puts it, an unpublished answer scores lower and says only that the agency has not put it on its
site, so every criterion scored 4 or less is printed as a question for the first call.

## 2. Read results account by account

Lead counts make ABM look worse than it is, because most target accounts never fill in a form. The guide reads a report in
four layers: reach, engagement, conversations and pipeline.

```bash
perl bin/abm-rubric layers --targets 200 --reached 150 --rising 40 --meetings 10 --pipeline 4
```

It prints each layer as a count and a share of the target list. If an agency's monthly report starts with impressions and
click-through rate, ask for these four layers instead.

## Test

```bash
prove -l t
```

Every name and figure in `examples/` and in this README is made up. MIT licensed.
