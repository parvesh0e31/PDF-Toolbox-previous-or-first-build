
import sys
from pathlib import Path

from PySide6.QtWidgets import (
    QApplication,
    QMainWindow,
    QWidget,
    QVBoxLayout,
    QLabel,
    QPushButton,
    QFileDialog,
    QMessageBox,
)

from pypdf import PdfReader, PdfWriter


class PDFToolbox(QMainWindow):

    def __init__(self):
        super().__init__()

        self.setWindowTitle("PDF Toolbox")
        self.resize(700, 500)
        self.setMinimumSize(500, 400)

        central_widget = QWidget()
        self.setCentralWidget(central_widget)

        layout = QVBoxLayout(central_widget)
        layout.setSpacing(15)

        title = QLabel("PDF Toolbox")
        title.setStyleSheet(
            "font-size: 30px; font-weight: bold;"
        )

        subtitle = QLabel(
            "Your free PDF productivity toolkit"
        )

        merge_button = QPushButton("Merge PDF Files")
        merge_button.setMinimumHeight(50)
        merge_button.clicked.connect(self.merge_pdfs)

        split_button = QPushButton("Split PDF Pages")
        split_button.setMinimumHeight(50)
        split_button.clicked.connect(self.split_pdf)

        layout.addWidget(title)
        layout.addWidget(subtitle)
        layout.addSpacing(20)
        layout.addWidget(merge_button)
        layout.addWidget(split_button)
        layout.addStretch()

        footer = QLabel("PDF Toolbox | Version 0.2")
        layout.addWidget(footer)

    def merge_pdfs(self):

        files, _ = QFileDialog.getOpenFileNames(
            self,
            "Select PDF Files",
            "",
            "PDF Files (*.pdf)"
        )

        if len(files) < 2:
            return

        output, _ = QFileDialog.getSaveFileName(
            self,
            "Save Merged PDF",
            "merged.pdf",
            "PDF Files (*.pdf)"
        )

        if not output:
            return

        if not output.lower().endswith(".pdf"):
            output += ".pdf"

        if Path(output).resolve() in {
            Path(file).resolve() for file in files
        }:
            QMessageBox.warning(
                self,
                "Invalid Output",
                "Choose a different output file."
            )
            return

        writer = PdfWriter()

        try:
            for file in files:
                writer.append(file)

            with open(output, "wb") as pdf_file:
                writer.write(pdf_file)

            QMessageBox.information(
                self,
                "Success",
                "PDF files merged successfully!"
            )

        except Exception as error:
            QMessageBox.critical(
                self,
                "Merge Error",
                str(error)
            )

        finally:
            writer.close()

    def split_pdf(self):

        file, _ = QFileDialog.getOpenFileName(
            self,
            "Select PDF to Split",
            "",
            "PDF Files (*.pdf)"
        )

        if not file:
            return

        output_folder = QFileDialog.getExistingDirectory(
            self,
            "Choose Output Folder"
        )

        if not output_folder:
            return

        try:
            reader = PdfReader(file)

            if reader.is_encrypted:
                QMessageBox.warning(
                    self,
                    "Encrypted PDF",
                    "This PDF is encrypted. Please provide an "
                    "authorized, decrypted PDF first."
                )
                return

            total_pages = len(reader.pages)

            if total_pages == 0:
                raise ValueError("The PDF has no pages.")

            output_path = Path(output_folder)
            file_name = Path(file).stem

            for index, page in enumerate(reader.pages, start=1):

                writer = PdfWriter()

                try:
                    writer.add_page(page)

                    output_file = (
                        output_path /
                        f"{file_name}_page_{index:03}.pdf"
                    )

                    counter = 1

                    while output_file.exists():
                        output_file = (
                            output_path /
                            f"{file_name}_page_{index:03}_{counter}.pdf"
                        )
                        counter += 1

                    with open(output_file, "wb") as pdf_file:
                        writer.write(pdf_file)

                finally:
                    writer.close()

            QMessageBox.information(
                self,
                "Split Successful",
                f"Successfully created {total_pages} PDF files!"
                f"\n\nSaved in:\n{output_folder}"
            )

        except Exception as error:
            QMessageBox.critical(
                self,
                "Split Error",
                str(error)
            )


if __name__ == "__main__":

    app = QApplication(sys.argv)

    window = PDFToolbox()
    window.show()

    sys.exit(app.exec())
