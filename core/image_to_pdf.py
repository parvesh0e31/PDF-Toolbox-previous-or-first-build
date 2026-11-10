
from pathlib import Path
from PIL import Image


def images_to_pdf(input_files, output_file):

    if not input_files:
        raise ValueError("Select at least one image.")

    output_path = Path(output_file).resolve()

    input_paths = [Path(file).resolve() for file in input_files]

    if output_path in input_paths:
        raise ValueError("Output cannot overwrite an input image.")

    if output_path.suffix.lower() != ".pdf":
        raise ValueError("Output must have a PDF extension.")

    images = []

    try:
        for file in input_paths:

            if not file.is_file():
                raise FileNotFoundError(f"Image not found: {file}")

            with Image.open(file) as source:
                source.load()
                images.append(source.convert("RGB"))

        images[0].save(
            output_path,
            "PDF",
            save_all=True,
            append_images=images[1:]
        )

    finally:
        for image in images:
            image.close()

    return str(output_path)
