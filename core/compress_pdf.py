
from pathlib import Path
from pypdf import PdfReader, PdfWriter


def compress_pdf(input_file, output_file):

    input_path = Path(input_file).resolve()
    output_path = Path(output_file).resolve()

    if not input_path.is_file():
        raise FileNotFoundError("PDF file not found.")

    if input_path == output_path:
        raise ValueError("Choose a different output file.")

    reader = PdfReader(str(input_path))

    if reader.is_encrypted:
        raise ValueError("Encrypted PDFs are not supported.")

    writer = PdfWriter()

    try:
        writer.append(reader)

        for page in writer.pages:
            page.compress_content_streams(level=9)

        with output_path.open("wb") as pdf:
            writer.write(pdf)

    finally:
        writer.close()

    original_size = input_path.stat().st_size
    compressed_size = output_path.stat().st_size

    return {
        "original_size": original_size,
        "compressed_size": compressed_size,
        "saved_bytes": original_size - compressed_size,
        "percentage": (
            (original_size - compressed_size) / original_size * 100
        ) if original_size else 0
    }
