
from pypdf import PdfReader, PdfWriter
from core.page_utils import validate_pdf, open_pdf


def rotate_pdf(input_file, output_file, angle, selected_pages=None):
    if angle not in (90, 180, 270):
        raise ValueError("Angle must be 90, 180, or 270 degrees.")

    input_path, output_path = validate_pdf(input_file, output_file)

    writer = PdfWriter()

    try:
        with input_path.open("rb") as source:
            reader = open_pdf(input_path)

            if selected_pages is not None:
                if any(
                    page < 1 or page > len(reader.pages)
                    for page in selected_pages
                ):
                    raise ValueError("Invalid selected page number.")

            for index, page in enumerate(reader.pages, start=1):
                writer.add_page(page)

                if selected_pages is None or index in selected_pages:
                    writer.pages[-1].rotate(angle)

            with output_path.open("wb") as destination:
                writer.write(destination)

    finally:
        writer.close()

    return str(output_path)
