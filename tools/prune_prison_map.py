"""Takes off the prison model (FREEMODELS/curated/prison_map.glb) what was asked to go: the grass
tufts of the ground (they read as white litter in the yards) and the bus parked through the east
wall, with its wheels. Every other node stays as it is.

  python tools/prune_prison_map.py
"""
import os, re, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from split_glb_pack import read_glb, write_glb, build

PATH = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                    "FREEMODELS", "curated", "prison_map.glb")
## The tufts, and the bus "003_1" (body, fittings) with its four wheels.
UNWANTED = re.compile(r"^(vegetation_ground\d+|SchoolBus(_Element)?003_1|Wheel[BF]L00[67]_1)_")
COUNT = 10


def main():
    j, binary = read_glb(PATH)
    root = j["nodes"][j["scenes"][0]["nodes"][0]]
    keep = [c for c in root["children"] if not UNWANTED.match(j["nodes"][c]["name"])]
    gone = len(root["children"]) - len(keep)
    assert gone == COUNT, "expected %d nodes to go, found %d" % (COUNT, gone)
    out, out_bin = build(j, binary, keep, root)
    write_glb(PATH, out, out_bin)
    print("removed %d nodes, kept %d, %d bytes" % (gone, len(keep), len(out_bin)))


if __name__ == "__main__":
    main()
