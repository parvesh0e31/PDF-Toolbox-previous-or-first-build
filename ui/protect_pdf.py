
from PySide6.QtWidgets import (
    QFileDialog,
    QMessageBox,
    QInputDialog,
    QLineEdit,
)

from core.protect_pdf import protect_pdf


def open_protect_pdf_dialog(parent):
    input_file, _ = QFileDialog.getOpenFileName(
        parent,
        "Select PDF to Protect",
        "",
        "PDF Files (*.pdf)"
    )

    if not input_file:
        return

    password, accepted = QInputDialog.getText(
        parent,
        "Protect PDF",
        "Enter a password (minimum 8 characters):",
        QLineEdit.EchoMode.Password
    )

    if not accepted:
        return

    confirm_password, accepted = QInputDialog.getText(
        parent,
        "Confirm Password",
        "Re-enter your password:",
        QLineEdit.EchoMode.Password
    )

    if not accepted:
        return

    if password != confirm_password:
        QMessageBox.warning(
            parent,
            "Password Mismatch",
            "The passwords do not match."
        )
        return

    output_file, _ = QFileDialog.getSaveFileName(
        parent,
        "Save Protected PDF",
        "protected.pdf",
        "PDF Files (*.pdf)"
    )

    if not output_file:
        return

    if not output_file.lower().endswith(".pdf"):
        output_file += ".pdf"

    try:
        result = protect_pdf(input_file, output_file, password)

        QMessageBox.information(
            parent,
            "Success",
            f"PDF protected successfully with AES-256 encryption!\n\n"
            f"Saved at:\n{result}"
        )

    except Exception as error:
        QMessageBox.critical(
            parent,
            "Protection Error",
            str(error)
        )
