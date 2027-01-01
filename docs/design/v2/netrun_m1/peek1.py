import json
S="D:/Godot/rebel_cell/.claude/worktrees/rebel-cell-combat-critic-91c106/docs/design/v2/netrun_n1b/"
for m in ('safe','credit'):
    J=json.load(open(S+'n1b_look_greedy_novice_%s.json'%m))
    for p in J:
        for k in ('["a", null]','["b", 9, 9]'):
            s=J[p][k]; print(m,p,k,s['survive'],s['clear'],s['extract'],s['ghost_clear'],s['deaths'])
