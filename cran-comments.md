## Reason for this submission

Corrects functions that returned incomplete or wrong results without an error,
listed in NEWS.md. Among them, `ukh_hpi()` returned the last 12 months instead of
the whole series, and `ukh_planning(la = )` ignored the council asked for.

## R CMD check results

0 errors | 0 warnings | 0 notes

Tests run offline on extracts of the published files. The few that need the
network are skipped on CRAN. Network examples are wrapped in `try()` inside
`\donttest{}`, and those that would download more than 100 MB run only in an
interactive session.

## Downstream dependencies

None on CRAN.
