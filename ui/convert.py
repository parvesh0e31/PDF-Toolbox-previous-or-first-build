
from PySide6.QtWidgets import (
    QFileDialog,
    QMessageBox,
    QInputDialog
)

from core.convert_pdf import pdf_to_images


def open_convert_dialog(parent):

    file, _ = QFileDialog.getOpenFileName(
        parent,
        "Select PDF",
        "",
        "PDF Files (*.pdf)"
    )

    if not file:
        return

    image_format, accepted = QInputDialog.getItem(
        parent,
        "Image Format",
        "Choose output format:",
        ["PNG", "JPEG"],
        0,
        False
    )

    if not accepted:
        return

    dpi, accepted = QInputDialog.getInt(
        parent,
        "Image Resolution",
        "Choose DPI (72–600):",
        150,
        72,
        600,
        1
    )

    if not accepted:
        return

    folder = QFileDialog.getExistingDirectory(
        parent,
        "Choose Output Folder"
    )

    if not folder:
        return

    try:
        result = pdf_to_images(
            file,
            folder,
            image_format,
            dpi
        )

        QMessageBox.information(
            parent,
            "Conversion Complete",
            f"Successfully converted {len(result)} pages!\n\n"
            f"Format: {image_format}\n"
            f"Resolution: {dpi} DPI\n"
            f"Output: {folder}"
        )

    except Exception as error:
        QMessageBox.critical(
            parent,
            "Conversion Error",
            str(error)
        )
