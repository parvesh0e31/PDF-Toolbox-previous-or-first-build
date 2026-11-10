
from pathlib import Path
from pypdf import PdfWriter


def merge_pdfs(input_files, output_file):

    output_path = Path(output_file).resolve()
    input_paths = [Path(f).resolve() for f in input_files]

    if len(input_paths) < 2:
        raise ValueError("Select at least two PDF files.")

    if output_path in input_paths:
        raise ValueError("Output cannot be an input file.")

    writer = PdfWriter()

    try:
        for file in input_paths:
            if not file.is_file() or file.suffix.lower() != ".pdf":
                raise ValueError(f"Invalid PDF file: {file}")

            writer.append(str(file))

        with output_path.open("wb") as pdf:
            writer.write(pdf)

    finally:
        writer.close()

    return str(output_path)
