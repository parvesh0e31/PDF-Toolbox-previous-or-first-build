
from pathlib import Path
import pypdfium2 as pdfium


def pdf_to_images(input_file, output_folder, image_format="PNG", dpi=150):

    input_path = Path(input_file)
    output_path = Path(output_folder)

    if not input_path.is_file():
        raise FileNotFoundError("PDF file not found.")

    image_format = image_format.upper()

    if image_format not in ("PNG", "JPEG"):
        raise ValueError("Choose PNG or JPEG format.")

    if not 72 <= dpi <= 600:
        raise ValueError("DPI must be between 72 and 600.")

    output_path.mkdir(parents=True, exist_ok=True)

    pdf = pdfium.PdfDocument(str(input_path))
    created_files = []

    try:
        if len(pdf) == 0:
            raise ValueError("PDF contains no pages.")

        scale = dpi / 72

        for index in range(len(pdf)):

            page = pdf[index]

            try:
                bitmap = page.render(scale=scale)

                try:
                    image = bitmap.to_pil()

                    try:
                        extension = "jpg" if image_format == "JPEG" else "png"

                        destination = (
                            output_path /
                            f"{input_path.stem}_page_{index + 1:03}.{extension}"
                        )

                        counter = 1

                        while destination.exists():
                            destination = (
                                output_path /
                                f"{input_path.stem}_page_{index + 1:03}_{counter}.{extension}"
                            )
                            counter += 1

                        if image_format == "JPEG":
                            image = image.convert("RGB")
                            image.save(
                                destination,
                                "JPEG",
                                quality=90,
                                optimize=True
                            )
                        else:
                            image.save(
                                destination,
                                "PNG",
                                optimize=True
                            )

                        created_files.append(str(destination))

                    finally:
                        image.close()

                finally:
                    bitmap.close()

            finally:
                page.close()

    finally:
        pdf.close()

    return created_files
