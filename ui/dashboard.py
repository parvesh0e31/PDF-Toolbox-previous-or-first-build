
from PySide6.QtWidgets import (
    QMainWindow,
    QWidget,
    QVBoxLayout,
    QLabel,
    QPushButton,
    QGridLayout,
)

from ui.edit_text import open_edit_text_dialog
from ui.protect_pdf import open_protect_pdf_dialog
from ui.unlock_pdf import open_unlock_pdf_dialog

from ui.merge import open_merge_dialog
from ui.split import open_split_dialog
from ui.compress import open_compress_dialog
from ui.convert import open_convert_dialog
from ui.image_to_pdf import open_image_to_pdf_dialog

from ui.rotate import open_rotate_dialog
from ui.delete_pages import open_delete_pages_dialog
from ui.extract_pages import open_extract_pages_dialog
from ui.reorder_pages import open_reorder_pages_dialog


class Dashboard(QMainWindow):

    def __init__(self):
        super().__init__()

        self.setWindowTitle("PDF Toolbox")
        self.resize(950, 750)
        self.setMinimumSize(700, 550)

        central = QWidget()
        self.setCentralWidget(central)

        main_layout = QVBoxLayout(central)
        main_layout.setContentsMargins(35, 30, 35, 30)
        main_layout.setSpacing(20)

        title = QLabel("PDF Toolbox")
        title.setStyleSheet(
            "font-size: 32px; font-weight: bold;"
        )

        subtitle = QLabel(
            "Free tools to manage and edit your PDF files."
        )

        main_layout.addWidget(title)
        main_layout.addWidget(subtitle)

        grid = QGridLayout()
        grid.setSpacing(15)

        tools = [
            ("Merge PDF", lambda: open_merge_dialog(self)),
            ("Split PDF", lambda: open_split_dialog(self)),
            ("Compress PDF", lambda: open_compress_dialog(self)),
            ("PDF to Images", lambda: open_convert_dialog(self)),
            ("Images to PDF", lambda: open_image_to_pdf_dialog(self)),
            ("Edit Existing Text", lambda: open_edit_text_dialog(self)),
            ("Rotate PDF", lambda: open_rotate_dialog(self)),
            ("Delete Pages", lambda: open_delete_pages_dialog(self)),
            ("Extract Pages", lambda: open_extract_pages_dialog(self)),
            ("Reorder Pages", lambda: open_reorder_pages_dialog(self)),
            ("Protect PDF", lambda: open_protect_pdf_dialog(self)),
            ("Unlock PDF", lambda: open_unlock_pdf_dialog(self)),
        ]

        for index, (name, action) in enumerate(tools):
            button = QPushButton(name)
            button.setMinimumHeight(85)

            button.setStyleSheet("""
                QPushButton {
                    background-color: #2563eb;
                    color: white;
                    border-radius: 10px;
                    font-size: 16px;
                    font-weight: bold;
                    padding: 12px;
                }

                QPushButton:hover {
                    background-color: #1d4ed8;
                }
            """)

            button.clicked.connect(action)

            row = index // 3
            column = index % 3

            grid.addWidget(button, row, column)

        main_layout.addLayout(grid)
        main_layout.addStretch()

        footer = QLabel("PDF Toolbox v0.5 | Free PDF Utilities")
        main_layout.addWidget(footer)
