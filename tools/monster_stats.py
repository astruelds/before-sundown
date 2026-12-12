"""몬스터 능력치 체계 (2026-12-07): 등급 × 역할 → 1레벨 기본값, 레벨 배율로 장마다 키운다.
data/undead.json 의 rank/roles 를 읽어 hp/damage/defense(1레벨)를 다시 쓰고, docs 표를 출력한다."""
import json, math
U='data/undead.json'; P='data/progression.json'
RANK={'weak':dict(ko='약함',hp=30,atk=10,df=0.0,xp=5,coin=1,lv=0),
      'normal':dict(ko='보통',hp=45,atk=13,df=0.0,xp=8,coin=2,lv=0),
      'strong':dict(ko='강함',hp=60,atk=16,df=0.10,xp=12,coin=3,lv=0),
      'elite':dict(ko='정예',hp=100,atk=22,df=0.15,xp=25,coin=5,lv=1)}
ROLE={'fast':dict(ko='빠름',hp=0.7,atk=0.9),'swarm':dict(ko='무리',hp=0.25,atk=0.4),'armored':dict(ko='갑옷',df=0.20),
      'shield':dict(ko='방패(정면 60% 막음)'),'ranged':dict(ko='원거리',hp=0.75),'blast':dict(ko='폭발',hp=0.6,atk=2.0),
      'giant':dict(ko='거대',hp=2.0,atk=1.4),'frail':dict(ko='허약',hp=0.85,atk=0.75),'slow':dict(ko='느림·질김',hp=1.1,atk=0.8),
      'charge':dict(ko='돌진',hp=0.8,atk=1.1),'curse':dict(ko='저주(원거리)',hp=0.8,atk=1.1),'thrall':dict(ko='부하(검은 갑옷)',df=0.25),
      'spirit':dict(ko='망령(성물만)',hp=0.8),'human':dict(ko='사람(다시 안 일어남)')}
ASSIGN={'veil_farmer':('weak',[]),'veil_villager':('weak',['frail']),'veil_old_grave':('weak',[]),'beast_dog':('weak',['fast']),
 'veil_wheat':('weak',[]),'veil_miller':('normal',[]),'veil_drowned':('normal',['slow']),'veil_digger':('normal',[]),
 'veil_bronze':('strong',[]),'veil_hunter':('weak',['ranged']),'veil_sewer':('weak',[]),'veil_soldier':('normal',['armored']),
 'veil_knight':('strong',['armored','shield']),'veil_miner':('normal',[]),'veil_blast_miner':('weak',['blast']),
 'veil_giant_miner':('strong',['giant']),'veil_bog':('weak',['slow']),'veil_monk':('weak',[]),'veil_nun':('weak',['frail']),
 'veil_priest':('weak',['frail']),'veil_ghoul':('normal',['fast']),'veil_skeleton':('weak',[]),'veil_royal':('normal',['armored']),
 'veil_apprentice':('weak',['curse']),'veil_neighbor':('normal',[]),
 'beast_crow':('weak',['swarm']),'beast_bat':('weak',['swarm']),'beast_boar':('normal',['charge']),'beast_wolf_plain':('weak',['fast']),
 'beast_wolf':('normal',['fast']),'beast_rat':('weak',['swarm']),'bog_ooze':('weak',['slow']),'beast_toad':('weak',['ranged']),
 'thrall_black_knight':('strong',['thrall','shield']),'thrall_soldier':('normal',['thrall']),'thrall_knight':('strong',['thrall','shield']),
 'thrall_priest':('weak',['thrall','frail']),'thrall_guard':('elite',['thrall','shield']),
 'spirit_bog':('weak',['spirit']),'spirit_wisp':('weak',['spirit','swarm']),'spirit_bell':('normal',['spirit']),'spirit_crypt':('weak',['spirit']),
 'spirit_tower':('normal',['spirit']),'spirit_ruin':('normal',['spirit']),
 'human_looter':('normal',['human']),'human_river_thief':('normal',['human']),'human_bandit':('normal',['human']),
 'human_bandit_archer':('weak',['human','ranged']),'human_inquisitor_guard':('strong',['human'])}
def base(rank,roles):
    r=RANK[rank]; hp,atk,df=r['hp'],r['atk'],r['df']
    for x in roles:
        m=ROLE[x]; hp*=m.get('hp',1); atk*=m.get('atk',1); df+=m.get('df',0)
    return max(1,round(hp)),round(atk),round(min(df,0.6),2)
def mult(L): return 1+0.15*(L-1),1+0.12*(L-1),1+0.10*(L-1)
if __name__=='__main__':
    u=json.load(open(U)); p=json.load(open(P)); chL={c['chapter']:c['enemy_level'] for c in p['chapters']}
    rows=[]
    for k,(rk,roles) in ASSIGN.items():
        v=u[k]; old=(v['hp'],v['damage'],v['defense'])
        hp,atk,df=base(rk,roles)
        if k=='spirit_wisp': atk=0
        v.update(rank=rk,roles=roles,hp=hp,damage=atk,defense=df,hp_old=old[0],damage_old=old[1])
        if 'shield' in roles: v['shield_front_block']=0.6
        ch=min(v['places']); L=chL[ch]+RANK[rk]['lv']; hm,dm,xm=mult(L)
        v['first_level']=L
        rows.append((ch,v['name_ko'],RANK[rk]['ko'],'·'.join(ROLE[x]['ko'].split('(')[0] for x in roles) or '-',L,round(hp*hm),round(atk*dm),df,round(RANK[rk]['xp']*xm),RANK[rk]['coin']*((p['chapters'][ch-1]['part'])),old))
    u['stat_system']={'note_ko':'몬스터 능력치 체계 (2026-12-07). 1레벨 기본값 = 등급 × 역할 (tools/monster_stats.py). 실제 값 = 기본값 × 레벨 배율 (progression.json enemy_scaling: HP +15%, 공격 +12%, 경험치 +10%/레벨). 레벨 = 그 장의 적 레벨 (정예 +1, 보스 +2). 같은 몬스터가 뒤 장에 나오면 그 장 레벨로 강해진다. 방어는 레벨로 오르지 않고 등급·역할로만 (최대 60%). 동화·경험치도 등급으로.',
       'ranks':{k:{x:v[x] for x in ('ko','hp','atk','df','xp','coin','lv')} for k,v in RANK.items()},'roles':ROLE}
    json.dump(u,open(U,'w'),ensure_ascii=False,indent=2)
    rows.sort()
    print('| 장 | 몬스터 | 등급 | 역할 | 레벨 | HP | 공격 | 방어 | 경험치 | 동화 | (예전 1레벨 HP/공격) |')
    print('|---|---|---|---|---|---|---|---|---|---|---|')
    for r in rows: print(f'| {r[0]} | {r[1]} | {r[2]} | {r[3]} | {r[4]} | {r[5]} | {r[6]} | {int(r[7]*100)}% | {r[8]} | {r[9]} | {r[10][0]}/{r[10][1]} |')
