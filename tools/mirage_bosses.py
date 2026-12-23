#!/usr/bin/env python3
"""Generate Crystal Mirage's boss data from the trainer parties.

    python3 tools/mirage_bosses.py [REPO] [--check]

A run's boss is one of BOSSES for the stage's boss type: its ace (a fixed Pokemon)
after wildcards drawn from the boss's own pool. Written:

- game/data/run/boss_parties/<Group>.asm: each boss's party RUN_<NAME> (and a
  Champion's party CHAMP_<CLASS>: a copy of its CHAMPIONS party at level 0, with its
  boss, or the record named there on its last Pokemon), included at the end of its class's group in
  data/trainers/parties.asm;
- game/data/run/boss_pools.asm: a random list POOL_<NAME> per boss, with
  boss_pool_pointers.asm (its RandomPartyLists rows) and
  game/constants/boss_pool_constants.asm (its constants);
- game/data/run/bosses.asm: MirageBosses (the bosses of each type) and
  MirageChampions.

A pool holds one entry per family on the boss's listed teams (the Normal teams
of its class's parties, without the ace's family, Mega forms' stones and
legendary Pokemon): the family's first stage, which the SCALED party evolves by
level, with the ability it has on the latest team if that first stage can have
it, and from the middle tier on its item; BABIES aren't first stages. A pool shorter than the team size plus
one is filled from FILLERS by the boss's type. Pool Pokemon know their level-up
moves.

An ace takes its lines from the party named for it (a Mega form gives its base
species, without the stone); "auto" is the family's first stage with no lines.

From the middle tier on a boss with a Mega has a second party RUN_<NAME>_MEGA: the
same wildcards, and in the ace's place a Mega form from the leader's teams (its
ace's if there is one), or else the ace's own Mega, with that Pokemon's ability and
moves. Its family isn't in the pool either.

The trainer IDs (RUN_<NAME>, RUN_<NAME>_MEGA) and the INCLUDE lines aren't written by this tool:
--check also reports any that are missing. It exits with 1 if a file is out of
date.
"""
import os
import re
import sys

TIERS = {'early': 4, 'mid': 5, 'late': 6}  # team sizes
LEGENDARY = set('''ARTICUNO ZAPDOS MOLTRES MEWTWO MEW RAIKOU ENTEI SUICUNE LUGIA HO_OH CELEBI
REGIROCK REGICE REGISTEEL LATIAS LATIOS KYOGRE GROUDON RAYQUAZA JIRACHI DEOXYS'''.split())
BABIES = set('PICHU CLEFFA IGGLYBUFF TYROGUE SMOOCHUM ELEKID MAGBY AZURILL WYNAUT'.split())

