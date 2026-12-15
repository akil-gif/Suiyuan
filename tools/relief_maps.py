"""Acquire only missing non-colour channels, checking against local source manifests."""
from get_hd import asset,fetch,OUT
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
import hashlib,json
wanted={}
for name in ('rough_wood','weathered_brown_planks','brick_wall_07','red_brick_plaster_patch_02',
             'worn_cracked_plaster','snow_03','snow_02','rusty_painted_metal','asphalt_snow','road_damaged','wool_boucle'):
    metadata=asset(name)
    for channel in ('Displacement','AO','Rough'):
        if channel not in metadata:continue
        key=name+'_'+channel+'.jpg'
        if channel=='Rough' and (OUT/key).exists():continue
        if channel=='Displacement' and (OUT/key).exists():continue
        size='2k' if channel!='AO' else '1k'
        if size not in metadata[channel] or 'jpg' not in metadata[channel][size]:
            size='1k'
        wanted[key]=metadata[channel][size]['jpg']
out=OUT/'relief.json'
if out.exists():wanted={**json.loads(out.read_text(encoding='utf8')),**wanted}
out.write_text(json.dumps(wanted,indent=2),encoding='utf8')
with ThreadPoolExecutor(3) as pool:
    tasks=[pool.submit(fetch,job) for job in wanted.items()]
    for task in tasks:task.result()
assert all(hashlib.md5((OUT/f).read_bytes()).hexdigest()==v['md5'] for f,v in wanted.items())
print('Verified relief channels',len(wanted))
