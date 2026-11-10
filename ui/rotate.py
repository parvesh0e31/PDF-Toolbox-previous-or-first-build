
from PySide6.QtWidgets import (
    QFileDialog, QMessageBox, QInputDialog
)

from core.rotate_pdf import rotate_pdf
from core.page_utils import parse_page_numbers, open_pdf


def open_rotate_dialog(parent):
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

    angle, accepted = QInputDialog.getItem(
        parent,
        "Rotate PDF",
        "Choose rotation:",
        ["90° clockwise", "180°", "270° clockwise"],
        0,
        False
    )
    if not accepted:
        return

    angle_value = {
        "90° clockwise": 90,
        "180°": 180,
        "270° clockwise": 270
    }[angle]

    pages_text, accepted = QInputDialog.getText(
        parent,
        "Select Pages",
        f"Enter page numbers separated by commas (1–{total}).\n"
        "Leave blank to rotate all pages:"
    )
    if not accepted:
        return

    try:
        selected_pages = (
            parse_page_numbers(pages_text, total)
            if pages_text.strip() else None
        )
    except Exception as error:
        QMessageBox.warning(parent, "Invalid Pages", str(error))
        return

    output_file, _ = QFileDialog.getSaveFileName(
        parent, "Save Rotated PDF", "rotated.pdf", "PDF Files (*.pdf)"
    )
    if not output_file:
        return

    if not output_file.lower().endswith(".pdf"):
        output_file += ".pdf"

    try:
        result = rotate_pdf(
            input_file, output_file, angle_value, selected_pages
        )
        QMessageBox.information(
            parent, "Success", f"PDF rotated successfully!\n{result}"
        )
    except Exception as error:
        QMessageBox.critical(parent, "Rotation Error", str(error))
