
from pypdf import PdfWriter
from core.page_utils import validate_pdf, open_pdf


def extract_pages(input_file, output_file, pages_to_extract):
    input_path, output_path = validate_pdf(input_file, output_file)

    writer = PdfWriter()

    try:
        with input_path.open("rb") as source:
            reader = open_pdf(source)

            total_pages = len(reader.pages)

            if not pages_to_extract:
                raise ValueError("Select pages to extract.")

            if len(pages_to_extract) != len(set(pages_to_extract)):
                raise ValueError("Duplicate page numbers are not allowed.")

            if any(
                page < 1 or page > total_pages
                for page in pages_to_extract
            ):
                raise ValueError("Invalid page number.")

            for page_number in pages_to_extract:
                writer.add_page(reader.pages[page_number - 1])

            with output_path.open("wb") as destination:
                writer.write(destination)

    finally:
        writer.close()

    return str(output_path)
