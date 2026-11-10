from ui.image_to_pdf import open_image_to_pdf_dialog

from PySide6.QtWidgets import (
    QMainWindow,
    QWidget,
    QVBoxLayout,
    QLabel,
    QPushButton,
    QGridLayout
)

from ui.merge import open_merge_dialog
from ui.split import open_split_dialog
from ui.compress import open_compress_dialog
from ui.convert import open_convert_dialog


class Dashboard(QMainWindow):

    def __init__(self):
        super().__init__()

        self.setWindowTitle("PDF Toolbox")
        self.resize(850, 600)
        self.setMinimumSize(650, 450)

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
            "Everything you need to manage PDF files."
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
]

        for index, (name, action) in enumerate(tools):

            button = QPushButton(name)
            button.setMinimumHeight(85)
            button.setStyleSheet("""
                QPushButton {
                    font-size: 16px;
                    font-weight: 600;
                    border: 1px solid #cccccc;
                    border-radius: 10px;
                    padding: 12px;
                    background-color: #f4f4f4;
                    color: #222222;
                }

                QPushButton:hover {
                    background-color: #e3eaff;
                    border: 1px solid #5278d9;
                }
            """)

            button.clicked.connect(action)

            row = index // 2
            column = index % 2

            grid.addWidget(button, row, column)

        main_layout.addLayout(grid)
        main_layout.addStretch()

        footer = QLabel(
            "PDF Toolbox v0.3 | Free PDF Utilities"
        )

        main_layout.addWidget(footer)
