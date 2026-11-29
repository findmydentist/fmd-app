#!/usr/bin/env python3
"""Gives the demo dentists the website's portraits (fmd-website/web/public), matched by the usual gender of
the (fictitious) first name. 13 portraits for ~95 dentists, so they repeat. Run after make_demo_data.mjs."""
import json, re, pathlib
from PIL import Image

WEB = pathlib.Path('../fmd-website/web/public')
FEMALE = ['aditi-sharma', 'ananya-gupta', 'deepa-krishnan', 'farah-khan', 'priyanka-shah',
          'dr-1', 'dr-3']
MALE = ['arjun-desai', 'imran-sheikh', 'karan-malhotra', 'nikhil-joshi', 'dr-2', 'dr-4']
# kavya-reddy and rohan-mehta carry stock-site watermarks: never copy them into this (public) repo.
SHE = set('''Aishwarya Ananya Anitha Anjali Anusha Aparna Asha Ayesha Bhavana Chaitra Deepa Deepika Divya Divyashree
Fathima Gayathri Jessy Kavitha Kavya Keerthana Lakshmi Lalrinpuii Meera Nandini Nazia Neha Pavithra Pooja Priya
Priyanka Ramya Rekha Ritu Shalini Sharon Sheetal Shilpa Shruti Sneha Sowmya Srividya Swathi Zoya Farah'''.split())

out = pathlib.Path('data/photos')
for old in out.glob('*.jpg'):
    old.unlink()
for name in FEMALE + MALE:
    src = next(p for p in (WEB / 'dentists-pics' / f'{name}.jpg', WEB / 'img' / f'{name}.png') if p.exists())
    im = Image.open(src).convert('RGB')
    im.thumbnail((640, 640))
    im.save(out / f'{name}.jpg', quality=80, optimize=True)

def first(name):
    return re.sub(r'^Dr\.?\s*', '', name).split()[0]

count = {True: 0, False: 0}
def portrait(name):
    she = first(name) in SHE
    pool = FEMALE if she else MALE
    count[she] += 1
    return pool[(count[she] - 1) % len(pool)]

d = json.load(open('data/dentists.json'))
for pid, p in sorted(d['profiles'].items()):
    url = f'asset:data/photos/{portrait(p["name"])}.jpg'
    p['photo_url'], p['has_photo'] = url, True
    d['cards'][pid]['photo_url'] = url
json.dump(d, open('data/dentists.json', 'w'), separators=(',', ':'), ensure_ascii=False)

a = json.load(open('data/accounts.json'))
for u in a['accounts']:
    if u.get('dentist_profile'):
        u['photo'] = {'Dr. Karthik Iyer': 'nikhil-joshi', 'Dr. Ananya Rao': 'ananya-gupta'}.get(u['full_name']) or portrait(u['full_name'])
        u.pop('photo_data', None)
for c in a['clinics']:
    for i in c['invitations']:
        i['email'] = i['email'].replace('@gmail.com', '@example.com')
json.dump(a, open('data/accounts.json', 'w'), indent=1, ensure_ascii=False)
print(len(d['profiles']), 'dentists;', sum(f.stat().st_size for f in out.glob('*.jpg')) // 1024, 'KB of photos')
