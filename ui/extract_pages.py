
from PySide6.QtWidgets import (
    QFileDialog, QMessageBox, QInputDialog
)

from core.extract_pages import extract_pages
from core.page_utils import parse_page_numbers, open_pdf


def open_extract_pages_dialog(parent):
    input_file, _ = QFileDialog.getOpenFileName(
        parent, "Select PDF", "", "PDF Files (*.pdf)"
    )
    if not input_file:
        return

    try:
        with open(input_file, "rb") as source:
            reader = open_pdf(source)
            total = len(reader.pages)
    except Exception as error:
        QMessageBox.critical(parent, "PDF Error", str(error))
        return

    pages_text, accepted = QInputDialog.getText(
        parent,
        "Extract Pages",
        f"Enter page numbers to extract (1–{total}).\nExample: 1,3,5"
    )
    if not accepted:
        return

    try:
        pages = parse_page_numbers(pages_text, total)
    except Exception as error:
        QMessageBox.warning(parent, "Invalid Pages", str(error))
        return

    output_file, _ = QFileDialog.getSaveFileName(
        parent, "Save Extracted PDF", "extracted_pages.pdf",
        "PDF Files (*.pdf)"
    )
    if not output_file:
        return

    if not output_file.lower().endswith(".pdf"):
        output_file += ".pdf"

    try:
        result = extract_pages(input_file, output_file, pages)
        QMessageBox.information(
            parent,
            "Success",
            f"{len(pages)} page(s) extracted successfully!\n{result}"
        )
    except Exception as error:
        QMessageBox.critical(parent, "Extraction Error", str(error))
