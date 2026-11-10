
from PySide6.QtWidgets import (
    QFileDialog,
    QMessageBox,
    QInputDialog,
    QLineEdit,
)

from core.unlock_pdf import unlock_pdf


def open_unlock_pdf_dialog(parent):
    input_file, _ = QFileDialog.getOpenFileName(
        parent,
        "Select Password-Protected PDF",
        "",
        "PDF Files (*.pdf)"
    )

    if not input_file:
        return

    password, accepted = QInputDialog.getText(
        parent,
        "Unlock PDF",
        "Enter the existing PDF password:",
        QLineEdit.EchoMode.Password
    )

    if not accepted:
        return

    if not password:
        QMessageBox.warning(
            parent,
            "Password Required",
            "Please enter the PDF password."
        )
        return

    output_file, _ = QFileDialog.getSaveFileName(
        parent,
        "Save Unlocked PDF",
        "unlocked.pdf",
        "PDF Files (*.pdf)"
    )

    if not output_file:
        return

    if not output_file.lower().endswith(".pdf"):
        output_file += ".pdf"

    try:
        result = unlock_pdf(input_file, output_file, password)

        QMessageBox.information(
            parent,
            "Success",
            f"PDF unlocked successfully!\n\nSaved at:\n{result}"
        )

    except Exception as error:
        QMessageBox.critical(
            parent,
            "Unlock Error",
            str(error)
        )
