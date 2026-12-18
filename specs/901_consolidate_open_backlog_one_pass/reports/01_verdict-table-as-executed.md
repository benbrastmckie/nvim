# Verdict Table, As Executed: Task #901

Companion to `reports/01_consolidate-open-backlog.md` (the proposal) and `reports/01_consolidation-map.json`. This file records what the pass did, not what was proposed.

## Before

Measured 2026-12-18T08:07:24Z on live `specs/state.json`, before the first write. Open means `.active_projects[] | select(.status == "completed" | not)`.

| Measure | Value |
|---|---|
| Open tasks | 92 |
| Of which meta | 81 |
| Median description length | 4,394 characters |
| Longest description | 20,415 characters |
| Descriptions over 2,500 characters | 84 |
| Total description text | 506,699 characters |
| Dependency edges on open tasks | 136 |
| Held | 342, 498, 670, 671, 672, 674, 686 |

Status histogram: hold 7, not_started 79, implementing 1 (this task), partial 1, planned 1, planning 1, researched 2.

Baseline id list (92), also saved as `drafts/baseline.json`:

342, 384, 437, 454, 498, 529, 530, 533, 540, 544, 546, 550, 552, 561, 566, 576, 593, 594, 595, 596, 640, 641, 642, 655, 670, 671, 672, 674, 679, 686, 718, 719, 720, 721, 722, 728, 729, 754, 755, 769, 775, 798, 801, 808, 813, 815, 817, 818, 822, 824, 830, 833, 840, 842, 844, 845, 849, 851, 857, 858, 859, 862, 863, 864, 865, 866, 867, 868, 874, 875, 876, 877, 880, 882, 883, 887, 888, 889, 890, 891, 892, 893, 894, 895, 896, 897, 898, 899, 900, 901, 902, 903

Map reconciliation: the map names all 92 ids; none missing, none extra, none duplicated. No task was created or closed between the map and this baseline. 868, 900, 902 and 903 appear only under `left_alone`.