# type, tier, name, group label, ace species, the party its lines come from ("auto": none),
# and for a new illusion its pool's species
BOSSES = [
    ('NORMAL', 'early', 'Whitney', 'Whitney', 'MILTANK', 'WHITNEY1', None),
    ('NORMAL', 'early', 'Norman', 'Norman', 'SNORLAX', 'NORMAN1', None),
    ('BUG', 'early', 'Bugsy', 'Bugsy', 'SCYTHER', 'BUGSY1', None),
    ('BUG', 'early', 'Arlo', 'BugCatcher', 'HERACROSS', 'auto',
     'CATERPIE WEEDLE SPINARAK VENONAT PINSIR PARAS YANMA PINECO SURSKIT LEDYBA'),
    ('GRASS', 'early', 'Erika', 'Erika', 'BELLOSSOM', 'ERIKA1', None),
    ('GRASS', 'early', 'Guy', 'Guy', 'VENUSAUR', 'auto', None),
    ('FLYING', 'early', 'Falkner', 'Falkner', 'NOCTOWL', 'FALKNER1', None),
    ('FLYING', 'early', 'Winona', 'Winona', 'ALTARIA', 'WINONA1', None),
    ('POISON', 'early', 'Janine', 'Janine', 'ARIADOS', 'JANINE1', None),
    ('POISON', 'early', 'Koga', 'Koga', 'CROBAT', 'auto', None),
    ('ELECTRIC', 'early', 'Lt.Surge', 'LtSurge', 'RAICHU', 'LT_SURGE1', None),
    ('ELECTRIC', 'early', 'Wattson', 'Wattson', 'MANECTRIC', 'WATTSON1', None),
    ('WATER', 'mid', 'Misty', 'Misty', 'STARMIE', 'MISTY2', None),
    ('WATER', 'mid', 'Wallace', 'Wallace', 'MILOTIC', 'WALLACE1', None),
    ('WATER', 'mid', 'Fergus', 'Fergus', 'VAPOREON', 'FERGUS1', None),
    ('FIRE', 'mid', 'Blaine', 'Blaine', 'RAPIDASH', 'BLAINE2', None),
    ('FIRE', 'mid', 'Flannery', 'Flannery', 'TORKOAL', 'FLANNERY2', None),
    ('ROCK', 'mid', 'Brock', 'Brock', 'RHYDON', 'BROCK2', None),
    ('ROCK', 'mid', 'Roxanne', 'Roxanne', 'NOSEPASS', 'ROXANNE2', None),
    ('GROUND', 'mid', 'Bront', 'Hiker', 'DONPHAN', 'auto',
     'SANDSHREW DIGLETT CUBONE GEODUDE WOOPER SWINUB GLIGAR NUMEL BARBOACH RHYHORN'),
    ('GROUND', 'mid', 'Dune', 'RangerM', 'FLYGON', 'auto',
     'SANDSHREW BALTOY NUMEL GLIGAR WOOPER PHANPY ONIX CUBONE DIGLETT LARVITAR'),
    ('FIGHTING', 'mid', 'Chuck', 'Chuck', 'BRELOOM', 'CHUCK2', None),
    ('FIGHTING', 'mid', 'Brawly', 'Brawly', 'BLAZIKEN', 'BRAWLY2', None),
    ('FIGHTING', 'mid', 'Bruno', 'Bruno', 'MACHAMP', 'BRUNO1', None),
    ('ICE', 'mid', 'Pryce', 'Pryce', 'PILOSWINE', 'PRYCE2', None),
    ('ICE', 'mid', 'Lorelei', 'Lorelei', 'LAPRAS', 'LORELEI2', None),
    ('ICE', 'mid', 'Glacia', 'Glacia', 'GLALIE', 'GLACIA1', None),
    ('FAIRY', 'mid', 'Fay', 'Beauty', 'GRANBULL', 'auto',
     'CLEFAIRY JIGGLYPUFF TOGEPI MARILL RALTS MAWILE MR__MIME GPONYTA'),
    ('FAIRY', 'mid', 'Mina', 'KimonoGirl', 'SYLVEON', 'auto',
     'CLEFAIRY TOGEPI MARILL RALTS MAWILE JIGGLYPUFF GPONYTA SNUBBULL'),
    ('PSYCHIC_TYPE', 'late', 'Sabrina', 'Sabrina', 'ALAKAZAM', 'SABRINA2', None),
    ('PSYCHIC_TYPE', 'late', 'Will', 'Will', 'ESPEON', 'WILL1', None),
    ('PSYCHIC_TYPE', 'late', 'Tate&Liza', 'TateLiza', 'CLAYDOL', 'TATELIZA3', None),
    ('GHOST', 'late', 'Morty', 'Morty', 'GENGAR', 'MORTY3', None),
    ('GHOST', 'late', 'Phoebe', 'Phoebe', 'DUSKNOIR', 'PHOEBE1', None),
    ('GHOST', 'late', 'Agatha', 'Agatha', 'GENGAR', 'AGATHA1', None),
    ('DARK', 'late', 'Karen', 'Karen', 'TYRANITAR', 'KAREN1', None),
    ('DARK', 'late', 'Sidney', 'Sidney', 'ABSOL', 'SIDNEY1', None),
    ('STEEL', 'late', 'Jasmine', 'Jasmine', 'STEELIX', 'JASMINE2', None),
    ('STEEL', 'late', 'Steven', 'Steven', 'METAGROSS', 'STEVEN2', None),
    ('DRAGON', 'late', 'Clair', 'Clair', 'KINGDRA', 'CLAIR2', None),
    ('DRAGON', 'late', 'Drake', 'Drake', 'SALAMENCE', 'DRAKE1', None),
    ('DRAGON', 'late', 'Lance', 'Champion', 'DRAGONITE', 'LANCE', None),
]

# the Champions, in wRunChampion order: name, group label, the party copied, and the boss
# record its last Pokemon gets if the party has no boss
CHAMPIONS = [
    ('Lance', 'Champion', 'LANCE2', None),
    ('Agatha', 'Agatha', 'AGATHA2', None),
    ('Steven', 'Steven', 'STEVEN2', None),
    ('Red', 'Red', 'RED1', None),
    ('Green', 'Green', 'GREEN6', 'BOSS_TD_GREEN'),
    ('Wally', 'Wally', 'WALLY6', 'BOSS_TD_WALLY'),
]

