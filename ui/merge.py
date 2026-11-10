
from PySide6.QtWidgets import (
    QFileDialog,
    QMessageBox
)

from core.merge_pdf import merge_pdfs


def open_merge_dialog(parent):

    files, _ = QFileDialog.getOpenFileNames(
        parent,
        "Select PDF Files",
        "",
        "PDF Files (*.pdf)"
    )

    if len(files) < 2:
        return

    output, _ = QFileDialog.getSaveFileName(
        parent,
        "Save Merged PDF",
        "merged.pdf",
        "PDF Files (*.pdf)"
    )

    if not output:
        return

    if not output.lower().endswith(".pdf"):
        output += ".pdf"

    try:
        result = merge_pdfs(files, output)

        QMessageBox.information(
            parent,
            "Success",
            f"PDF files merged successfully!\n{result}"
        )

    except Exception as error:
        QMessageBox.critical(
            parent,
            "Merge Error",
            str(error)
        )
