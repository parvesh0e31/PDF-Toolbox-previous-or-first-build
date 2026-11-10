
from pathlib import Path

from pdf_edit_engine import find, replace


def find_text_matches(pdf_path, text):
    """Find occurrences of text in a PDF."""
    path = Path(pdf_path).expanduser()

    if not path.is_file():
        raise FileNotFoundError(f"PDF not found: {path}")

    if not text or not text.strip():
        raise ValueError("Search text cannot be empty.")

    return find(str(path), text)


def replace_existing_text(pdf_path, match, new_text, output_path):
    """Replace an existing PDF text match."""
    source = Path(pdf_path).expanduser().resolve()
    destination = Path(output_path).expanduser().resolve()

    if not source.is_file():
        raise FileNotFoundError(f"PDF not found: {source}")

    if source == destination:
        raise ValueError("Input and output PDF must be different.")

    if not new_text or not new_text.strip():
        raise ValueError("Replacement text cannot be empty.")

    destination.parent.mkdir(parents=True, exist_ok=True)

    return replace(
        str(source),
        match,
        new_text,
        str(destination)
    )
