
from pypdf import PdfWriter
from core.page_utils import validate_pdf, open_pdf


def delete_pages(input_file, output_file, pages_to_delete):
    input_path, output_path = validate_pdf(input_file, output_file)

    writer = PdfWriter()

    try:
        with input_path.open("rb") as source:
            reader = open_pdf(source)

            total_pages = len(reader.pages)

            if not pages_to_delete:
                raise ValueError("Select pages to delete.")

            if len(pages_to_delete) != len(set(pages_to_delete)):
                raise ValueError("Duplicate page numbers are not allowed.")

            if any(
                page < 1 or page > total_pages
                for page in pages_to_delete
            ):
                raise ValueError("Invalid page number.")

            if len(pages_to_delete) >= total_pages:
                raise ValueError("You cannot delete every page.")

            for index, page in enumerate(reader.pages, start=1):
                if index not in pages_to_delete:
                    writer.add_page(page)

            with output_path.open("wb") as destination:
                writer.write(destination)

    finally:
        writer.close()

    return str(output_path)
