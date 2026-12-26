"""Run with Python, pillow, numpy and onnxruntime; pass local photos as arguments."""
from pathlib import Path
import sys
import numpy as np
import onnxruntime as ort
from PIL import Image, ImageOps

session = ort.InferenceSession("android/app/src/main/assets/u2netp.onnx")
for path in sys.argv[1:]:
    image = ImageOps.exif_transpose(Image.open(path)).convert("RGB")
    image.thumbnail((2048,2048))
    x = np.asarray(image.resize((320,320)), dtype=np.float32)
    x /= max(x.max(),1)
    x -= [.485,.456,.406]
    x /= [.229,.224,.225]
    mask = session.run([session.get_outputs()[0].name],
                       {session.get_inputs()[0].name:x.transpose(2,0,1)[None]})[0].squeeze()
    assert mask.shape == (320,320) and np.ptp(mask) > .05
    alpha = np.clip(((mask-mask.min())/np.ptp(mask)-.25)*510,0,255)
    image.putalpha(Image.fromarray(alpha.astype("uint8")).resize(image.size))
    print(Path(path).name, image.size, image.getbbox(), image.getextrema()[3])
    image.save(path+".cut.png")
