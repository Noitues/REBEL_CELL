import numpy as np
from PIL import Image, ImageFilter, ImageEnhance

W, H = 1920, 1080
src = Image.open('D:/rc_art/art-pass/docs/concepts/round42_hq_room/hq_room.png').convert('RGB').resize((W, H), Image.LANCZOS)
a = np.asarray(src.convert('HSV')).astype(np.float32)
h, s, v = a[..., 0], a[..., 1], a[..., 2]
red = ((h < 12) | (h > 238)) & (s > 110)
a[..., 0] = np.where(red, 212, h)
a[..., 1] = np.where(red, s * .45, s)
a[..., 2] = np.where(red, v * .6, v)
img = Image.fromarray(a.clip(0, 255).astype(np.uint8), 'HSV').convert('RGB')
img = img.filter(ImageFilter.GaussianBlur(11))
img = ImageEnhance.Brightness(img).enhance(1.25)
arr = np.asarray(img).astype(np.float32)
yy, xx = np.mgrid[0:H, 0:W]
d = np.sqrt(((xx - W / 2) / (W / 2)) ** 2 + ((yy - H / 2) / (H / 2)) ** 2)
vig = np.clip(1.0 - 0.45 * np.clip(d - 0.35, 0, 1) ** 1.3 * 1.4, 0.25, 1.0)
arr = arr * vig[..., None]
Image.fromarray(arr.clip(0, 255).astype(np.uint8), 'RGB').save('assets/b_hq/op_pick_bg.jpg', quality=88)
print('ok')
