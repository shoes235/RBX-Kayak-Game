from pathlib import Path
from PIL import Image
import base64, subprocess, sys

folder = Path(sys.argv[1])
names = sys.argv[3:]
size = 256
columns = 4
sheet = Image.new("RGBA", (columns*size, ((len(names)+columns-1)//columns)*size))
for i,name in enumerate(names):
    encoded = (folder / (name + ".zst.b64")).read_bytes()
    raw = subprocess.run(["zstd", "-dc"], input=base64.b64decode(encoded), stdout=subprocess.PIPE, check=True).stdout
    if len(raw) != size*size*3:
        raise ValueError(f"{name} has an invalid RGB buffer length")
    frame = Image.frombytes("RGB",(size,size),raw)
    sheet.paste(frame, ((i%columns)*size,(i//columns)*size))
sheet.save(sys.argv[2])
