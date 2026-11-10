
from pathlib import Path


def is_valid_pdf(file_path):

    path = Path(file_path)

    return (
        path.exists()
        and path.is_file()
        and path.suffix.lower() == ".pdf"
    )
