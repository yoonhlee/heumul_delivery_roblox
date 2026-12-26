#!/usr/bin/env python3
"""로블록스 공식 문서(Roblox/creator-docs)의 엔진 레퍼런스에서 에뮬레이터가 쓸 api.json을 뽑는다.
   python3 gen_api.py <creator-docs 경로>/content/en-us/reference/engine > api.json"""
import sys, glob, os, json, yaml
from concurrent.futures import ProcessPoolExecutor
L = getattr(yaml, 'CSafeLoader', yaml.SafeLoader)
def cls(f):
    d = yaml.load(open(f, encoding='utf-8'), Loader=L); n = d['name']; short = lambda s: s.split('.')[-1].split(':')[-1]
    tags = lambda x: x.get('tags') or []
    P = {}
    for p in d.get('properties') or []:
        s = p.get('security') or {}; ro = 'ReadOnly' in tags(p); w = s.get('write') if isinstance(s, dict) else s; r = s.get('read') if isinstance(s, dict) else s
        P[short(p['name'])] = [p['type'], 1 if ro else 0, 0 if w in (None, 'None') else 1, 0 if r in (None, 'None') else 1, 1 if ('NotScriptable' in tags(p) or 'Hidden' in tags(p)) else 0]
    M = {}
    for m in d.get('methods') or []:
        s = m.get('security'); M[short(m['name'])] = [[[a['name'], a['type'], 0 if a.get('default') in (None, '') else 1] for a in (m.get('parameters') or [])], 0 if s in (None, 'None') else 1, 1 if 'Deprecated' in tags(m) else 0, 1 if 'Yields' in tags(m) else 0]
    E = {short(e['name']): 0 if e.get('security') in (None, 'None') else 1 for e in d.get('events') or []}
    C = [short(c['name']) for c in d.get('callbacks') or []]
    return n, {'inherits': d.get('inherits') or [], 'tags': tags(d), 'p': P, 'm': M, 'e': E, 'c': C}
def enm(f):
    d = yaml.load(open(f, encoding='utf-8'), Loader=L); return d['name'], {i['name']: i['value'] for i in d.get('items') or []}
if __name__ == '__main__':
    root = sys.argv[1]
    with ProcessPoolExecutor() as ex:
        C = dict(ex.map(cls, sorted(glob.glob(root + '/classes/*.yaml')), chunksize=16)); E = dict(ex.map(enm, sorted(glob.glob(root + '/enums/*.yaml')), chunksize=32))
    E['FontWeight'] = dict(Thin=100, ExtraLight=200, Light=300, Regular=400, Medium=500, SemiBold=600, Bold=700, ExtraBold=800, Heavy=900)  # 문서 yaml에 빠져 있다
    json.dump({'version': open(root + '/STUDIO_VERSION').read().strip(), 'classes': C, 'enums': E}, sys.stdout, ensure_ascii=False, separators=(',', ':'))
