
from PySide6.QtWidgets import (
    QFileDialog,
    QMessageBox
)

from core.split_pdf import split_pdf


def open_split_dialog(parent):

    file, _ = QFileDialog.getOpenFileName(
        parent,
        "Select PDF",
        "",
        "PDF Files (*.pdf)"
    )

    if not file:
        return

    folder = QFileDialog.getExistingDirectory(
        parent,
        "Choose Output Folder"
    )

    if not folder:
        return

    try:
        result = split_pdf(file, folder)

        QMessageBox.information(
            parent,
            "Split Complete",
            f"Successfully created {len(result)} PDF files."
        )

    except Exception as error:
        QMessageBox.critical(
            parent,
            "Split Error",
            str(error)
        )
