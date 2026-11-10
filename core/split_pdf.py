
from pathlib import Path
from pypdf import PdfReader, PdfWriter


def split_pdf(input_file, output_folder):

    input_path = Path(input_file)
    output_path = Path(output_folder)

    if not input_path.is_file():
        raise FileNotFoundError("PDF file not found.")

    output_path.mkdir(parents=True, exist_ok=True)

    reader = PdfReader(str(input_path))

    if reader.is_encrypted:
        raise ValueError("Encrypted PDFs are not supported.")

    if len(reader.pages) == 0:
        raise ValueError("PDF contains no pages.")

    created_files = []

    for index, page in enumerate(reader.pages, start=1):

        writer = PdfWriter()

        try:
            writer.add_page(page)

            destination = (
                output_path /
                f"{input_path.stem}_page_{index:03}.pdf"
            )

            counter = 1

            while destination.exists():
                destination = (
                    output_path /
                    f"{input_path.stem}_page_{index:03}_{counter}.pdf"
                )
                counter += 1

            with destination.open("wb") as pdf:
                writer.write(pdf)

            created_files.append(str(destination))

        finally:
            writer.close()

    return created_files
