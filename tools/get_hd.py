"""Fetch the original HD distribution maps using the local Poly Haven metadata."""
import concurrent.futures
import hashlib
import json
from pathlib import Path
import subprocess


OUT = Path("tools/hd")
OUT.mkdir(parents=True,exist_ok=True)
HERO = {"rough_wood", "asphalt_snow", "snow_03", "metal_plate_02", "brick_wall_07"}
SECONDARY = set(("worn_corrugated_iron weathered_brown_planks red_brick_plaster_patch_02 "
                 "rust_coarse_01 wool_boucle poly_wool_herringbone brown_leather denim_fabric_06 "
                 "concrete_wall_004 concrete_floor_worn_02 metal_grate_rusty anti_skid_tiles "
                 "rock_face_03 farm_soil rusty_painted_metal").split())

STREET = {"snow_02","road_damaged","snow_05","concrete_slab_wall_02","painted_metal_shutter",
          "chipped_concrete","worn_cracked_plaster","concrete_pavement_03"}

def asset(name):
    src=Path("tools",name+".json")
    if not src.is_file():
        raw=subprocess.check_output(["curl.exe","--fail","--silent","--show-error","--location","--retry","3",
            "--max-time","45","--user-agent","SuiyuanLocalGodotPrototype/0.3","https://api.polyhaven.com/files/"+name])
        src.write_text(json.dumps(json.loads(raw)),encoding="utf8")
    return json.loads(src.read_text(encoding="utf-8"))

def fetch(task):
    name, expected = task
    target = OUT/name
    if not target.is_file() or hashlib.md5(target.read_bytes()).hexdigest() != expected["md5"]:
        pending=target.with_suffix(".part")
        print("retrieving",name,flush=True)
        subprocess.run(["curl.exe","--fail","--location","--silent","--show-error",
                        "--max-time","135","--retry","3","--retry-delay","2","--user-agent",
                        "SuiyuanLocalGodotPrototype/0.2",expected["url"],"-o",str(pending)],check=True)
        if hashlib.md5(pending.read_bytes()).hexdigest() != expected["md5"]:
            raise ValueError(name+" failed checksum")
        pending.replace(target)
    print(name,target.stat().st_size,flush=True)

if __name__=="__main__":
    tasks = []
    for name in sorted(HERO)+sorted(SECONDARY)+sorted(STREET):
        metadata = asset(name)
        for channel in ["Diffuse","nor_gl","Rough"]+(["Displacement"] if name in ("road_damaged","snow_05") else []):
            if channel not in metadata:continue
            size = "4k" if (name in HERO or name in ("road_damaged","snow_05","snow_02")) and channel in ("Diffuse","nor_gl") else "2k"
            if name in ["rough_wood","asphalt_snow","snow_03"] and size=="2k":continue
            if name in STREET and channel in ("Rough","Displacement"):size="1k"
            tasks.append((name+"_"+channel+".jpg",metadata[channel][size]["jpg"]))
    (OUT/"index.json").write_text(json.dumps(dict(tasks),indent=2),encoding="utf-8")
    failures=[]
    with concurrent.futures.ThreadPoolExecutor(3) as workers:
        for job in concurrent.futures.as_completed([workers.submit(fetch,t) for t in tasks]):
            if job.exception():failures.append(str(job.exception()))
    print(len(tasks)-len(failures),"verified files")
    if failures:raise SystemExit("\n".join(failures))
