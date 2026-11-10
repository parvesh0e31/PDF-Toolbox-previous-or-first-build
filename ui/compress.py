
from PySide6.QtWidgets import (
    QFileDialog,
    QMessageBox
)

from core.compress_pdf import compress_pdf


def open_compress_dialog(parent):

    file, _ = QFileDialog.getOpenFileName(
        parent,
        "Select PDF",
        "",
        "PDF Files (*.pdf)"
    )

    if not file:
        return

    output, _ = QFileDialog.getSaveFileName(
        parent,
        "Save Compressed PDF",
        "compressed.pdf",
        "PDF Files (*.pdf)"
    )

    if not output:
        return

    if not output.lower().endswith(".pdf"):
        output += ".pdf"

    try:
        result = compress_pdf(file, output)

        QMessageBox.information(
            parent,
            "Compression Complete",
            f"Original: {result['original_size'] / 1024:.2f} KB\n"
            f"New: {result['compressed_size'] / 1024:.2f} KB\n"
            f"Saved: {result['saved_bytes'] / 1024:.2f} KB\n"
            f"Reduction: {result['percentage']:.2f}%"
        )

    except Exception as error:
        QMessageBox.critical(
            parent,
            "Compression Error",
            str(error)
        )