FILLERS = {
    'NORMAL': 'SENTRET RATTATA MEOWTH ZIGZAGOON SKITTY TEDDIURSA',
    'BUG': 'CATERPIE WEEDLE SPINARAK VENONAT PINECO SURSKIT',
    'GRASS': 'ODDISH BELLSPROUT HOPPIP SEEDOT LOTAD SHROOMISH',
    'FLYING': 'PIDGEY SPEAROW HOOTHOOT TAILLOW WINGULL SWABLU',
    'POISON': 'EKANS ZUBAT GRIMER KOFFING GULPIN TENTACOOL',
    'ELECTRIC': 'MAREEP ELECTRIKE MAGNEMITE VOLTORB ELEKID CHINCHOU',
    'WATER': 'POLIWAG HORSEA STARYU MARILL CARVANHA SPHEAL',
    'FIRE': 'VULPIX GROWLITHE PONYTA SLUGMA NUMEL HOUNDOUR',
    'ROCK': 'GEODUDE ONIX RHYHORN LARVITAR ARON LILEEP',
    'GROUND': 'SANDSHREW DIGLETT CUBONE PHANPY WOOPER TRAPINCH',
    'FIGHTING': 'MANKEY MACHOP TYROGUE MAKUHITA MEDITITE POLIWAG',
    'ICE': 'SWINUB SNORUNT SPHEAL SMOOCHUM SEEL SHELLDER',
    'FAIRY': 'CLEFAIRY JIGGLYPUFF TOGEPI MARILL RALTS MAWILE',
    'PSYCHIC_TYPE': 'ABRA DROWZEE NATU RALTS SPOINK SLOWPOKE',
    'GHOST': 'GASTLY MISDREAVUS SHUPPET DUSKULL SABLEYE VULPIX',
    'DARK': 'HOUNDOUR MURKROW SNEASEL POOCHYENA CARVANHA SABLEYE',
    'STEEL': 'MAGNEMITE ARON BELDUM SKARMORY MAWILE PINECO',
    'DRAGON': 'DRATINI BAGON HORSEA SWABLU TRAPINCH LARVITAR',
}

PARTIES = 'data/trainers/parties.asm'
OUT_DIR = 'game/data/run/boss_parties'
HEADER = '; Generated by tools/mirage_bosses.py: do not edit.\n'


def read(repo, path):
    with open(os.path.join(repo, path), 'rb') as f:
        return f.read().decode('utf-8', 'replace')


def ident(name):
    return re.sub(r'[^A-Z0-9]+', '_', name.upper()).strip('_')


def parse_parties(text):
    """{party ID: (group label, name, [mon])}, a mon = (species, [its lines]); the Normal teams."""
    out, group, cur, hard = {}, None, None, False
    for line in text.split('\n'):
        m = re.match(r'\s*(\w+)Group:', line)
        if m:
            group = m.group(1)
            continue
        m = re.match(r'\s*party (\w+), "([^"]*)"', line)
        if m:
            cur, hard = [], False
            out[m.group(1)] = (group, m.group(2), cur)
            continue
        if cur is None:
            continue
        s = line.split(';')[0].strip()
        if re.match(r'(hard|end_party)\b', s):
            hard = hard or s.startswith('hard')
            if s.startswith('end_party'):
                cur = None
            continue
        if hard or not s:
            continue
        m = re.match(r'mon \d+, (\w+)', s)
        if m:
            cur.append((m.group(1), []))
        elif cur and re.match(r'(item|ability|moves|dvs|ev_spread|nickname|shiny|boss_mon)\b', s):
            cur[-1][1].append(s)
    return out


def load(repo):
    species = re.findall(r'^\s*const (\w+)', read(repo, 'constants/pokemon_constants.asm'), re.M)
    species = set(species)
    abil = {}
    for m in re.finditer(r'^\s*abilities (\w+),\s*(\w+),\s*(\w+),\s*(\w+)', read(repo, 'data/abilities/species_abilities.asm'), re.M):
        abil[m.group(1)] = {a.replace('ABILITY_', '') for a in m.groups()[1:]}
    prev = {}
    for m in re.finditer(r'^\s*scaled_evo (\w+), \d+, (\w+)', read(repo, 'data/trainers/scaled_evolutions.asm'), re.M):
        prev.setdefault(m.group(2), m.group(1))
    return species, abil, prev


