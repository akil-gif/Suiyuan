"""Retrieve original CC0 Poly Haven PBR maps. No image processing."""
import subprocess,json,hashlib,concurrent.futures as cf,pathlib
out=pathlib.Path("game/textures")
out.mkdir(exist_ok=True)
def get(url,path):
    subprocess.run(["curl.exe","--silent","--show-error","--fail","--location","--max-time","70","--retry","2","-A","SuiyuanLocalGodotPrototype/0.1",url,"-o",str(path)],check=True)
def load(name):
    target=pathlib.Path("tools", name+".json")
    if not target.is_file():get("https://api.polyhaven.com/files/"+name,target)
    return json.loads(target.read_text(encoding="utf-8"))
def fetch(args):
    name,sz,kind,data=args
    item=data[kind][sz]["jpg"]
    path=out/(name+"_"+kind+".jpg")
    if not path.exists():get(item["url"],path)
    assert hashlib.md5(path.read_bytes()).hexdigest()==item["md5"],str(path)
    print(path, path.stat().st_size,flush=True)
with cf.ThreadPoolExecutor(5) as pool:
    names="snow_03 asphalt_snow weathered_brown_planks rusty_painted_metal concrete_wall_004 rough_wood denim_fabric_06 worn_corrugated_iron brick_wall_07 rust_coarse_01 metal_plate_02 poly_wool_herringbone brown_leather red_brick_plaster_patch_02 wool_boucle rock_face_03 farm_soil anti_skid_tiles concrete_floor_worn_02 metal_grate_rusty".split()
    sources=list(pool.map(load,names))
    args=[(n,"2k" if n in names[:2] or n=="rough_wood" else "1k",k,m) for n,m in zip(names,sources) for k in ("Diffuse","nor_gl","Rough") if k in m]
    args.extend(("rough_wood","2k",k,sources[names.index("rough_wood")]) for k in ("Displacement","AO"))
    for f in cf.as_completed(pool.submit(fetch,a) for a in args):
        try:f.result()
        except Exception as x:print(x)
