
from pathlib import Path
from pypdf import PdfReader


def validate_pdf(input_file, output_file):
    # Accept both file paths and file objects.
    if hasattr(input_file, "name"):
        input_file = input_file.name

    input_path = Path(input_file).expanduser().resolve()
    output_path = Path(output_file).expanduser().resolve()

    if not input_path.is_file():
        raise FileNotFoundError(f"PDF file not found: {input_path}")

    if input_path.suffix.lower() != ".pdf":
        raise ValueError("Input must be a PDF file.")

    if output_path.suffix.lower() != ".pdf":
        raise ValueError("Output must have a PDF extension.")

    if input_path == output_path:
        raise ValueError("Input and output files must be different.")

    output_path.parent.mkdir(parents=True, exist_ok=True)

    return input_path, output_path


def parse_page_numbers(page_text, total_pages):
    try:
        pages = [
            int(value.strip())
            for value in page_text.split(",")
            if value.strip()
        ]
    except ValueError:
        raise ValueError("Enter page numbers separated by commas.")

    if not pages:
        raise ValueError("Enter at least one page number.")

    if len(pages) != len(set(pages)):
        raise ValueError("Duplicate page numbers are not allowed.")

    if any(page < 1 or page > total_pages for page in pages):
        raise ValueError(
            f"Page numbers must be between 1 and {total_pages}."
        )

    return pages


def open_pdf(input_path):
    # Accept both paths and file objects.
    if hasattr(input_path, "read"):
        reader = PdfReader(input_path)
    else:
        reader = PdfReader(str(input_path))

    if reader.is_encrypted:
        raise ValueError(
            "Encrypted PDFs are not supported in this operation."
        )

    if len(reader.pages) == 0:
        raise ValueError("PDF contains no pages.")

    return reader