def build(repo):
    species, abil, prev = load(repo)
    parties = parse_parties(read(repo, PARTIES))
    errors = []

    def mega_base(s):
        if s[-1] in 'XY' and s[:-1] in species:
            return s[:-1]
        return None

    def base(s):
        s = mega_base(s) or s
        if s in BABIES:  # (a leader's own baby counts as what it grows into)
            s = next(e for e, p in prev.items() if p == s)
        seen = set()
        while s in prev and prev[s] not in BABIES and s not in seen:
            seen.add(s)
            s = prev[s]
        return s

    def check(s, where):
        if s not in species:
            errors.append(f'{where}: unknown species {s}')

    files = {}
    pools, table, group_parties = [], {}, {}
    for btype, tier, name, group, ace, src, own_pool in BOSSES:
        tag = ident(name)
        size = TIERS[tier]
        check(ace, name)
        # the ace
        lines = []
        ace_species = ace
        if src == 'auto':
            if not own_pool:
                ace_species = base(ace)
        else:
            if src not in parties:
                errors.append(f'{name}: no party {src}')
                continue
            found = [m for m in parties[src][2] if (mega_base(m[0]) or m[0]) == ace]
            if not found:
                errors.append(f'{name}: {src} has no {ace}')
                continue
            mega = mega_base(found[0][0]) is not None
            for l in found[0][1]:
                key = l.split()[0]
                if key in ('boss_mon', 'nickname', 'shiny'):
                    continue
                if key == 'item' and mega:
                    continue
                if key == 'ability' and l.split()[1] not in abil.get(ace, ()):
                    continue
                lines.append(l)
        # its Mega (not in the early tier): a Mega form on the leader's teams, its ace's first
        mega = None
        if tier != 'early':
            found = [(sp, ls) for pid, (g, _, mons) in parties.items() if g == group for sp, ls in mons
                     if mega_base(sp) and mega_base(sp) not in LEGENDARY]
            found.sort(key=lambda m: mega_base(m[0]) != ace)
            if found:
                mega = (found[0][0], [l for l in found[0][1] if l.split()[0] in ('ability', 'moves')])
            else:
                own = [ace + x for x in 'XY' if ace + x in species]
                if own:
                    mega = (own[0], [l for l in lines if l.split()[0] == 'moves'])
        # the pool
        entries, seen = [], {base(ace)}
        if mega:
            seen.add(base(mega[0]))
        if own_pool:
            for s in own_pool.split():
                check(s, name)
                if base(s) not in seen:
                    seen.add(base(s))
                    entries.append((base(s), []))
        else:
            fam = {}
            for pid, (g, _, mons) in parties.items():
                if g != group or re.match(r'(WC|BOSS_|CHAMP_|RUN_)', pid) or pid.endswith('_TD'):
                    continue
                for sp, ls in mons:
                    real = mega_base(sp) or sp
                    if real in LEGENDARY:
                        continue
                    b = base(sp)
                    if b in seen:
                        continue
                    keep = []
                    for l in ls:
                        key = l.split()[0]
                        if key == 'ability' and l.split()[1] in abil.get(b, ()):
                            keep.append(l)
                        elif key == 'item' and tier != 'early' and not mega_base(sp):
                            keep.append(l)
                    fam[b] = keep  # the latest team's lines win
            entries = list(fam.items())
            seen |= set(fam)
        for s in FILLERS[btype].split():
            if len(entries) >= size + 1:
                break
            check(s, f'{btype} fillers')
            if base(s) not in seen:
                seen.add(base(s))
                entries.append((base(s), []))
        if len(entries) < size - 1:
            errors.append(f'{name}: a pool of {len(entries)} for {size - 1} wildcards')
        pools.append((tag, name, entries))
        text = f'\tparty RUN_{tag}, "{name}", SCALED\n'
        text += f'\twildcard 0, POOL, POOL_{tag}\n' * (size - 1)
        text += f'\tace 1, {ace_species}\n' + ''.join(f'\t\t{l}\n' for l in lines) + '\tend_party\n'
        group_parties.setdefault(group, []).append(text)
        if mega:
            text = f'\tparty RUN_{tag}_MEGA, "{name}", SCALED\n'
            text += f'\twildcard 0, POOL, POOL_{tag}\n' * (size - 1)
            text += f'\tace 1, {mega[0]}\n' + ''.join(f'\t\t{l}\n' for l in mega[1]) + '\tend_party\n'
            group_parties[group].append(text)
        table.setdefault(btype, []).append((group, f'RUN_{tag}', bool(mega)))

    champs = []
    for name, group, src, record in CHAMPIONS:
        if src not in parties:
            errors.append(f'Champion {name}: no party {src}')
            continue
        text = f'\tparty CHAMP_{ident(group)}, "{name}"\n'
        mons = parties[src][2]
        has_boss = any(l.startswith('boss_mon') for _, ls in mons for l in ls)
        if has_boss == bool(record):
            errors.append(f'Champion {name}: {src} has a boss and a record is named, or neither')
        for i, (sp, ls) in enumerate(mons):
            text += f'\tmon 0, {sp}\n' + ''.join(f'\t\t{l}\n' for l in ls)
            if record and i == len(mons) - 1:
                text += f'\t\tboss_mon {record}\n'
        text += '\tend_party\n'
        # a Champion's party comes before its boss party (the order of the trainer IDs)
        group_parties.setdefault(group, []).insert(0, text)
        champs.append((group, f'CHAMP_{ident(group)}'))

    for group, texts in group_parties.items():
        files[f'{OUT_DIR}/{group}.asm'] = HEADER + "; Crystal Mirage's parties of this class: a Champion's, a boss's.\n\n" + '\n'.join(texts)

    text = HEADER + '; The bosses\' pools (random lists): a wildcard of party RUN_<NAME> draws from POOL_<NAME>.\n'
    for tag, name, entries in pools:
        text += f'\n\trandom_list POOL_{tag}\n'
        for s, ls in entries:
            text += f'\tmon 0, {s}\n' + ''.join(f'\t\t{l}\n' for l in ls)
        text += '\tend_random_list\n'
    files['game/data/run/boss_pools.asm'] = text
    files['game/data/run/boss_pool_pointers.asm'] = HEADER + ''.join(f'\tdw RandomList_POOL_{t}\n' for t, _, _ in pools)
    files['game/constants/boss_pool_constants.asm'] = HEADER + ''.join(f'const POOL_{t} ; {n}\'s pool (a Crystal Mirage boss)\n' for t, n, _ in pools)

    classes = class_names(repo)
    text = HEADER + '''; Crystal Mirage's bosses (engine/events/mirage_stops.asm, MirageLoadBoss).

MirageBosses:
; a boss type, the number of its bosses, then each one's class, its party, and TRUE if the
; next party is the same team with a Mega in the ace's place; -1 ends
'''
    for btype, rows in table.items():
        text += f'\tdb {btype}, {len(rows)}\n'
        for group, party, mega in rows:
            if group not in classes:
                errors.append(f'no trainer class found for group {group}')
                continue
            text += f'\tdb {classes[group]}, {party}, {"TRUE" if mega else "FALSE"}\n'
    text += '\tdb -1\n\nMirageChampions:\n; per Champion (wRunChampion): its class, its party\n\ttable_width 2\n'
    for group, party in champs:
        text += f'\tdb {classes.get(group, "?")}, {party}\n'
    text += '\tassert_table_length NUM_CHAMPIONS\n'
    files['game/data/run/bosses.asm'] = text

    # what this tool doesn't write
    consts = read(repo, 'constants/trainer_constants.asm')
    ptext = read(repo, PARTIES)
    for group in group_parties:
        if f'INCLUDE "{OUT_DIR}/{group}.asm"' not in ptext:
            errors.append(f'{PARTIES}: no INCLUDE of {OUT_DIR}/{group}.asm')
    for rows in table.values():
        for _, party, mega in rows:
            for p in [party] + ([party + '_MEGA'] if mega else []):
                if not re.search(rf'^\s*const {p}\b', consts, re.M):
                    errors.append(f'constants/trainer_constants.asm: no const {p}')
    return files, errors


def class_names(repo):
    """{group label: its trainer class constant}, by the order of the groups and the classes."""
    consts = read(repo, 'constants/trainer_constants.asm')
    classes = re.findall(r'^\s*trainerclass (\w+)', consts, re.M)[1:]  # without TRAINER_NONE
    groups = re.findall(r'^\s*dba (\w+)Group', read(repo, 'data/trainers/party_pointers.asm'), re.M)
    return dict(zip(groups, classes))


def main():
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    repo = args[0] if args else '.'
    files, errors = build(repo)
    stale = []
    for path, text in sorted(files.items()):
        full = os.path.join(repo, path)
        old = open(full, 'rb').read().decode('utf-8') if os.path.exists(full) else None
        if old != text:
            stale.append(path)
            if '--check' not in sys.argv:
                os.makedirs(os.path.dirname(full), exist_ok=True)
                with open(full, 'wb') as f:
                    f.write(text.encode('utf-8'))
    for e in errors:
        print('error:', e)
    if '--check' in sys.argv:
        for p in stale:
            print('out of date:', p)
        sys.exit(1 if stale or errors else 0)
    print(f'{len(files)} files, {len(stale)} written')
    sys.exit(1 if errors else 0)


if __name__ == '__main__':
    main()
