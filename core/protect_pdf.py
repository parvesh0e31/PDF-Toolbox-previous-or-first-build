
from pathlib import Path
from pypdf import PdfReader, PdfWriter


def protect_pdf(input_file, output_file, password):

    if not password:
        raise ValueError("Password cannot be empty.")

    input_path = Path(input_file).resolve()
    output_path = Path(output_file).resolve()

    if not input_path.is_file():
        raise FileNotFoundError("PDF file not found.")

    if input_path == output_path:
        raise ValueError("Choose a different output file.")

    reader = PdfReader(str(input_path))

    if reader.is_encrypted:
        raise ValueError("Input PDF is already encrypted.")

    writer = PdfWriter()

    try:
        writer.append(reader)
        writer.encrypt(password)

        with output_path.open("wb") as pdf:
            writer.write(pdf)

    finally:
        writer.close()

    return str(output_path)
