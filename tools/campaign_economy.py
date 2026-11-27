"""Model free career progression from the actual Godot battle routes and timed mode samples."""

import argparse
import json
import random
from pathlib import Path
from statistics import median

ROOT = Path(__file__).resolve().parents[1]
QA = ROOT / "build/phase-10/0.10.1/qa"
MILESTONES = (10, 30, 50, 100, 200, 300)
# First and final win probability, execution-time factor, fraction of side-mode time.
MODELS = {
    "novice": (.80,.41,1.27,.15), "low_skill": (.74,.34,1.34,.15),
    "average": (.91,.63,1.16,.18), "experienced": (.98,.90,.96,.08),
    "campaign_only": (.91,.63,1.16,0), "endless_heavy": (.91,.63,1.16,.48),
    "rush_heavy": (.91,.63,1.16,.48), "non_payer": (.91,.63,1.16,.18),
    "optional_ads": (.91,.63,1.16,.18),
}


def simulate(name, routes, modes, seed):
    early, late, pace, side_share = MODELS[name]
    rng = random.Random(seed)
    ranks = {key: 0 for key in routes["prices"]}
    costs = routes["prices"]
    earned = wallet = retries = 0
    active = wall = side = 0.0
    ads = []
    checkpoints = {}
    first = None
    stars = {}
    mastery_rng = random.Random(seed + 44000)
    # Conditional second/third-star odds, separate from win rolls and ad choices.
    second, third = {"novice":(.64,.31),"low_skill":(.55,.22),"experienced":(.94,.78)}.get(name,(.80,.54))
    for row in routes["career"]:
        n = row["level"]
        chance = early + (late-early)*(n-1)/299
        attempts = 0
        while True:
            attempts += 1
            won = rng.random() <= chance
            fraction = 1.0 if won else rng.uniform(.35,.89)
            duration = row["active"] * pace * fraction
            active += duration
            wall += duration + 3.5 + 2.6*row["drafts"]*fraction
            if won:
                stars[n] = 1+int(mastery_rng.random()<second)+int(mastery_rng.random()<third)
                reward = row["credits"]+(stars[n]-row["stars"])*routes["reward_rules"]["star"]
            else:
                # Truncated model of meaningful time and kills; no victory, stars or first-clear bonus.
                rules = routes["reward_rules"]
                reward = int(duration*rules["active_per_second"]) + int(row["kills"]*fraction)*rules["kill"] if duration >= rules["min_seconds"] else 0
                retries += 1
            if name=="optional_ads" and n>1 and reward and (not ads or wall-ads[-1]>=120) and sum(wall-a<1800 for a in ads)<3:
                # Separate deterministic opt-in sequence so ad use cannot change combat rolls.
                if (n+attempts)%3==0:
                    wall += 22
                    ads.append(wall)
            earned += reward
            wallet += reward
            if won:
                break
        if n>=10 and side_share:
            mode = "boss_rush" if n>=30 and (name=="rush_heavy" or (name!="endless_heavy" and n%3==0)) else "endless"
            extra = row["active"]*pace*side_share/(1-side_share)
            observed = modes[mode]
            side += extra
            active += extra
            wall += extra*observed["wall"]/observed["active"]
            bonus = int(extra*observed["active_cpm"]/60)
            earned += bonus
            wallet += bonus
        # One workshop visit per win, spend on the least expensive eligible next rank.
        choices = [(v["costs"][ranks[k]], k) for k,v in costs.items() if n>=v["gate"] and ranks[k]<len(v["costs"])]
        if choices:
            price,key = min(choices)
            if wallet>=price:
                wallet -= price
                ranks[key] += 1
                if first is None:
                    first = {"level":n,"active_min":round(active/60,2),"wall_min":round(wall/60,2)}
        if n in MILESTONES:
            checkpoints[str(n)] = {"active_h":round(active/3600,2),"wall_h":round(wall/3600,2),
                                   "retries":retries,"credits":earned,"ranks":sum(ranks.values())}
    initial_stars = sum(stars.values())
    end_active = end_wall = 0.0
    replays = 0
    for row in routes["career"]:
        n = row["level"]
        while stars[n]<3:
            replays += 1
            win = mastery_rng.random() < min(.98,late+.12)
            duration = row["active"]*pace*(1 if win else mastery_rng.uniform(.35,.89))
            end_active += duration
            end_wall += duration+3.5+row["drafts"]*2.6
            if win:
                new_best = max(stars[n],1+int(mastery_rng.random()<second)+int(mastery_rng.random()<third))
                wallet += (row["credits"]-routes["reward_rules"]["first"]
                           -int(n%30==0)*routes["reward_rules"]["world"]
                           +(new_best-stars[n]-row["stars"])*routes["reward_rules"]["star"])
                stars[n] = new_best
            elif duration>=routes["reward_rules"]["min_seconds"]:
                wallet += int(duration*routes["reward_rules"]["active_per_second"])
    # Mastery credits fund later ranks. Remaining cost is valued at the observed free-mode rates.
    outstanding = max(0,sum(sum(v["costs"][ranks[k]:]) for k,v in costs.items())-wallet)
    farm = modes["boss_rush" if name=="rush_heavy" else ("campaign" if name=="campaign_only" else "endless")]
    # Campaign-only post-clear farming has no first-clear or new-star awards.
    active_rate = farm["active_cpm"] if name!="campaign_only" else 60*sum(max(0,r["credits"]-routes["reward_rules"]["first"]-r["stars"]*routes["reward_rules"]["star"]-int(r["level"]%30==0)*routes["reward_rules"]["world"]) for r in routes["career"])/sum(r["active"] for r in routes["career"])
    wall_rate = active_rate*farm["active"]/farm["wall"]
    long_term = {"first_clear_stars":initial_stars,"mastery_attempts":replays,"mastery_extra_active_h":round(end_active/3600,2),
                 "mastery_extra_wall_h":round(end_wall/3600,2),"extra_farm_credits":outstanding,
                 "all_stars_and_ranks_active_h":round((active+end_active)/3600+outstanding/active_rate/60,2),
                 "all_stars_and_ranks_wall_h":round((wall+end_wall)/3600+outstanding/wall_rate/60,2)}
    return {"long_term":long_term,"first":first,"milestones":checkpoints,"side_h":round(side/3600,2),"ads":len(ads),"extra_crystals":4*len(ads),
            "alternative_credits":20*len(ads),"rank_count":sum(ranks.values())}


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--qa",type=Path,default=QA)
    args=parser.parse_args()
    routes=json.loads((args.qa/"campaign-routes.json").read_text(encoding="utf8"))
    modes={row["id"]:row for row in json.loads((args.qa/"credit-clock.json").read_text(encoding="utf8"))}
    if routes["won"]!=300 or any(r["wall"]<179 for r in modes.values()):
        raise ValueError("Completed physical-step routes and a three-minute wall-clock sample are required")
    costs=routes["prices"]
    result={"source":"SYNTHETIC", "seed_range":[9000,9063],"mode_measurements":modes,"costs":costs,
            "total_cost":sum(sum(v["costs"]) for v in costs.values()),"profiles":{}}
    for name in MODELS:
        runs=[simulate(name,routes,modes,seed) for seed in range(9000,9064)]
        # Median-completion run preserves a coherent set of checkpoints for each account.
        runs.sort(key=lambda row:row["milestones"]["300"]["wall_h"])
        sample=runs[len(runs)//2]
        sample["wall_10th_90th_h"]=[runs[6]["milestones"]["300"]["wall_h"],runs[57]["milestones"]["300"]["wall_h"]]
        sample["median_active_h"]=median(r["milestones"]["300"]["active_h"] for r in runs)
        result["profiles"][name]=sample
    target=args.qa/"progression-model.json"
    target.write_text(json.dumps(result,ensure_ascii=False,indent=2)+"\n",encoding="utf8")
    print("PROGRESSION MODELS 9 x 64 seeds; full upgrades",result["total_cost"],"credits;",target)


if __name__=="__main__":
    main()
