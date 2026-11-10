
from PySide6.QtWidgets import (
    QFileDialog, QMessageBox, QInputDialog
)

from core.reorder_pages import reorder_pages
from core.page_utils import open_pdf


def open_reorder_pages_dialog(parent):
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

    order_text, accepted = QInputDialog.getText(
        parent,
        "Reorder Pages",
        f"Enter all {total} page numbers in the new order.\n"
        "Example for 3 pages: 3,1,2"
    )
    if not accepted:
        return

    try:
        new_order = [
            int(value.strip())
            for value in order_text.split(",")
            if value.strip()
        ]
    except ValueError:
        QMessageBox.warning(
            parent, "Invalid Order", "Use numbers separated by commas."
        )
        return

    output_file, _ = QFileDialog.getSaveFileName(
        parent, "Save Reordered PDF", "reordered.pdf",
        "PDF Files (*.pdf)"
    )
    if not output_file:
        return

    if not output_file.lower().endswith(".pdf"):
        output_file += ".pdf"

    try:
        result = reorder_pages(input_file, output_file, new_order)
        QMessageBox.information(
            parent, "Success", f"Pages reordered successfully!\n{result}"
        )
    except Exception as error:
        QMessageBox.critical(parent, "Reorder Error", str(error))
