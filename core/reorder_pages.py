
from pypdf import PdfWriter
from core.page_utils import validate_pdf, open_pdf


def reorder_pages(input_file, output_file, new_order):
    input_path, output_path = validate_pdf(input_file, output_file)

    writer = PdfWriter()

    try:
        with input_path.open("rb") as source:
            reader = open_pdf(source)

            total_pages = len(reader.pages)

            if len(new_order) != total_pages:
                raise ValueError(
                    f"Enter all {total_pages} page numbers."
                )

            if sorted(new_order) != list(range(1, total_pages + 1)):
                raise ValueError(
                    "Each page number must appear exactly once."
                )

            for page_number in new_order:
                writer.add_page(reader.pages[page_number - 1])

            with output_path.open("wb") as destination:
                writer.write(destination)

    finally:
        writer.close()

    return str(output_path)
