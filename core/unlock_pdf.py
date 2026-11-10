
from pathlib import Path
from pypdf import PdfReader, PdfWriter


def unlock_pdf(input_file, output_file, password):
    input_path = Path(input_file).resolve()
    output_path = Path(output_file).resolve()

    if not input_path.is_file():
        raise FileNotFoundError("PDF file not found.")

    if input_path.suffix.lower() != ".pdf":
        raise ValueError("Input must be a PDF.")

    if output_path.suffix.lower() != ".pdf":
        raise ValueError("Output must have a PDF extension.")

    if input_path == output_path:
        raise ValueError("Choose a different output file.")

    if not password:
        raise ValueError("Enter the PDF password.")

    writer = PdfWriter()

    try:
        with input_path.open("rb") as source:
            reader = PdfReader(source)

            if not reader.is_encrypted:
                raise ValueError("This PDF is not password protected.")

            result = reader.decrypt(password)

            if not result:
                raise ValueError("Incorrect PDF password.")

            if len(reader.pages) == 0:
                raise ValueError("PDF contains no pages.")

            writer.append(reader)

            with output_path.open("wb") as destination:
                writer.write(destination)

    finally:
        writer.close()

    return str(output_path)
