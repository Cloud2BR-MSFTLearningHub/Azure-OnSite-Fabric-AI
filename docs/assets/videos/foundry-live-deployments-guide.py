from pathlib import Path

import imageio
from PIL import Image, ImageDraw, ImageFont


ASSETS = Path(__file__).resolve().parents[1]
OUTPUT = Path(__file__).with_name("foundry-live-deployments-guide.mp4")
WIDTH = 1280
HEIGHT = 720
FPS = 30
SECONDS_PER_CHAPTER = 6


def font(size, bold=False):
    names = (
        "C:/Windows/Fonts/segoeuib.ttf",
        "C:/Windows/Fonts/segoeui.ttf",
    )
    for name in names:
        path = Path(name)
        if path.exists() and (bold or "segoeui.ttf" in name):
            return ImageFont.truetype(str(path), size)
    return ImageFont.load_default()


def fit_image(image, box):
    image.thumbnail(box, Image.Resampling.LANCZOS)
    canvas = Image.new("RGB", box, (12, 18, 28))
    canvas.paste(
        image,
        ((box[0] - image.width) // 2, (box[1] - image.height) // 2),
    )
    return canvas


def make_slide(title, subtitle, image_name=None):
    slide = Image.new("RGB", (WIDTH, HEIGHT), (12, 18, 28))
    draw = ImageDraw.Draw(slide)
    draw.rectangle((0, 0, WIDTH, 104), fill=(16, 51, 63))
    draw.text((56, 24), title, fill=(245, 250, 252), font=font(38, bold=True))
    draw.text((58, 72), subtitle, fill=(146, 220, 208), font=font(22))

    if image_name:
        source = ASSETS / "images" / image_name
        if source.exists():
            image = Image.open(source).convert("RGB")
            image = fit_image(image, (1168, 568))
            slide.paste(image, (56, 128))

    return slide


slides = [
    make_slide(
        "Trusted Data Foundation to Governed AI",
        "Architecture overview",
        "enterprise-data-to-ai-agents.png",
    ),
    make_slide(
        "Fabric, Foundry, and the Live Demo",
        "Bronze / Silver / Gold, semantic model, report, and data agent",
        "fabric-ai-demo-live-architecture.png",
    ),
    make_slide(
        "Identity and Network Security",
        "Private endpoints, DNS, Azure RBAC, RLS, and Zero Trust boundaries",
        "security-architecture.png",
    ),
    make_slide(
        "Infrastructure Inventory",
        "Azure resource group: Foundry, Fabric, Purview, dependencies, and private networking",
        "rg-fabric-ai-foundry-resource-visualizer.png",
    ),
]

writer = imageio.get_writer(
    str(OUTPUT),
    format="FFMPEG",
    fps=FPS,
    codec="libx264",
    pixelformat="yuv420p",
    output_params=["-movflags", "+faststart"],
)
try:
    for slide in slides:
        frame = __import__("numpy").asarray(slide)
        for _ in range(SECONDS_PER_CHAPTER * FPS):
            writer.append_data(frame)
finally:
    writer.close()

print(OUTPUT)
