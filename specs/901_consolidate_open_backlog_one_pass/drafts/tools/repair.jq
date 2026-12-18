.roadmap_milestones |= (
    reduce range(0; length) as $i ({ms: ., seen: []};
      reduce range(0; (.ms[$i].batches | length)) as $j (.;
        (.ms[$i].batches[$j].task_ids
          | map(. as $id | if ($gone | index($id)) then ($surv[$id | tostring] // null) else $id end)
          | map(select(. != null))) as $mapped
        | .seen as $seen
        | ($mapped | reduce .[] as $x ([]; if index($x) or ($seen | index($x)) then . else . + [$x] end)) as $ded
        | .ms[$i].batches[$j].task_ids = $ded
        | .seen += $ded)
      | .ms[$i].batches |= map(select((.task_ids | length) > 0)))
    | .ms)
