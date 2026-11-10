
from PySide6.QtWidgets import (
    QFileDialog,
    QMessageBox
)

from core.image_to_pdf import images_to_pdf


def open_image_to_pdf_dialog(parent):

    files, _ = QFileDialog.getOpenFileNames(
        parent,
        "Select Images",
        "",
        "Images (*.png *.jpg *.jpeg *.bmp *.tiff)"
    )

    if not files:
        return

    output, _ = QFileDialog.getSaveFileName(
        parent,
        "Save PDF",
        "images_combined.pdf",
        "PDF Files (*.pdf)"
    )

    if not output:
        return

    if not output.lower().endswith(".pdf"):
        output += ".pdf"

    try:
        result = images_to_pdf(files, output)

        QMessageBox.information(
            parent,
            "Conversion Complete",
            f"Successfully converted {len(files)} images!\n\n"
            f"Saved at:\n{result}"
        )

    except Exception as error:
        QMessageBox.critical(
            parent,
            "Conversion Error",
            str(error)
        )
